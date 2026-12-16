// =========================================================================
// [MOD FEATURE]: MU BOT - ENGINE FARM VANG (buoc 1: tele toi boss va danh)
// Port don gian hoa tu Mod_BossFarmStep (client mod) cho map VIP:
//   xin du lieu boss (ReqGetBossMapAndCount) -> chon (boss, kenh) con song theo cai dat -> ReqCallFlag toi toa do boss
//   -> thay boss trong tam nhin (ResBuildView) -> ReqPlayerUseSkill lap lai toi khi boss bien mat.
// Buoc 2: hut do duoi dat moi 1s, tach/thu hoi do, huy da (xem FarmEngine.Loot.cs). Chua co: vong xoay bai farm, KS.
// =========================================================================

namespace MuBot;

public sealed partial class FarmEngine : EngineBase
{
    private readonly FarmSettings _cfg;
    private readonly Action<string> _stats;

    private readonly Dictionary<string, DateTime> _ignoreUntil = new();
    private readonly Dictionary<string, int> _kills = new();
    /// <summary>true = chỉ train tại Điểm Train Gốc (không săn boss, không xoay bãi farm vàng).</summary>
    public bool TrainOnly { get; init; }

    public FarmEngine(GameSession s, FarmSettings cfg, Action<string> log, Action<string> status, Action<string> stats, Action<string>? now = null)
        : base(s, cfg, log, status, now) { _cfg = cfg; _stats = stats; }

    // ---------------- dữ liệu tĩnh ----------------
    private static Dictionary<string, Dictionary<string, int[][]>>? _spots;

    private static List<(int X, int Y)> SpotsOf(int map, int boss)
    {
        _spots ??= LoadJson<Dictionary<string, Dictionary<string, int[][]>>>("boss_spots.json") ?? new();
        var res = new List<(int, int)>();
        if (_spots.TryGetValue(map.ToString(), out var d) && d.TryGetValue(boss.ToString(), out var arr))
            foreach (var p in arr) res.Add((p[0], p[1]));
        return res;
    }

    // ---------------- vòng chính ----------------
    protected override async Task RunAsync(CancellationToken ct)
    {
        _log(TrainOnly ? "TRAIN GỐC bắt đầu." : "FARM VÀNG bắt đầu.");
        _ = Task.Run(() => ReportLoopAsync(ct));
        _s.MonsterGone += OnMobGone;
        try
        {
            while (!ct.IsCancellationRequested)
            {
                try
                {
                    if (TrainOnly) { await FarmSpotStepAsync(ct); continue; }
                    await EnsureBossDataAsync(ct);
                    var tg = PickTarget();
                    if (tg == null) { await FarmSpotStepAsync(ct); continue; } // hết boss: về bãi farm / xoay bãi
                    await HuntAsync(tg.Value, ct);
                }
                catch (OperationCanceledException) { throw; }
                catch (Exception ex)
                {
                    _log("Lỗi farm: " + ex.Message);
                    await Task.Delay(3000, ct);
                }
            }
        }
        catch (OperationCanceledException) { }
        _s.MonsterGone -= OnMobGone;
        _status("Farm: đã dừng"); _now("");
        _log(TrainOnly ? "TRAIN GỐC dừng." : "FARM VÀNG dừng.");
    }

    private static string Sg(long n) => (n >= 0 ? "+" : "-") + Math.Abs(n).ToString("N0", System.Globalization.CultureInfo.GetCultureInfo("vi-VN"));

    /// <summary>Thống kê phiên giống client mod: "THỐNG KÊ (0h:14p:46s): Vàng +433.960  Vàng khóa +29.411". Gửi dạng "thời gian|vàng|vàng khóa".</summary>
    private async Task ReportLoopAsync(CancellationToken ct)
    {
        long g0 = _s.Coin(GameSession.CoinGold), b0 = _s.Coin(GameSession.CoinBoundGold);
        var t0 = DateTime.UtcNow;
        try
        {
            while (!ct.IsCancellationRequested)
            {
                long g = _s.Coin(GameSession.CoinGold), b = _s.Coin(GameSession.CoinBoundGold);
                var el = DateTime.UtcNow - t0;
                _stats($"{(int)el.TotalHours}h:{el.Minutes:00}p:{el.Seconds:00}s|{Sg(g - g0)}|{Sg(b - b0)}");
                await Task.Delay(1000, ct);
            }
        }
        catch (OperationCanceledException) { }
    }

