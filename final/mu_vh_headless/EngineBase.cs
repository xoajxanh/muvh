// =========================================================================
// [MOD FEATURE]: MU BOT - PHAN DUNG CHUNG CUA CAC ENGINE (AUTO VANG, AUTO BOSS, sau nay HL/QTQ)
// Tele (ReqCallFlag), chon ky nang, danh quai o bai, dem quai da diet, hut do. Moi engine giu CAU HINH RIENG.
// =========================================================================
using System.IO;
using System.Text.Json;

namespace MuBot;

/// <summary>Thông số chiến đấu — mỗi chức năng auto có một bộ riêng.</summary>
public interface ICombatSettings
{
    double AttackRangeMult { get; }
    int DetectRange { get; }
    bool AutoAoe { get; }
}

public abstract class EngineBase
{
    protected readonly GameSession _s;
    protected readonly ICombatSettings _combat;
    protected readonly Action<string> _log;
    protected readonly Action<string> _status;
    protected readonly Action<string> _now; // "pha|map|kênh|tên boss" (rỗng = không có mục tiêu)
    private CancellationTokenSource? _cts;
    private Task? _task;

    private readonly Dictionary<int, DateTime> _skillLast = new();
    private DateTime _skillReadyAt = DateTime.MinValue; // hồi chiêu chung: tính theo chiêu VỪA đánh

    protected EngineBase(GameSession s, ICombatSettings combat, Action<string> log, Action<string> status, Action<string>? now)
    { _s = s; _combat = combat; _log = log; _status = status; _now = now ?? (_ => { }); }

    public bool Running => _task is { IsCompleted: false };

    public void Start()
    {
        if (Running) return;
        _cts = new CancellationTokenSource();
        var ct = _cts.Token;
        _task = Task.Run(() => RunAsync(ct));
    }

    public void Stop()
    {
        try { _cts?.Cancel(); } catch { }
    }

    protected abstract Task RunAsync(CancellationToken ct);

