// =========================================================================
// [MOD FEATURE]: MU BOT - ENGINE AUTO BOSS (port tu Mod_AutoFarmBoss / Mod_BossFarmStep cua client mod)
//   chon boss con song theo cai dat -> ReqCallFlag toi diem/cong boss -> kiem tra KS -> danh -> cho nhat do
//   -> thu hoi + tach (giu dong ngon) -> Map An (neu bat) -> het boss thi ra bai farm rieng (hoac ve Lorencia dung cho).
// =========================================================================
namespace MuBot;

public sealed partial class BossEngine : EngineBase
{
    private const int LorenciaMap = 1001, HiddenMap = 240001;
    private const int ExpCardItem = 3000400, ExpBuffId = 100601;

    private readonly BossSettings _cfg;
    private readonly Dictionary<string, DateTime> _ignoreUntil = new();
    private readonly Dictionary<string, int> _killed = new();
    private int _preferMap, _hiddenEntered;
    private DateTime _noSpotLogAt = DateTime.MinValue;

    public BossEngine(GameSession s, BossSettings cfg, Action<string> log, Action<string> status, Action<string>? now = null)
        : base(s, cfg, log, status, now) { _cfg = cfg; }

    private readonly record struct Target(int Tier, BossMapDef Map, BossDef Boss, int Line, string Key)
    {
        public string Tag => $"C{Tier} {Map.Title} - {Boss.Name}";
    }

    private static int ChannelOf(int line) { int c = line % 3; return c == 0 ? 3 : c; }
    private void Now(string phase, Target t) => _now($"{phase}|{t.Map.Title}|K{ChannelOf(t.Line)}|{t.Boss.Name}");

    protected override async Task RunAsync(CancellationToken ct)
    {
        _log($"AUTO BOSS bắt đầu ({_cfg.Bosses.Count} boss đã chọn).");
        _s.ClearPortal();
        _s.MonsterGone += OnMobGone;
        try
        {
            while (!ct.IsCancellationRequested)
            {
                try
                {
                    if (_s.Info.MapId == HiddenMap) { await HiddenMapAsync(ct); continue; }
                    if (_s.Portal != null) { await EnterHiddenAsync(ct); continue; } // cổng hiện lúc nào cũng vào
                    await EnsureBossDataAsync(ct);
                    var tg = PickTarget();
                    if (tg == null) { await SpotFarmAsync(ct); continue; }
                    await HuntAsync(tg.Value, ct);
                }
                catch (OperationCanceledException) { throw; }
                catch (Exception ex)
                {
                    _log("Lỗi auto boss: " + ex.Message);
                    await Task.Delay(3000, ct);
                }
            }
        }
        catch (OperationCanceledException) { }
        _s.MonsterGone -= OnMobGone;
        _status("Auto Boss: đã dừng"); _now("");
        _log("AUTO BOSS dừng.");
    }

    // ---------------- chọn mục tiêu ----------------
    private bool LimitReached(string bk) => _cfg.Limits.TryGetValue(bk, out var lim) && lim > 0 && _killed.GetValueOrDefault(bk) >= lim;

    /// <summary>Điểm ưu tiên như client: chuyển cao trước, map đứng trước trong tầng, cột boss sau, đang đứng đúng map+kênh,
    /// và vừa hạ boss thì ưu tiên boss còn sống cùng map.</summary>
    private Target? PickTarget()
    {
        var counts = _s.BossCountSnapshot();
        var now = DateTime.UtcNow;
        Target? best = null; long bestScore = long.MinValue;
        foreach (var tier in BossData.Tiers)
            for (int mi = 0; mi < tier.Maps.Count; mi++)
            {
                var map = tier.Maps[mi];
                for (int bi = 0; bi < map.Bosses.Count; bi++)
                {
                    var boss = map.Bosses[bi];
                    string bk = FarmData.BossKey(map.MapId, boss.Id);
                    if (!_cfg.Bosses.Contains(bk) || LimitReached(bk)) continue;
                    if (_ignoreUntil.TryGetValue(bk, out var until) && until > now) continue;
                    var lines = counts.Where(c => c.Map == map.MapId && c.Boss == (int)boss.Id && c.Count > 0).Select(c => c.Line).OrderBy(l => l).ToList();
                    if (lines.Count == 0) continue;
                    bool here = _s.Info.MapId == map.MapId && lines.Contains(_s.Info.Line);
                    int line = here ? _s.Info.Line : lines[0];
                    long score = 1_000_000L + tier.Tier * 100_000L + (10 - Math.Min(mi + 1, 9)) * 10_000L + Math.Min(bi + 1, 3) * 100;
                    if (here) score += 5000;
                    if (_preferMap == map.MapId) score += 50_000_000;
                    if (score > bestScore) { bestScore = score; best = new Target(tier.Tier, map, boss, line, bk); }
                }
            }
        return best;
    }