    private readonly record struct Target(FarmMapDef Map, FarmBossDef Boss, int Line, string Key, string Short)
    {
        public string Chan => $"K{ChannelOf(Line, Map.MapId)}";
        public string Tag => $"{Short}-{Chan}-{Boss.Name}";
    }

    private static string ShortOf(string fam, int tier) => fam switch { "hd" => $"HV{tier + 6}", "ts" => $"BC{tier}", "tl" => $"TL{tier}", _ => $"LN{tier}" };

    private void Now(string phase, Target t) => _now($"{phase}|{t.Short}|{t.Chan}|{t.Boss.Name}");

    private static int ChannelOf(int line, int mapId) { int n = FarmData.ChannelCount(mapId), c = line % n; return c == 0 ? n : c; }

    private Target? PickTarget()
    {
        var counts = _s.BossCountSnapshot();
        var now = DateTime.UtcNow;
        var cands = new List<(Target T, int Rank)>();
        foreach (var fam in FarmData.Families)
        {
            if (!(_cfg.FamOn.TryGetValue(fam.Key, out var on) && on)) continue;
            for (int tier = 1; tier <= fam.Tiers; tier++)
                foreach (var map in FarmData.Maps(fam.Key, tier))
                    foreach (var boss in map.Bosses)
                    {
                        string bk = FarmData.BossKey(map.MapId, boss.Id);
                        if (!_cfg.Bosses.Contains(bk)) continue;
                        if (_cfg.Limits.TryGetValue(bk, out var lim) && int.TryParse(lim, out int lm) && lm > 0
                            && _kills.TryGetValue(bk, out int k) && k >= lm) continue;
                        foreach (var c in counts)
                        {
                            if (c.Map != map.MapId || c.Boss != (int)boss.Id || c.Count <= 0) continue;
                            // ô Kênh 1/2/3 chỉ áp dụng cho map nhiều kênh
                            if (FarmData.ChannelCount(map.MapId) > 1 && !_cfg.Channels[ChannelOf(c.Line, map.MapId) - 1]) continue;
                            string key = $"{map.MapId}_{boss.Id}_{c.Line}";
                            if (_ignoreUntil.TryGetValue(key, out var until) && until > now) continue;
                            // ưu tiên: đang đứng sẵn đúng map+kênh (khỏi tele), sau đó theo thứ tự cài đặt
                            int rank = (_s.Info.MapId == map.MapId && _s.Info.Line == c.Line) ? 0 : 1;
                            cands.Add((new Target(map, boss, c.Line, key, ShortOf(fam.Key, tier)), rank));
                        }
                    }
        }
        if (cands.Count == 0) return null;
        return cands.OrderBy(c => c.Rank).First().T; // OrderBy ổn định: giữ thứ tự cài đặt
    }

    private void Ignore(Target t, int seconds, string why)
    {
        _ignoreUntil[t.Key] = DateTime.UtcNow.AddSeconds(seconds);
        _log($"Bỏ qua {t.Tag} {seconds}s: {why}");
    }

    private MonsterInfo? FindBoss(int bossId) =>
        _s.MonsterSnapshot().Where(m => m.ConfigId == bossId && m.Hp > 0)
            .OrderBy(m => Math.Abs(m.X - _s.Info.X) + Math.Abs(m.Y - _s.Info.Y)).FirstOrDefault();

    // ---------------- săn 1 mục tiêu ----------------
    private readonly Dictionary<string, HashSet<int>> _deadSpots = new();
    private readonly Dictionary<string, int> _lastCnt = new();
    private static string DeadKey(Target t) => $"{t.Map.MapId}|{t.Boss.Id}|{t.Line}";

