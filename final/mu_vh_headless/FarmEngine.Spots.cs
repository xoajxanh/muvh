// =========================================================================
// [MOD FEATURE]: MU BOT - FARM VANG BUOC 2b: BAI FARM DA DIEM + XOAY VONG (khi khong con boss song)
// Port tu client mod (Mod_StartVipRotateLoop + nhanh "het boss -> ve bai farm" cua Mod_AutoFarmBoss):
//   - het boss: ReqCallFlag (line 1) ve bai farm hien hanh (o 'Vi tri' trong cai dat, dang "map#x#y;map#x#y")
//   - o bai: danh quai quanh nguoi (thay cho AutoFight cua game); 8 o quanh het quai (sau >=1.5s tu lan tele) va con tu 2 bai
//     tro len, chua co boss kha thi -> hut do roi tele sang bai ke tiep
//   - co boss song theo cai dat -> vong chinh (RunAsync) ra lenh san boss truoc, xong tu ve bai.
// =========================================================================
namespace MuBot;

public sealed partial class FarmEngine
{
    private int _trainTries;

    /// <summary>Một nhịp farm bãi (rất ngắn, để vòng chính luôn kiểm tra boss mới liên tục).</summary>
    private async Task FarmSpotStepAsync(CancellationToken ct)
    {
        var spots = TrainOnly ? FarmData.ParseSpots(_cfg.TrainCoord).Take(1).ToList()
                  : _cfg.CoordOn ? FarmData.ParseSpots(_cfg.ReturnCoord) : new List<FarmSpot>();
        if (spots.Count == 0)
        {
            _status("Farm: chưa có boss sống theo cài đặt (chưa đặt vị trí farm)");
            _now("Chờ boss||| ");
            await Task.Delay(3000, ct);
            return;
        }
        if (NoRecallMaps.Contains(_s.Info.MapId)) { _status("Farm: đang ở map sự kiện, không về bãi"); await Task.Delay(1000, ct); return; }
        if (_spotIdx >= spots.Count) _spotIdx = 0;
        var sp = spots[_spotIdx];
        _now($"Farm bãi|Bãi {_spotIdx + 1}/{spots.Count}|{GameData.MapName(sp.Map)}|({sp.X},{sp.Y})");

        // 1) chưa ở bãi: ReqCallFlag (line 1) tới bãi hiện hành
        if (!_atFarm && TrainOnly)
        {
            // Điểm Train Gốc: phải đến đúng điểm (lệch <= 1.5 ô) mới bắt đầu đánh; vị trí lấy theo server báo về
            int dx = _s.Info.X - sp.X, dy = _s.Info.Y - sp.Y;
            if (_s.Info.MapId != sp.Map || _s.Info.Line != 1 || dx * dx + dy * dy > 2.25)
            {
                if (++_trainTries > 3) await Task.Delay(3000, ct);
                _status("Train: đang về điểm train gốc");
                _log($"[Train] Bay về điểm train gốc: {GameData.MapName(sp.Map)} ({sp.X},{sp.Y})");
                await TeleportAsync(sp.Map, 1, sp.X, sp.Y, ct);
                return;
            }
            _log($"[Train] Đã đến điểm train gốc, đang ở ({_s.Info.X},{_s.Info.Y}) — đánh quái.");
            _trainTries = 0; ArrivedAtSpot();
            return;
        }
        if (!_atFarm)
        {
            bool far = _s.Info.MapId != sp.Map || _s.Info.Line != 1 || Cheb(_s.Info.X, _s.Info.Y, sp.X, sp.Y) > 3;
            if (far)
            {
                _status($"Farm: về bãi {_spotIdx + 1}/{spots.Count}");
                _log($"[Bãi] Về bãi {_spotIdx + 1}/{spots.Count}: {GameData.MapName(sp.Map)} ({sp.X},{sp.Y})");
                await TeleportAsync(sp.Map, 1, sp.X, sp.Y, ct);
                _s.Info.X = sp.X; _s.Info.Y = sp.Y;
            }
            ArrivedAtSpot();
            return;
        }

        // 2) ở bãi: đánh quái quanh người
        if (_lootPending) { _lootPending = false; await LootAsync(false, ct); return; }
        var now = DateTime.UtcNow;
        int mx = _s.Info.X, my = _s.Info.Y, detect = Detect; // "Phát hiện địch" như client (KillMonsterScope)
        // như client: ra xa bãi quá số ô phát hiện địch thì kéo về điểm farm
        if (Cheb(mx, my, sp.X, sp.Y) > detect || _s.Info.MapId != sp.Map)
        {
            _log($"[Bãi] Cách điểm farm quá {detect} ô -> về điểm farm ({sp.X},{sp.Y})");
            _atFarm = false;
            return;
        }
        var mobs = MobsAround();
        if (mobs.Count > 0)
        {
            _status($"Farm: đánh quái bãi {_spotIdx + 1}/{spots.Count} (đã diệt {KillsHere})");
            await AttackMobAsync($"Bãi {_spotIdx + 1}/{spots.Count}", mobs, ct);
            return;
        }

        // 3) hết quái quanh người
        ResetMobHp();
        LogKills($"Bãi {_spotIdx + 1}/{spots.Count}", 0);
        if (++_emptyHits < 3) { await Task.Delay(200, ct); return; }
        if (spots.Count < 2) { _status("Farm: ở bãi, chờ quái/boss"); await Task.Delay(200, ct); return; }

        // đủ điều kiện sang bãi kế: đọc ô nhớ boss (luồng ngầm nạp), có boss khả thi thì để vòng chính đi săn
        await EnsureBossDataAsync(ct);
        if (PickTarget() != null) return;

        var ids = _s.GroundSnapshot().Select(g => g.Id).ToList();
        if (ids.Count > 0) await _s.PickUpAsync(ids, ct); // hết quái: hút đồ lần cuối trước khi rời bãi
        int doneHere = KillsHere;
        int leaving = _spotIdx + 1;
        _spotIdx = (_spotIdx + 1) % spots.Count;
        _atFarm = false; _emptyHits = 0;
        var nx = spots[_spotIdx];
        _log($"[Bãi] Hết quái (bãi {leaving}: đã diệt {doneHere} quái) -> sang bãi {_spotIdx + 1}/{spots.Count} ({nx.Map}#{nx.X}#{nx.Y})");
    }
}