    private void Ignore(Target t, int seconds, string why)
    {
        _ignoreUntil[t.Key] = DateTime.UtcNow.AddSeconds(seconds);
        _log($"Bỏ qua {t.Tag} {seconds}s: {why}");
    }

    // ---------------- săn 1 boss ----------------
    private MonsterInfo? FindBoss(int bossId) =>
        _s.MonsterSnapshot().Where(m => m.ConfigId == bossId && m.Hp > 0)
            .OrderBy(m => Cheb(m.X, m.Y, _s.Info.X, _s.Info.Y)).FirstOrDefault();

    private bool IsKs(MonsterInfo m) =>
        _cfg.SkipHpPct > 0 && m.MaxHp > 0 && m.Hp * 100 < m.MaxHp * _cfg.SkipHpPct && m.Owner != 0 && m.Owner != _s.Info.RoleId;

    private async Task HuntAsync(Target t, CancellationToken ct)
    {
        _atFarm = false; // đi săn boss: xong sẽ tự về bãi
        _preferMap = 0;
        var spots = t.Boss.Spots;
        if (spots.Length == 0) { Ignore(t, 600, "không có toạ độ boss trong dữ liệu"); return; }

        _status($"Auto Boss: tới {t.Tag}");
        Now("Tới", t);
        bool ks = false;
        for (int i = 0; i < spots.Length; i++)
        {
            int sx = spots[i][0], sy = spots[i][1];
            _log($"Tele tới {t.Tag} ({sx},{sy})");
            await TeleportAsync(t.Map.MapId, t.Line, sx, sy, ct);
            if (_s.Info.MapId != t.Map.MapId) { Ignore(t, 60, "không vào được map boss (thiếu điều kiện?)"); return; }
            MonsterInfo? boss = null;
            for (int k = 0; k < 3 && boss == null; k++) { boss = FindBoss((int)t.Boss.Id); if (boss == null) await Task.Delay(200, ct); }
            if (boss == null) { _log($"Không thấy {t.Tag} ở điểm ({sx},{sy})."); continue; }
            if (IsKs(boss)) { ks = true; _log($"{t.Tag} bị KS (HP < {_cfg.SkipHpPct}%) ở điểm này."); continue; }

            _log($"Thấy {t.Tag} HP {boss.Hp}/{boss.MaxHp} tại ({boss.X},{boss.Y}) — đánh!");
            _status($"Auto Boss: đang đánh {t.Tag}");
            Now("Đang đánh", t);
            if (await FightAsync(t, boss.Id, ct)) await AfterKillAsync(t, ct);
            return;
        }
        if (ks) Ignore(t, 360, "boss bị KS"); else Ignore(t, 120, "không thấy boss ở mọi điểm/cổng");
    }