    private async Task HuntAsync(Target t, CancellationToken ct)
    {
        _atFarm = false; // đi săn boss: xong sẽ tự về bãi
        var spots = SpotsOf(t.Map.MapId, (int)t.Boss.Id);
        if (spots.Count == 0) { Ignore(t, 600, "không có toạ độ boss trong dữ liệu"); return; }

        _status($"Farm: tới {t.Tag}");
        Now("Tới", t);
        MonsterInfo? boss = null;
        int spotIdx = -1;
        // nhớ các điểm đã hết boss (đã đánh/không thấy) để không tele lại vào điểm chết
        string dk = DeadKey(t);
        int cnt = _s.BossCountSnapshot().Where(c => c.Map == t.Map.MapId && c.Boss == (int)t.Boss.Id && c.Line == t.Line).Sum(c => c.Count);
        if (!_deadSpots.TryGetValue(dk, out var dead)) _deadSpots[dk] = dead = new HashSet<int>();
        if (cnt > _lastCnt.GetValueOrDefault(dk)) dead.Clear(); // boss mới hồi sinh: các điểm lại có thể có boss
        _lastCnt[dk] = cnt;
        if (dead.Count >= spots.Count) dead.Clear();
        for (int si = 0; si < spots.Count && boss == null; si++)
        {
            if (dead.Contains(si)) continue;
            var (sx, sy) = spots[si];
            _log($"Tele tới {t.Tag} ({sx},{sy})");
            await TeleportAsync(t.Map.MapId, t.Line, sx, sy, ct);
            for (int i = 0; i < 3 && boss == null; i++) { boss = FindBoss((int)t.Boss.Id); if (boss == null) await Task.Delay(200, ct); }
            if (boss != null) { spotIdx = si; break; }
            dead.Add(si);
            _log($"Không thấy {t.Tag} ở điểm ({sx},{sy}).");
        }
        if (boss == null) { dead.Clear(); Ignore(t, 60, "không thấy boss ở mọi điểm"); return; }

        _log($"Thấy {t.Tag} (id {boss.Id}) HP {boss.Hp}/{boss.MaxHp} tại ({boss.X},{boss.Y}) — đánh!");
        _status($"Farm: đang đánh {t.Tag}");
        Now("Đang đánh", t);
        bool killed = await FightAsync(t, boss.Id, ct);
        if (killed)
        {
            _deadSpots.GetValueOrDefault(DeadKey(t))?.Add(spotIdx);
            await LootAsync(true, ct);
            // dữ liệu boss vừa đổi: xin lại và chờ phản hồi để không tele nhầm tới boss đã chết
            var before = _s.BossDataAt;
            await _s.SendBossDataRequestsAsync(ct);
            for (int i = 0; i < 8 && _s.BossDataAt == before; i++) await Task.Delay(200, ct);
        }
    }

    private async Task<bool> FightAsync(Target t, long bossId, CancellationToken ct)
    {
        var started = DateTime.UtcNow;
        int attacks = 0, failedMoves = 0;
        long lastHp = -1; var lastHpAt = DateTime.UtcNow;
        while (!ct.IsCancellationRequested)
        {
            var m = _s.GetMonster(bossId);
            if (m == null || m.Hp <= 0)
            {
                if (attacks > 0)
                {
                    _kills[FarmData.BossKey(t.Map.MapId, t.Boss.Id)] = _kills.GetValueOrDefault(FarmData.BossKey(t.Map.MapId, t.Boss.Id)) + 1;
                    _log($"{t.Tag} biến mất sau {attacks} đòn / {(DateTime.UtcNow - started).TotalSeconds:0}s (đã hạ). Tổng lần: {_kills[FarmData.BossKey(t.Map.MapId, t.Boss.Id)]}");
                    return true;
                }
                else _log($"{t.Tag} biến mất trước khi đánh.");
                return false;
            }
            LogBossHp(t.Tag, m);
            if (_s.Info.MapId != t.Map.MapId) { Ignore(t, 30, "đã rời map giữa chừng"); return false; }
            if ((DateTime.UtcNow - started).TotalSeconds > 600) { Ignore(t, 300, "đánh quá 10 phút"); return false; }

            // kẹt: HP không giảm 25s
            if (m.Hp != lastHp) { lastHp = m.Hp; lastHpAt = DateTime.UtcNow; }
            else if ((DateTime.UtcNow - lastHpAt).TotalSeconds > 25)
            {
                if (++failedMoves >= 3) { Ignore(t, 300, "HP boss không giảm (kẹt/KS?)"); return false; }
                _log("HP boss không giảm 25s — tele lại sát boss.");
                lastHpAt = DateTime.UtcNow;
                await TeleportAsync(t.Map.MapId, t.Line, m.X, m.Y, ct);
                continue;
            }

            if (!HasAttackSkill) { _log("Nhân vật không có kỹ năng tấn công nào (theo cfg_Skill)."); Ignore(t, 60, "không có skill"); return false; }
            int skill = PickSkill(out int range);
            if (skill == 0) { await Task.Delay(100, ct); continue; } // mọi skill đang hồi chiêu: chờ nhịp sau

            int dist = Math.Max(Math.Abs(m.X - _s.Info.X), Math.Abs(m.Y - _s.Info.Y));
            if (dist > range)
            {
                await TeleportAsync(t.Map.MapId, t.Line, m.X, m.Y, ct); // như client: tele thẳng tới sát boss
                _s.Info.X = m.X; _s.Info.Y = m.Y;
                continue;
            }

            await CastAsync(skill, m, ct);
            attacks++;
        }
        return false;
    }
}