    protected static T? LoadJson<T>(string name)
    {
        try { return JsonSerializer.Deserialize<T>(File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "data", name))); }
        catch { return default; }
    }

    protected static int Cheb(int x1, int y1, int x2, int y2) => Math.Max(Math.Abs(x1 - x2), Math.Abs(y1 - y2));

    /// <summary>Map tranh đấu / sự kiện: không kéo về bãi farm (giống Mod_NoRecallMapIds của client).</summary>
    protected static readonly HashSet<int> NoRecallMaps = new() { 240001, 1095, 1077, 1013, 10206, 10207, 103921, 103910, 103911, 1072 };

    /// <summary>Farm chỉ ĐỌC ô nhớ dữ liệu boss (luồng ngầm BossDataService nạp). Chỉ ép lấy lại khi dữ liệu cũ quá 15s hoặc chưa có.</summary>
    protected async Task EnsureBossDataAsync(CancellationToken ct)
    {
        if ((DateTime.UtcNow - _s.BossDataAt).TotalSeconds < 15) return;
        var before = _s.BossDataAt;
        await _s.SendBossDataRequestsAsync(ct);
        for (int i = 0; i < 15 && _s.BossDataAt == before; i++) await Task.Delay(200, ct);
        if (_s.BossDataAt == before) _log("Chưa nhận được dữ liệu boss (100317) từ server.");
    }

    // ---------------- tele ----------------
    /// <summary>ReqCallFlag tới (map, line, x, y) rồi chờ TỚI NƠI như client (Mod_CallFlagSettled): đúng map/kênh, cách đích &lt;= 1.5 ô
    /// và cảnh mới đã nạp (ResBuildView) thì quét quái/boss ngay, không chờ theo thời gian cố định. Dự phòng 6s.</summary>
    protected async Task TeleportAsync(int map, int line, int x, int y, CancellationToken ct)
    {
        int view = _s.ViewSeq;
        await _s.CallFlagAsync(map, line, x, y, ct);
        for (int i = 0; i < 60; i++)
        {
            await Task.Delay(100, ct);
            int dx = _s.Info.X - x, dy = _s.Info.Y - y;
            if (_s.ViewSeq > view && _s.Info.MapId == map && _s.Info.Line == line && dx * dx + dy * dy <= 2.25) return;
        }
        _log($"Tele tới map {map} kênh {line} ({x},{y}) chưa tới sau 6s (đang ở map {_s.Info.MapId} kênh {_s.Info.Line} ({_s.Info.X},{_s.Info.Y})).");
    }

    /// <summary>Log máu còn lại của boss đang đánh: tối đa 1 dòng/giây, chỉ khi máu thay đổi.</summary>
    protected void LogBossHp(string tag, MonsterInfo m)
    {
        if (m.MaxHp <= 0 || m.Hp == _hpLogged || (DateTime.UtcNow - _hpLogAt).TotalSeconds < 1) return;
        _hpLogged = m.Hp; _hpLogAt = DateTime.UtcNow;
        _log($"{tag}: còn HP {m.Hp}/{m.MaxHp} ({m.Hp * 100.0 / m.MaxHp:0.#}%) · chiêu: {TakeCasts()}");
    }
    private long _hpLogged = -1;
    private DateTime _hpLogAt = DateTime.MinValue;

    // ---------------- thuốc (như UseHpMedNode / UseMpMedNode của client) ----------------
    private sealed class PotionDef
    {
        public int item { get; set; }
        public string name { get; set; } = "";
        public int goods { get; set; }
        public int money { get; set; }
        public int cost { get; set; }
        public int minLv { get; set; }
        public int maxLv { get; set; }
    }
    private static Dictionary<string, List<PotionDef>>? _potions; // thứ tự = ưu tiên (bình xịn nhất trước)
    private DateTime _hpUsed, _mpUsed, _hpBought, _mpBought, _noPotionLog;

    private async Task RecoverAsync(CancellationToken ct)
    {
        _potions ??= LoadJson<Dictionary<string, List<PotionDef>>>("potions.json") ?? new();
        if (_s.MyHp > 0 && _s.MyMaxHp > 0 && _s.MyHp < _s.MyMaxHp * 0.7) await DrinkAsync("hp", "HP", false, ct);
        if (_s.MyMaxMp > 0 && _s.MyMp < _s.MyMaxMp * 0.2) await DrinkAsync("mp", "MP", true, ct);
    }

    private async Task DrinkAsync(string key, string label, bool mp, CancellationToken ct)
    {
        var now = DateTime.UtcNow;
        if ((now - (mp ? _mpUsed : _hpUsed)).TotalMilliseconds < 4500 || !_potions!.TryGetValue(key, out var list)) return;
        var bag = _s.BagSnapshot();
        foreach (var p in list)
        {
            var it = bag.FirstOrDefault(b => b.ItemId == p.item && b.Count > 0);
            if (it == null) continue;
            if (mp) _mpUsed = now; else _hpUsed = now;
            await _s.UseItemAsync(it.Id, 1, ct);
            _log($"[Thuốc] Dùng {p.name} ({label} {(mp ? _s.MyMp : _s.MyHp)}/{(mp ? _s.MyMaxMp : _s.MyMaxHp)}, còn {it.Count - 1} bình)");
            return;
        }
        if ((now - (mp ? _mpBought : _hpBought)).TotalSeconds < 5) return;
        int lv = _s.Info.Level;
        var buy = list.FirstOrDefault(p => p.goods > 0 && lv >= p.minLv && (p.maxLv == 0 || lv <= p.maxLv) && _s.Coin(p.money) >= p.cost);
        if (buy == null)
        {
            if ((now - _noPotionLog).TotalSeconds >= 60) { _noPotionLog = now; _log($"[Thuốc] Hết thuốc {label} và không mua được (cấp {lv}, thiếu vàng khóa?)."); }
            return;
        }
        if (mp) _mpBought = now; else _hpBought = now;
        await _s.BuyPotionAsync(buy.goods, ct);
        _log($"[Thuốc] Hết thuốc {label} — mua {buy.name} (giá {buy.cost})");
    }

    // ---------------- kỹ năng ----------------
    // skill_names.json: id -> tên chiêu (chỉ để ghi nhật ký)
    private static Dictionary<string, string>? _skillNames;
    private readonly Dictionary<int, int> _casts = new(); // số lần dùng từng chiêu kể từ dòng log trước

    /// <summary>"Tên chiêu ×n, ..." đã dùng kể từ lần log trước, rồi đếm lại.</summary>
    private static string SkillName(int id)
    {
        _skillNames ??= LoadJson<Dictionary<string, string>>("skill_names.json") ?? new();
        return _skillNames.TryGetValue(id.ToString(), out var n) ? n : id.ToString();
    }

    private string TakeCasts()
    {
        var s = string.Join(", ", _casts.Select(kv => $"{SkillName(kv.Key)} ×{kv.Value}"));
        _casts.Clear();
        return (s.Length == 0 ? "-" : s) + " · " + _s.TakeHitReport();
    }

    // skills.json: id -> [priority, cdTime ms, releaseDistance, publicCD ms, costMP]
    private static Dictionary<string, int[]>? _skills;
    private static int[]? SkillCfg(int id)
    {
        _skills ??= LoadJson<Dictionary<string, int[]>>("skills.json") ?? new();
        return _skills.TryGetValue(id.ToString(), out var v) ? v : null;
    }

    // aoe_skills.json: skillId -> [groupId, cdTime, releaseDistance, publicCD, castTargetType, startPointType, skillType]
    private static Dictionary<string, int[]>? _aoe;
    private static int[]? AoeCfg(int id)
    {
        _aoe ??= LoadJson<Dictionary<string, int[]>>("aoe_skills.json") ?? new();
        return _aoe.TryGetValue(id.ToString(), out var v) ? v : null;
    }

    /// <summary>Nhóm chiêu AOE ưu tiên theo lớp nhân vật (career % 10), y như /autoaoe của client mod:
    /// 1 DK, 2 DW, 3 Elf, 4 MG, 6 Summoner.</summary>
    private static readonly Dictionary<int, int[]> ClassAoeGroups = new()
    {
        [1] = new[] { 11070100, 11070200, 11030100, 11140100 },
        [2] = new[] { 12120100, 12100100, 12160100, 12190100 },
        [3] = new[] { 13010100, 13010300, 13160100, 13130100 },
        [4] = new[] { 14040100, 12120100, 14010100, 14020100 },
        [6] = new[] { 16080100, 16070100, 16010100, 16040100 },
    };

    protected bool HasAttackSkill => _s.Info.SkillIds.Any(id => SkillCfg(id) != null);

    /// <summary>Không đủ mana thì bỏ chiêu đó (cuối cùng còn đánh thường, tốn 0 MP).</summary>
    private bool EnoughMp(int id) => _s.MyMaxMp <= 0 || (SkillCfg(id) is not { Length: > 4 } c) || _s.MyMp >= c[4];

    private double RangeMult => Math.Clamp(_combat.AttackRangeMult, 0.1, 1.8);

    private static Dictionary<string, int>? _levels; // skill_levels.json: id -> cấp chiêu (cfg_Skill)

    /// <summary>MG có 2 đường (chiến / lực): chiêu của đường không theo chỉ ở cấp thấp, dưới cấp 6 thì không dùng.
    /// Không áp cho đánh thường, chiêu không có cấp và chiêu riêng 6 số (Ám Bạo Viêm…, thang cấp khác).</summary>
    private bool SideSkill(int id)
    {
        if (_s.Info.Career % 10 != 4 || id < 10_000_000 || id / 10000 == 1000) return false;
        _levels ??= LoadJson<Dictionary<string, int>>("skill_levels.json") ?? new();
        return _levels.TryGetValue(id.ToString(), out int lv) && lv < 6;
    }

    private bool Refused(int id)
    {
        bool r = _s.SkillRefused(id, out bool justNow);
        if (justNow) _log($"Server không nhận chiêu {SkillName(id)} (thường do không hợp vũ khí đang cầm) — bỏ qua 5 phút.");
        return r;
    }

    /// <summary>AUTO AOE: chiêu AOE đầu tiên (theo thứ tự ưu tiên của lớp) đã học và đã hết hồi chiêu; 0 nếu không có.</summary>
    protected int PickAoe(out int range, bool force = false)
    {
        range = 6;
        if ((!_combat.AutoAoe && !force) || !ClassAoeGroups.TryGetValue(_s.Info.Career % 10, out var groups)) return 0;
        var now = DateTime.UtcNow;
        foreach (int g in groups)
            foreach (int id in _s.Info.SkillIds.Where(i => AoeCfg(i)?[0] == g).OrderByDescending(i => i))
            {
                var c = AoeCfg(id)!; // [group, cd, dist, pubCD, ...]
                if (now < _skillReadyAt || !EnoughMp(id) || SideSkill(id) || Refused(id)) continue;
                if (_skillLast.TryGetValue(id, out var last) && (now - last).TotalMilliseconds < c[1] / _s.SpeedUp) continue;
                range = (int)Math.Floor(c[2] * RangeMult);
                return id;
            }
        return 0;
    }

    /// <summary>Kỹ năng đơn: đã học, priority nhỏ trước, bỏ skill đang hồi chiêu; tầm nhân hệ số (tối đa 1.8).</summary>
    protected int PickSkill(out int range)
    {
        range = 6;
        var now = DateTime.UtcNow;
        int best = 0; int bestPri = int.MaxValue;
        foreach (int id in _s.Info.SkillIds)
        {
            var c = SkillCfg(id);
            if (c == null) continue;
            int pri = c[0], cd = c[1], dist = c[2];
            if (now < _skillReadyAt || !EnoughMp(id) || SideSkill(id) || Refused(id)) continue;
            if (_skillLast.TryGetValue(id, out var last) && (now - last).TotalMilliseconds < cd / _s.SpeedUp) continue;
            if (pri < bestPri) { best = id; bestPri = pri; range = dist; }
        }
        range = (int)Math.Floor(range * RangeMult);
        return best;
    }

    // buff_skills.json: id -> [groupId, cdTime ms, publicCD ms, tự nhắm bản thân 0/1, buffId...]
    private static Dictionary<string, long[]>? _buffs;
    private readonly Dictionary<int, DateTime> _buffTried = new(); // chờ server báo buff (102001), không bắn lặp

    /// <summary>Như BuffSkillNode của client: chiêu loại buff đã học mà nhân vật chưa có hiệu ứng thì tự dùng lên mình.</summary>
    private async Task<bool> TryBuffAsync(CancellationToken ct)
    {
        _buffs ??= LoadJson<Dictionary<string, long[]>>("buff_skills.json") ?? new();
        var now = DateTime.UtcNow;
        if (now < _skillReadyAt) return false;
        foreach (int id in _s.Info.SkillIds)
        {
            if (!_buffs.TryGetValue(id.ToString(), out var c)) continue;
            if (c.Skip(4).Any(b => _s.HasBuff((int)b))) continue;
            if (_buffTried.TryGetValue(id, out var last) && (now - last).TotalMilliseconds < Math.Max(c[1], 10000)) continue;
            await _s.UseSkillAsync(id, c[3] == 1 ? _s.Info.RoleId : 0, _s.Info.X, _s.Info.Y, ct);
            _buffTried[id] = now;
            _skillReadyAt = now.AddMilliseconds(c[2] / _s.SpeedUp);
            _casts[id] = _casts.GetValueOrDefault(id) + 1;
            _log($"Buff: {SkillName(id)}");
            await AfterCastAsync(null, ct);
            return true;
        }
        return false;
    }

    // skill_ranges.json (từ cfg_Skill + cfg_skillRange): id -> [startPointType, path]; path -> mỗi hướng một danh sách ô [dx,dy]
    private sealed class SkillRanges
    {
        public Dictionary<string, int[]> skills { get; set; } = new();
        public Dictionary<string, int[][][]> paths { get; set; } = new();
    }
    private static SkillRanges? _ranges;

    /// <summary>Như SkillMgr.SendSkillMessage: chiêu có vùng đánh thì gửi kèm hướng quay về mục tiêu; vùng tính từ người đánh
    /// (startPointType 1) thì gửi toạ độ CỦA MÌNH. InArea = mục tiêu có nằm trong vùng đánh của hướng đó không.</summary>
    private (int X, int Y, int Dir, bool InArea) Aim(int skill, MonsterInfo m)
    {
        _ranges ??= LoadJson<SkillRanges>("skill_ranges.json") ?? new();
        if (!_ranges.skills.TryGetValue(skill.ToString(), out var sk) || !_ranges.paths.TryGetValue(sk[1].ToString(), out var paths) || paths.Length == 0)
            return (m.X, m.Y, 0, true); // không có vùng đánh: nhắm thẳng mục tiêu
        int dx = m.X - _s.Info.X, dy = m.Y - _s.Info.Y;
        double angle = dx == 0 && dy == 0 ? 0 : Math.Atan2(dx, dy) * 180 / Math.PI; // 0 độ = +y, theo chiều kim đồng hồ
        if (angle < 0) angle += 360;
        int dir = (int)Math.Round(angle / (360.0 / paths.Length)) % paths.Length;
        if (sk[0] != 1) return (m.X, m.Y, dir, true);
        bool inArea = (dx == 0 && dy == 0) || paths[dir].Length == 0 || paths[dir].Any(p => p[0] == dx && p[1] == dy);
        return (_s.Info.X, _s.Info.Y, dir, inArea);
    }

    protected async Task CastAsync(int skill, MonsterInfo m, CancellationToken ct)
    {
        await RecoverAsync(ct);
        if (await TryBuffAsync(ct)) return; // nhịp này dành cho buff, đòn đánh để nhịp sau
        var aim = Aim(skill, m);
        if (!aim.InArea) // đứng ngoài vùng đánh của chiêu: tele tới sát mục tiêu, nhịp sau đánh
        {
            await TeleportAsync(_s.Info.MapId, _s.Info.Line, m.X, m.Y, ct);
            _s.Info.X = m.X; _s.Info.Y = m.Y;
            return;
        }
        await _s.UseSkillAsync(skill, m.Id, aim.X, aim.Y, ct, aim.Dir);
        var t = DateTime.UtcNow;
        _skillLast[skill] = t;
        _skillReadyAt = t.AddMilliseconds((SkillCfg(skill)?[3] ?? AoeCfg(skill)?[3] ?? 600) / _s.SpeedUp);
        _casts[skill] = _casts.GetValueOrDefault(skill) + 1;
        await AfterCastAsync(m, ct);
    }

    // Liên Kích Kỹ của từng lớp (cfg_Skill skillType = 3): không nằm trong danh sách tự đánh
    private static readonly HashSet<int> ComboSkills = [10010101, 10020101, 10030101, 10040101, 10050101, 10060101];

    /// <summary>Như MeController.ReleaseComboSkill: thanh combo đầy thì tung ngay, không chờ hồi chung, xong hồi chung về 0.</summary>
    private async Task<bool> TryComboAsync(MonsterInfo m, CancellationToken ct)
    {
        if (_s.Combo < GameSession.ComboMax) return false;
        int combo = _s.Info.SkillIds.FirstOrDefault(ComboSkills.Contains);
        if (combo == 0) return false;
        _s.ResetCombo();
        var aim = Aim(combo, m);
        await _s.UseSkillAsync(combo, m.Id, aim.X, aim.Y, ct, aim.Dir);
        _casts[combo] = _casts.GetValueOrDefault(combo) + 1;
        _skillReadyAt = DateTime.MinValue;
        await Task.Delay(15, ct);
        return true;
    }

    /// <summary>Chờ hết hồi chiêu chung; trong lúc chờ mà thanh combo đầy thì tung combo rồi đánh tiếp ngay.</summary>
    private async Task AfterCastAsync(MonsterInfo? m, CancellationToken ct)
    {
        do
        {
            await Task.Delay(20, ct);
            if (m != null && await TryComboAsync(m, ct)) return;
        }
        while (DateTime.UtcNow < _skillReadyAt);
    }

    // ---------------- đánh bãi quái ----------------
    protected int _spotIdx;
    protected bool _atFarm;
    protected int _emptyHits; // số lần quét liên tiếp không thấy quái (như Mod_ConfirmGone: 3 lần, cách nhau 0,2s)
    private readonly Dictionary<long, (long Hp, DateTime At)> _mobHp = new();
    private readonly Dictionary<long, DateTime> _mobIgnore = new();

    // đếm quái diệt: quái đã bị đánh rồi biến mất khỏi tầm nhìn (trong phạm vi phát hiện địch) = đã diệt
    private readonly Dictionary<long, (int X, int Y)> _mobAttacked = new();
    private readonly object _killLock = new();
    private int _killsSpot, _killsTotal, _killsLogged;
    private DateTime _killLogAt = DateTime.MinValue;
    private bool _scanLogged;
    protected volatile bool _lootPending;

    protected int Detect => _combat.DetectRange <= 0 ? 15 : Math.Min(15, _combat.DetectRange);
    protected int KillsHere { get { lock (_killLock) return _killsSpot; } }

    protected void OnMobGone(long id)
    {
        lock (_killLock)
        {
            if (!_mobAttacked.Remove(id, out var pos)) return;
            if (Cheb(pos.X, pos.Y, _s.Info.X, _s.Info.Y) > Detect + 3) return; // biến mất ở xa: không tính
            _killsSpot++; _killsTotal++; _lootPending = true;
        }
    }

    /// <summary>Vừa đến bãi mới: xoá bộ đếm của bãi.</summary>
    protected void ArrivedAtSpot()
    {
        _atFarm = true; _emptyHits = 0; _scanLogged = false;
        lock (_killLock) { _killsSpot = 0; _killsLogged = 0; _mobAttacked.Clear(); }
    }

    /// <summary>Ghi nhật ký số quái đã diệt (tối đa 5 giây một dòng, chỉ khi có thay đổi).</summary>
    protected void LogKills(string label, int around)
    {
        int ks, kt;
        lock (_killLock) { ks = _killsSpot; kt = _killsTotal; }
        if (ks == _killsLogged || (DateTime.UtcNow - _killLogAt).TotalSeconds < 5) return;
        _killsLogged = ks; _killLogAt = DateTime.UtcNow;
        _log($"[{label}] Đã diệt {ks} quái ở bãi này (tổng {kt}) · còn {around} quái quanh · chiêu: {TakeCasts()}");
    }

    /// <summary>Quái đánh được quanh người (trong phạm vi phát hiện địch), gần nhất trước.</summary>
    protected List<MonsterInfo> MobsAround()
    {
        var now = DateTime.UtcNow;
        foreach (var k in _mobIgnore.Where(kv => kv.Value < now).Select(kv => kv.Key).ToList()) _mobIgnore.Remove(k);
        int mx = _s.Info.X, my = _s.Info.Y, det = Detect;
        return _s.MonsterSnapshot()
            .Where(m => m.Hp > 0 && m.Owner == 0 && Cheb(m.X, m.Y, mx, my) <= det && !_mobIgnore.ContainsKey(m.Id))
            .OrderBy(m => Cheb(m.X, m.Y, mx, my)).ToList();
    }

    /// <summary>Một nhịp đánh quái: con gần nhất trong danh sách (AOE trước, rồi skill thường; xa quá tầm thì tele sát).</summary>
    protected async Task AttackMobAsync(string label, List<MonsterInfo> mobs, CancellationToken ct)
    {
        _emptyHits = 0;
        var now = DateTime.UtcNow;
        if (!_scanLogged) { _scanLogged = true; _log($"[{label}] Quét thấy {mobs.Count} quái trong {Detect} ô — bắt đầu đánh"); }
        LogKills(label, mobs.Count);
        var m = mobs[0];
        if (!HasAttackSkill) { await Task.Delay(1000, ct); return; }
        // kẹt: quái không mất máu 8s -> bỏ qua con này 60s
        if (_mobHp.TryGetValue(m.Id, out var h) && h.Hp == m.Hp)
        {
            if ((now - h.At).TotalSeconds > 8) { _mobIgnore[m.Id] = now.AddSeconds(60); _mobHp.Remove(m.Id); return; }
        }
        else _mobHp[m.Id] = (m.Hp, now);

        int skill = PickAoe(out int range);
        if (skill == 0) skill = PickSkill(out range);
        if (skill == 0) { await Task.Delay(100, ct); return; }
        if (Cheb(m.X, m.Y, _s.Info.X, _s.Info.Y) > range)
        {
            await TeleportAsync(_s.Info.MapId, _s.Info.Line, m.X, m.Y, ct);
            _s.Info.X = m.X; _s.Info.Y = m.Y;
            return;
        }
        lock (_killLock) _mobAttacked[m.Id] = (m.X, m.Y);
        await CastAsync(skill, m, ct);
    }

    protected void ResetMobHp() => _mobHp.Clear();
}