    private async Task<bool> FightAsync(Target t, long bossId, CancellationToken ct)
    {
        var started = DateTime.UtcNow;
        int attacks = 0, stalls = 0;
        long lastHp = -1; var lastHpAt = DateTime.UtcNow;
        while (!ct.IsCancellationRequested)
        {
            var m = _s.GetMonster(bossId);
            if (m == null || m.Hp <= 0)
            {
                if (attacks == 0) { _log($"{t.Tag} biến mất trước khi đánh."); return false; }
                _log($"Đã hạ {t.Tag} ({attacks} đòn / {(DateTime.UtcNow - started).TotalSeconds:0}s).");
                return true;
            }
            LogBossHp(t.Tag, m);
            if (_s.Info.MapId != t.Map.MapId) { Ignore(t, 30, "đã rời map giữa chừng"); return false; }
            if ((DateTime.UtcNow - started).TotalSeconds > 600) { Ignore(t, 360, "đánh quá 10 phút"); return false; }
            if (m.Hp != lastHp) { lastHp = m.Hp; lastHpAt = DateTime.UtcNow; }
            else if ((DateTime.UtcNow - lastHpAt).TotalSeconds > 25)
            {
                if (++stalls >= 3) { Ignore(t, 360, "HP boss không giảm (kẹt/KS?)"); return false; }
                _log("HP boss không giảm 25s — tele lại sát boss.");
                lastHpAt = DateTime.UtcNow;
                await TeleportAsync(t.Map.MapId, t.Line, m.X, m.Y, ct);
                continue;
            }
            if (!HasAttackSkill) { Ignore(t, 60, "nhân vật không có kỹ năng tấn công"); return false; }
            int skill = PickSkill(out int range);
            if (skill == 0) { await Task.Delay(100, ct); continue; }
            if (Cheb(m.X, m.Y, _s.Info.X, _s.Info.Y) > range)
            {
                await TeleportAsync(t.Map.MapId, t.Line, m.X, m.Y, ct);
                _s.Info.X = m.X; _s.Info.Y = m.Y;
                continue;
            }
            await CastAsync(skill, m, ct);
            attacks++;
        }
        return false;
    }

    private async Task AfterKillAsync(Target t, CancellationToken ct)
    {
        _killed[t.Key] = _killed.GetValueOrDefault(t.Key) + 1;
        if (LimitReached(t.Key)) _log($"{t.Tag}: đủ giới hạn {_cfg.Limits[t.Key]} con, không đánh nữa.");
        _ignoreUntil[t.Key] = DateTime.UtcNow.AddSeconds(15); // dữ liệu boss có thể chưa kịp cập nhật
        _preferMap = t.Map.MapId;

        await WaitLootAsync(Math.Max(1, _cfg.LootWaitSec), ct);
        await RecycleAsync(ct);
        await SmeltAsync(ct);

        if (_s.Portal != null) await EnterHiddenAsync(ct);

        var before = _s.BossDataAt;
        await _s.SendBossDataRequestsAsync(ct);
        for (int i = 0; i < 8 && _s.BossDataAt == before; i++) await Task.Delay(200, ct);
    }

    // ---------------- Map Ẩn ----------------
    private async Task EnterHiddenAsync(CancellationToken ct)
    {
        var p = _s.Portal; _s.ClearPortal();
        int lootWait = Math.Max(1, _cfg.LootWaitSec);
        if (p == null || (DateTime.UtcNow - p.Value.At).TotalSeconds > lootWait + 30) return; // cổng cũ: bỏ qua
        if (!_cfg.HiddenOn) { _log("[Map Ẩn] Có cổng nhưng tính năng Tự vào Map Ẩn đang TẮT."); return; }
        if (_cfg.HiddenLimit > 0 && _hiddenEntered >= _cfg.HiddenLimit) { _log($"[Map Ẩn] Đã đạt giới hạn {_cfg.HiddenLimit} map, không vào nữa."); return; }
        // như client: đủ thời gian "chờ nhặt đồ" tính từ lúc cổng hiện ra thì mới vào, trong lúc chờ vẫn hút
        double left = lootWait - (DateTime.UtcNow - p.Value.At).TotalSeconds;
        if (left > 0) await WaitLootAsync((int)Math.Ceiling(left), ct);
        int seq = _s.LoginMapSeq;
        _log($"[Map Ẩn] Vào bằng {(_cfg.HiddenDiamond ? "Kim Cương" : "Vàng/Thường")}…");
        await _s.CallBossAsync(p.Value.Id, p.Value.Mid, _cfg.HiddenDiamond ? 2 : 1, ct);
        for (int i = 0; i < 50 && !(_s.LoginMapSeq > seq && _s.Info.MapId == HiddenMap); i++) await Task.Delay(200, ct);
        if (_s.Info.MapId != HiddenMap) _log("[Map Ẩn] Không vào được (không đủ tiền / cổng đã đóng?).");
        else _hiddenEntered++;
    }

    private async Task HiddenMapAsync(CancellationToken ct)
    {
        _atFarm = false;
        _status("Auto Boss: trong Map Ẩn"); _now("Đang dọn|Map Ẩn|K1|Boss ẩn");
        _log($"[Map Ẩn] Đã vào Map Ẩn (đã vào {_hiddenEntered} map).");
        await Task.Delay(1500, ct);
        await UseExpCardAsync(ct);
        var entered = DateTime.UtcNow;
        int lootWait = Math.Max(1, _cfg.LootWaitSec);
        DateTime? leaveAt = null; var lastPick = DateTime.UtcNow; bool seen = false;
        while (!ct.IsCancellationRequested && _s.Info.MapId == HiddenMap && (DateTime.UtcNow - entered).TotalMinutes < 5)
        {
            // như client: 3s hút 1 lần trong lúc đánh, không thu hồi/tách để khỏi chồng gói tin
            if ((DateTime.UtcNow - lastPick).TotalSeconds >= 3) { lastPick = DateTime.UtcNow; await PickGroundAsync(ct); }

            // bỏ qua triệu hồi vật của chính mình (Owner = mình)
            var m = _s.MonsterSnapshot().Where(x => x.Hp > 0 && x.Owner != _s.Info.RoleId)
                .OrderBy(x => Cheb(x.X, x.Y, _s.Info.X, _s.Info.Y)).FirstOrDefault();
            if (m != null)
            {
                seen = true; leaveAt = null;
                if (!HasAttackSkill) break;
                int skill = PickAoe(out int range, force: true); // Map Ẩn đông quái: luôn ưu tiên AOE
                if (skill == 0) skill = PickSkill(out range);
                if (skill == 0) { await Task.Delay(30, ct); continue; }
                if (Cheb(m.X, m.Y, _s.Info.X, _s.Info.Y) > range)
                {
                    await TeleportAsync(HiddenMap, _s.Info.Line, m.X, m.Y, ct);
                    _s.Info.X = m.X; _s.Info.Y = m.Y;
                    continue;
                }
                await CastAsync(skill, m, ct);
                continue;
            }
            // vào 15s mà không thấy quái nào -> rời; đã đánh rồi thì sạch quái mới đếm ngược, quái mới ra thì đánh tiếp
            if (!seen) { if ((DateTime.UtcNow - entered).TotalSeconds > 15) break; }
            else if (leaveAt == null) { leaveAt = DateTime.UtcNow.AddSeconds(lootWait); _log($"[Map Ẩn] Sạch quái, chờ {lootWait}s nhặt đồ rồi rời đi."); }
            else if (DateTime.UtcNow >= leaveAt) break;
            if (seen) { await PickGroundAsync(ct); lastPick = DateTime.UtcNow; }
            await Task.Delay(300, ct);
        }
        if (_s.Info.MapId != HiddenMap) return;
        await WaitLootAsync(0, ct);
        await RecycleAsync(ct);
        // ReqCallFlag bay tự do giữa các map: về Lorencia, vòng chính chọn boss / bãi tiếp theo
        await TeleportAsync(LorenciaMap, 1, 54, 63, ct);
    }

    /// <summary>Dùng 1 Thẻ Buff EXP khi vào Ẩn nếu đang không có buff EXP.</summary>
    private async Task UseExpCardAsync(CancellationToken ct)
    {
        if (!_cfg.HiddenExpCard || _s.HasBuff(ExpBuffId)) return;
        var card = _s.BagSnapshot().FirstOrDefault(b => b.ItemId == ExpCardItem);
        if (card == null) { _log("[Map Ẩn] Không có Thẻ Buff EXP trong túi."); return; }
        await _s.UseItemAsync(card.Id, 1, ct);
        _log("[Map Ẩn] Đã dùng 1 Thẻ Buff EXP.");
    }

    // ---------------- hết boss: bãi farm ----------------
    private async Task SpotFarmAsync(CancellationToken ct)
    {
        if (_s.Portal != null) { await EnterHiddenAsync(ct); return; }
        if (NoRecallMaps.Contains(_s.Info.MapId)) { _status("Auto Boss: đang ở map sự kiện, không về bãi"); await Task.Delay(1000, ct); return; }
        var spots = _cfg.SpotOn ? FarmData.ParseSpots(_cfg.SpotCoord) : new List<FarmSpot>();
        if (spots.Count == 0)
        {
            _status("Auto Boss: chờ boss (chưa cài bãi farm, đứng ở Lorencia)");
            _now("Chờ boss||| ");
            if (_s.Info.MapId != LorenciaMap) { _log("Chưa cài bãi farm -> về Lorencia."); await TeleportAsync(LorenciaMap, 1, 54, 63, ct); }
            if ((DateTime.UtcNow - _noSpotLogAt).TotalSeconds > 60) { _noSpotLogAt = DateTime.UtcNow; _log("Chưa có boss sống theo cài đặt, đang đứng chờ."); }
            await Task.Delay(1000, ct);
            return;
        }
        if (_spotIdx >= spots.Count) _spotIdx = 0;
        var sp = spots[_spotIdx];
        string label = $"Bãi {_spotIdx + 1}/{spots.Count}";
        _now($"Farm bãi|{label}|{GameData.MapName(sp.Map)}|({sp.X},{sp.Y})");

        // đến bãi: lệch <= 3 ô; đang farm: ra xa quá "Phát hiện địch" thì kéo về
        bool atSpot = _s.Info.MapId == sp.Map && Cheb(_s.Info.X, _s.Info.Y, sp.X, sp.Y) <= (_atFarm ? Detect : 3);
        if (!atSpot)
        {
            _atFarm = false;
            _status($"Auto Boss: về bãi {_spotIdx + 1}/{spots.Count}");
            _log($"[{label}] Về bãi farm: {GameData.MapName(sp.Map)} ({sp.X},{sp.Y})");
            await TeleportAsync(sp.Map, _s.Info.MapId == sp.Map ? Math.Max(1, _s.Info.Line) : 1, sp.X, sp.Y, ct);
            if (_s.Info.MapId != sp.Map) { await Task.Delay(2000, ct); return; }
            _s.Info.X = sp.X; _s.Info.Y = sp.Y;
            return;
        }
        if (!_atFarm) { ArrivedAtSpot(); return; }

        // ở bãi: hút và thu hồi (headless không có tự thu hồi của game), tách chỉ chạy sau khi hạ boss
        if (_lootPending) { _lootPending = false; await WaitLootAsync(0, ct); await RecycleAsync(ct, quiet: true); return; }
        var mobs = MobsAround();
        if (mobs.Count > 0)
        {
            _status($"Auto Boss: đánh quái {label} (đã diệt {KillsHere})");
            await AttackMobAsync(label, mobs, ct);
            return;
        }
        ResetMobHp();
        LogKills(label, 0);
        if (++_emptyHits < 3) { await Task.Delay(200, ct); return; }
        await WaitLootAsync(0, ct);
        if (spots.Count < 2) { _status("Auto Boss: ở bãi, chờ quái/boss"); await Task.Delay(200, ct); return; }
        int leaving = _spotIdx + 1, done = KillsHere;
        _spotIdx = (_spotIdx + 1) % spots.Count;
        _atFarm = false; _emptyHits = 0;
        _log($"[Bãi] Hết quái (bãi {leaving}: đã diệt {done} quái) -> sang bãi {_spotIdx + 1}/{spots.Count}");
    }
}
