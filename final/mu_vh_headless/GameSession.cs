// =========================================================================
// [MOD FEATURE]: MU BOT - PHIEN GAME (ReqLogin -> danh sach nhan vat -> chon nhan vat -> vao the gioi)
// Goi tin (id): ReqLogin 1001/ResLoginUser 1002, ReqGetRoleList 1003/ResGetRoleList 1004, ReqChooseRole 1007,
//   ResEnterGame 1010, ReqHeart 1011, ResLoginError 1024, RolePackage.PlayerInfo 2002, MapPackage.ResLoginMap 100302.
// =========================================================================
namespace MuBot;

public sealed record RoleBrief(long RoleId, string Name, int Level, int Career, int MapId);

/// <summary>Quái / boss đang trong tầm nhìn (từ ResBuildView / ResUpdateView).</summary>
public sealed class MonsterInfo
{
    public long Id { get; set; }
    public int ConfigId { get; set; }
    public string Name { get; set; } = "";
    public int X { get; set; }
    public int Y { get; set; }
    public long Hp { get; set; }
    public long MaxHp { get; set; }
    public long Owner { get; set; }
}

/// <summary>Đồ rơi dưới đất (RoundItem). Id = id duy nhất của vật phẩm (ItemInfo.id), dùng để nhặt.</summary>
public sealed class GroundItem
{
    public long Id { get; set; }
    public int ItemId { get; set; }
    public long Count { get; set; }
    public int X { get; set; }
    public int Y { get; set; }
}

/// <summary>Món đồ trong túi (ItemInfo) - chỉ giữ các trường cần để quyết định tách / thu hồi / hủy.</summary>
public sealed class BagItem
{
    public long Id { get; set; }
    public int ItemId { get; set; }
    public long Count { get; set; }
    public int Intensify { get; set; }     // #7 cường hóa
    public bool CanSmelt { get; set; }     // #39
    public bool HasRegen { get; set; }     // #28 tái sinh thuộc tính (tẩy luyện)
    public List<string> ExcAttrs { get; set; } = new(); // #25 tên thuộc tính trác việt
    public List<(string Name, long Value)> Exc { get; set; } = new(); // #25 tên + giá trị
    public int Additional { get; set; }     // #9 gia cường
    public bool HasSpecial { get; set; }    // #26 specialEffectIds (kỹ năng trang sức bộ)
}

public sealed class InGameInfo
{
    /// <summary>Id kỹ năng nhân vật đã học (PlayerInfo.skills).</summary>
    public List<int> SkillIds { get; set; } = new();
    public long RoleId { get; set; }
    public string Name { get; set; } = "";
    public int Level { get; set; }
    public int Career { get; set; }
    public int MapId { get; set; }
    public int Line { get; set; }
    public int X { get; set; }
    public int Y { get; set; }
    public string Union { get; set; } = "";
    public int Fight { get; set; }
    public bool GotTryEnter { get; set; }
    public bool GotPlayerInfo { get; set; }
    public bool GotMap { get; set; }
}

public sealed class GameSession : IDisposable
{
    public const int AddValue = 0; // LoginData.addValue: cong thuc te = server[4] + addValue

    private readonly GameSocket _sock = new();
    private readonly object _lock = new();
    private readonly Dictionary<int, Queue<byte[]>> _inbox = new();
    private readonly List<(HashSet<int> Ids, TaskCompletionSource<(int, byte[])> Tcs)> _waiters = new();
    private CancellationTokenSource? _beat;

    public event Action<string>? Log;
    public event Action<string>? Closed;
    public InGameInfo Info { get; } = new();
    public List<RoleBrief> Roles { get; } = [];
    public bool Connected => _sock.Connected;

    public GameSession()
    {
        _sock.OnPacket += OnPacket;
        _sock.OnClosed += r => { StopBeat(); Closed?.Invoke(r); };
    }

    public string? DumpDir { get; set; }
    /// <summary>Email + server: mỗi bộ ghi một file riêng.</summary>
    public string DumpTag { get; set; } = "";

    /// <summary>Mỗi gói gửi/nhận: văn bản đã giải mã (tab "Gói tin game" của giao diện). Tham số 2 = nội dung đầy đủ.</summary>
    public event Action<string>? Packet;

    private void Dump(string dir, int id, byte[] body)
    {
        try
        {
            string text = $"[{DateTime.Now:HH:mm:ss.fff}] {dir} {id} {GameData.MessageName(id)} ({body.Length} byte)\n"
                + (body.Length == 0 ? "" : Pb.Dump(body)) + "\n";
            if (DumpDir != null)
            {
                PacketLog.Write(DumpDir, DumpTag, text);
                // Gói về Map Ẩn (+ thông báo của server) giữ thêm một file riêng, khỏi bị gói đánh đẩy mất
                if (id is 100941 or 100942 or 100943 or 300001) PacketLog.Write(DumpDir, DumpTag + "_mapan", text);
            }
            Packet?.Invoke(text);
        }
        catch { }
    }

    private void OnPacket(int id, byte[] body)
    {
        Dump("<<", id, body);
        switch (id)
        {
            case 2002: ParsePlayerInfo(body); break;
            case 100302: ParseLoginMap(body); break;
            case 100304: ParseTryEnterMap(body); break;
            case 100307: ParseChangeMap(body); break;
            case 100317: ParseBossCounts(body); break;
            case 203002: { var f = Pb.Parse(body); ParseCoins(f, 3); ParseBagFull(f); } break;           // BagInfo
            case 203010: { var f = Pb.Parse(body); ParseCoins(f, 2); ParseBagChange(f); } break;       // ResBagChange
            case 100941: { var f = Pb.Parse(body); Portal = (Pb.Int(f, 1), Pb.Int(f, 2), DateTime.UtcNow); Log?.Invoke("Server báo có cổng Map Ẩn."); } break; // ResCallBossInfo
            case 102001: ParseBuff(Pb.Parse(body), true); break;          // ResAddBuffer
            case 102002: { var f = Pb.Parse(body); if (Pb.Long(f, 3) == Info.RoleId) lock (_viewLock) _myBuffs.Remove(Pb.Int(f, 2)); } break; // ResRemoveBuffer
            case 100007: ParseRoundItem(Pb.Parse(body)); break;          // RoundItem (đồ rơi)
            case 100315: { foreach (var gid in Pb.Longs(Pb.Parse(body), 1)) RemoveGround(gid); } break; // ResPickUpMapItem
            case 203032: ParseCoins(Pb.Parse(body), 3); break;           // BagInfoByType
            case 100005: ParseBuildView(body); break;
            case 100001: ParseUpdateView(body); break;
            case 100002: { var f = Pb.Parse(body); RemoveMonster(Pb.Long(f, 1)); } break;
            case 100201: ParseMove(body); break;
            case 100305: ParseMove(body); break; // ResChangePos {lid,x,y}
            case 101002: ParseUseSkill(body); break;
            case 101003: ParseHpMp(body); break;
        }
        lock (_lock)
        {
            for (int i = 0; i < _waiters.Count; i++)
            {
                if (_waiters[i].Ids.Contains(id))
                {
                    var w = _waiters[i]; _waiters.RemoveAt(i);
                    w.Tcs.TrySetResult((id, body));
                    return;
                }
            }
            if (!_inbox.TryGetValue(id, out var q)) _inbox[id] = q = new Queue<byte[]>();
            q.Enqueue(body);
        }
    }

    private async Task<(int Id, byte[] Body)> WaitAnyAsync(TimeSpan timeout, CancellationToken ct, params int[] ids)
    {
        TaskCompletionSource<(int, byte[])> tcs;
        lock (_lock)
        {
            foreach (int id in ids)
                if (_inbox.TryGetValue(id, out var q) && q.Count > 0) return (id, q.Dequeue());
            tcs = new TaskCompletionSource<(int, byte[])>(TaskCreationOptions.RunContinuationsAsynchronously);
            _waiters.Add((ids.ToHashSet(), tcs));
        }
        using var cts = CancellationTokenSource.CreateLinkedTokenSource(ct);
        cts.CancelAfter(timeout);
        using var reg = cts.Token.Register(() => tcs.TrySetCanceled());
        try { return await tcs.Task; }
        catch (TaskCanceledException) { throw new TimeoutException($"Hết thời gian chờ gói {string.Join("/", ids)}"); }
    }

    private async Task SendAsync(int id, byte[]? body, CancellationToken ct)
    {
        Dump(">>", id, body ?? []);
        await _sock.SendAsync(id, body, ct);
    }

    /// <summary>Kết nối, ReqLogin, lấy danh sách nhân vật, chọn nhân vật rồi chờ dữ liệu thế giới.</summary>
    public async Task<InGameInfo> EnterAsync(GameAuth auth, string deviceToken, ServerEntry server, int roleIndex, CancellationToken ct = default)
    {
        int port = server.Port + AddValue;
        Log?.Invoke($"Kết nối {server.Host}:{port} (server {server.Id} {server.Name})…");
        await _sock.ConnectAsync(server.Host, port, ct);

        long.TryParse(auth.Time, out long timeSec);
        var login = new PbWriter()
            .Str(1, auth.LoginName)
            .Int(2, 1)               // version
            .Int(3, timeSec)
            .Str(4, auth.Sign)
            .Int(6, server.Id)
            .Str(7, deviceToken)
            .ToArray();
        await SendAsync(1001, login, ct);

        var (rid, rbody) = await WaitAnyAsync(TimeSpan.FromSeconds(15), ct, 1002, 1024);
        if (rid == 1024)
        {
            var f = Pb.Parse(rbody);
            throw new Exception($"Server từ chối ReqLogin (ResLoginError code={Pb.Int(f, 1)}, clientVersion={Pb.Int(f, 2)})");
        }
        StartBeat();

        await SendAsync(1003, null, ct);
        var (_, listBody) = await WaitAnyAsync(TimeSpan.FromSeconds(15), ct, 1004);
        var lf = Pb.Parse(listBody);
        Roles.Clear();
        foreach (var r in Pb.SubAll(lf, 2))
        {
            var info = Pb.Sub(r, 1);
            Roles.Add(new RoleBrief(Pb.Long(info, 1), Pb.Str(info, 2), Pb.Int(info, 3), Pb.Int(info, 4), Pb.Int(r, 2)));
        }
        Log?.Invoke($"Tài khoản có {Roles.Count} nhân vật: " + string.Join(", ", Roles.Select(r => $"{r.Name} (Lv{r.Level})")));
        if (Roles.Count == 0) throw new Exception("Tài khoản chưa có nhân vật nào ở server này (chưa hỗ trợ tạo nhân vật).");

        var role = Roles[Math.Clamp(roleIndex, 0, Roles.Count - 1)];
        Info.RoleId = role.RoleId; Info.Name = role.Name; Info.Level = role.Level; Info.Career = role.Career; Info.MapId = role.MapId;
        await SendAsync(1007, new PbWriter().Int(1, role.RoleId).ToArray(), ct);

        await WaitAnyAsync(TimeSpan.FromSeconds(15), ct, 1010);
        Log?.Invoke("Đã vào game (ResEnterGame). Gửi các yêu cầu như client thật rồi chờ dữ liệu nhân vật và bản đồ…");
        // Client thật gửi ngay sau ResEnterGame: ReqLuckTurntable (rỗng), ReqActivityRechargeInfo (rỗng), ReqResolution
        await SendAsync(21016, null, ct);
        await SendAsync(21060, null, ct);
        await SendAsync(303006, new PbWriter().Str(1, "1920x1080").ToArray(), ct);
        await SendAsync(203001, null, ct); // ReqBagInfo: để nhận số vàng / kim cương

        // Chờ tối đa 12 giây cho PlayerInfo (2002) và ResLoginMap (100302)
        var until = DateTime.UtcNow.AddSeconds(12);
        bool askedEnter = false;
        while (DateTime.UtcNow < until && !(Info.GotPlayerInfo && Info.GotMap))
        {
            await Task.Delay(200, ct);
            // Server gửi ResTryEnterMap rồi chờ client "vào map" (client thật tải cảnh xong mới trả lời).
            // Client thật (đã xác nhận bằng hook): sau khi tải cảnh xong gửi ReqLoginMap (100301, body rỗng) -> server trả ResLoginMap (x,y).
            if (Info.GotTryEnter && !Info.GotMap && !askedEnter)
            {
                askedEnter = true;
                await Task.Delay(1500, ct);
                if (!Info.GotMap)
                    await SendAsync(100301, null, ct);
            }
        }
        if (!Info.GotPlayerInfo) Log?.Invoke("Cảnh báo: chưa nhận PlayerInfo (2002).");
        if (!Info.GotMap) Log?.Invoke("Cảnh báo: chưa nhận ResLoginMap (100302).");
        return Info;
    }

    // ------------------------------------------------------------------
    // Tầm nhìn (quái/boss), dữ liệu boss, kỹ năng — dùng cho FARM VÀNG
    // ------------------------------------------------------------------
    private readonly object _viewLock = new();
    private readonly Dictionary<long, MonsterInfo> _monsters = new();

    /// <summary>Bản sao danh sách quái đang thấy.</summary>
    public List<MonsterInfo> MonsterSnapshot() { lock (_viewLock) return _monsters.Values.ToList(); }
    public MonsterInfo? GetMonster(long id) { lock (_viewLock) return _monsters.TryGetValue(id, out var m) ? m : null; }

    /// <summary>Số boss sống: (mapId, bossId, line) -> count (ResGetBossMapAndCount).</summary>
    private readonly Dictionary<(int Map, int Boss, int Line), int> _bossCounts = new();
    public DateTime BossDataAt { get; private set; } = DateTime.MinValue;
    public List<(int Map, int Boss, int Line, int Count)> BossCountSnapshot()
    {
        lock (_viewLock) return _bossCounts.Select(kv => (kv.Key.Map, kv.Key.Boss, kv.Key.Line, kv.Value)).ToList();
    }

    /// <summary>Xin dữ liệu boss giống client: ReqGetBossMapAndCount 100316 (rỗng).</summary>
    public Task RequestBossDataAsync(CancellationToken ct = default) => SendAsync(100316, null, ct);

    /// <summary>Bộ lệnh lấy dữ liệu boss giống client (Mod_SendBossDataRequests): 100316 + ReqAncientBossInfo 100945 {16,17,18} + ReqBossStateByType 100319 {1,2,3}.</summary>
    public async Task SendBossDataRequestsAsync(CancellationToken ct = default)
    {
        await SendAsync(100316, null, ct);
        foreach (int t in new[] { 16, 17, 18 }) await SendAsync(100945, new PbWriter().Int(1, t).ToArray(), ct);
        foreach (int t in new[] { 1, 2, 3 }) await SendAsync(100319, new PbWriter().Int(1, t).ToArray(), ct);
    }

    /// <summary>Dùng kỹ năng lên mục tiêu: ReqPlayerUseSkill 101001 {skillId, targetId, x, y, position}.</summary>
    public Task UseSkillAsync(int skillId, long targetId, int x, int y, CancellationToken ct = default, int dir = 0)
    {
        lock (_skillGate)
        {
            int grp = skillId / 100;
            if (!_accepted.Contains(grp))
                _unanswered[grp] = _unanswered.TryGetValue(grp, out var u) ? (u.Count + 1, u.First) : (1, DateTime.UtcNow);
        }
        _sent++; _lastSent = $"(x{x},y{y},h{dir})";
        return SendAsync(101001, new PbWriter().Int(1, skillId).Int(2, targetId).Int(3, x).Int(4, y).Int(5, dir).ToArray(), ct);
    }

    /// <summary>Quái biến mất khỏi tầm nhìn / chết (id quái).</summary>
    public event Action<long>? MonsterGone;

    private static MonsterInfo ParseMonster(List<PbField> m) => new()
    {
        Id = Pb.Long(m, 1), ConfigId = Pb.Int(m, 2), Name = Pb.Str(m, 3), MaxHp = Pb.Long(m, 4), Hp = Pb.Long(m, 5),
        X = Pb.Int(m, 6), Y = Pb.Int(m, 7), Owner = Pb.Long(m, 9),
    };

    private void AddMonsters(IEnumerable<List<PbField>> list)
    {
        lock (_viewLock)
            foreach (var m in list) { var mi = ParseMonster(m); if (mi.Id != 0) _monsters[mi.Id] = mi; }
    }

    /// <summary>Đếm số lần nhận ResBuildView (cảnh quanh người đã nạp: quái/boss/đồ).</summary>
    public int ViewSeq { get; private set; }

    private void ParseBuildView(byte[] body)
    {
        var f = Pb.Parse(body);
        AddMonsters(Pb.SubAll(f, 2));
        foreach (var it in Pb.SubAll(f, 4)) ParseRoundItem(it);
        ViewSeq++;
    }

    private void ParseUpdateView(byte[] body)
    {
        var f = Pb.Parse(body);
        // exitIds (#1) là repeated int64: có thể là packed (bytes) hoặc từng varint
        foreach (var x in f.Where(x => x.No == 1))
        {
            if (x.Wire == 0) RemoveMonster((long)x.Varint);
            else if (x.Wire == 2 && x.Bytes != null)
            {
                int i = 0;
                while (i < x.Bytes.Length)
                {
                    ulong r = 0; int sh = 0;
                    while (i < x.Bytes.Length) { byte b = x.Bytes[i++]; r |= (ulong)(b & 0x7F) << sh; if ((b & 0x80) == 0) break; sh += 7; }
                    RemoveMonster((long)r);
                }
            }
        }
        AddMonsters(Pb.SubAll(f, 3));
        foreach (var it in Pb.SubAll(f, 5)) ParseRoundItem(it);
    }

    private void RemoveMonster(long id)
    {
        bool had;
        lock (_viewLock) { _ground.Remove(id); had = _monsters.Remove(id); }
        if (had) MonsterGone?.Invoke(id);
    }

    private void ParseMove(byte[] body)
    {
        var f = Pb.Parse(body);
        long lid = Pb.Long(f, 1);
        int x = Pb.Int(f, 2), y = Pb.Int(f, 3);
        if (lid == Info.RoleId) { Info.X = x; Info.Y = y; }
        else lock (_viewLock) if (_monsters.TryGetValue(lid, out var m)) { m.X = x; m.Y = y; }
    }

    private void ParseHpMp(byte[] body)
    {
        var f = Pb.Parse(body);
        long lid = Pb.Long(f, 1);
        int type = Pb.Int(f, 2); // 1 = HP, 2 = MP
        if (lid == Info.RoleId)
        {
            if (type == 1) { MyHp = Pb.Long(f, 3); if (Pb.Long(f, 4) > 0) MyMaxHp = Pb.Long(f, 4); }
            else if (type == 2) { MyMp = Pb.Long(f, 3); if (Pb.Long(f, 4) > 0) MyMaxMp = Pb.Long(f, 4); }
            else if (type == 5) Combo = Pb.Long(f, 3); // thanh combo
        }
        if (type != 1) return;
        lock (_viewLock) if (_monsters.TryGetValue(lid, out var m)) { m.Hp = Pb.Long(f, 3); if (Pb.Long(f, 4) > 0) m.MaxHp = Pb.Long(f, 4); }
    }

    /// <summary>HP/MP của chính mình (từ ResHpMpChange); Max = 0 khi server chưa báo.</summary>
    public long MyHp { get; private set; }
    /// <summary>Thanh combo của mình (đầy = ComboMax thì tung Liên Kích Kỹ).</summary>
    public long Combo { get; private set; }
    public const long ComboMax = 10000; // cfg_Global 2110001
    public void ResetCombo() => Combo = 0;
    /// <summary>Hệ số tốc đánh (1 = gốc): thời gian hồi chiêu chia cho số này, như Cd.lua của client.
    /// Server gửi kèm mỗi lần mình ra chiêu (ResPlayerUseSkill #17, 23504 = bảng nhân vật ghi 135.04%).</summary>
    public double SpeedUp { get; private set; } = 1;
    public event Action? SpeedChanged;

    private int _sent, _replies, _hits;
    private long _damage;
    private (int X, int Y) _serverPos;
    private string _lastSent = "";

    /// <summary>Server trả lời thế nào cho các đòn từ lần gọi trước (để soi khi máu quái không tụt).</summary>
    public string TakeHitReport()
    {
        string s = $"gửi {_sent}, server nhận {_replies}, trúng {_hits}, ST {_damage}, đòn cuối {_lastSent}, server thấy mình ({_serverPos.X},{_serverPos.Y}), bot nghĩ ({Info.X},{Info.Y})";
        _sent = _replies = _hits = 0; _damage = 0;
        return s;
    }

    // Chiêu server không nhận (sai loại vũ khí…): gửi nhiều lần mà không có lần nào được trả lời thì bỏ.
    // Tính theo nhóm chiêu (id/100) vì server có thể trả về biến thể khác (12080109 -> 12080115).
    private readonly object _skillGate = new();
    private readonly HashSet<int> _accepted = [];
    private readonly Dictionary<int, (int Count, DateTime First)> _unanswered = new();
    private readonly Dictionary<int, DateTime> _refused = new();

    /// <summary>true = server đang không nhận chiêu này. justNow = vừa phát hiện (để ghi nhật ký 1 lần).</summary>
    public bool SkillRefused(int skillId, out bool justNow)
    {
        justNow = false;
        if (skillId / 10000 == 1000) return false; // đánh thường: không bao giờ bỏ
        int g = skillId / 100;
        lock (_skillGate)
        {
            if (_refused.TryGetValue(g, out var until))
            {
                if (DateTime.UtcNow < until) return true;
                _refused.Remove(g); // thử lại sau 5 phút (có thể đã đổi vũ khí)
            }
            if (_accepted.Contains(g) || !_unanswered.TryGetValue(g, out var u) || u.Count < 5 || (DateTime.UtcNow - u.First).TotalSeconds < 1.5) return false;
            _unanswered.Remove(g);
            _refused[g] = DateTime.UtcNow.AddMinutes(5);
            justNow = true;
            return true;
        }
    }

    private void ParseUseSkill(byte[] body)
    {
        var f = Pb.Parse(body);
        if (Pb.Long(f, 2) != Info.RoleId) return; // chiêu của người khác
        _replies++;
        lock (_skillGate) { int grp = Pb.Int(f, 1) / 100; _accepted.Add(grp); _unanswered.Remove(grp); }
        foreach (var h in Pb.SubAll(f, 6)) { _hits++; _damage += Pb.Long(h, 3); }
        if (Pb.Int(f, 14) > 0) _serverPos = (Pb.Int(f, 14), Pb.Int(f, 15));
        long v = Pb.Long(f, 17);
        if (v <= 0) return;
        double s = Math.Clamp(v / 10000.0, 1, 10);
        if (Math.Abs(s - SpeedUp) < 0.0001) return;
        SpeedUp = s;
        SpeedChanged?.Invoke();
    }
    public long MyMaxHp { get; private set; }
    public long MyMp { get; private set; }
    public long MyMaxMp { get; private set; }

    /// <summary>Mua hàng: ReqBuy 210001 {goodId, buyCount, buyEntrance, autoBuyLiquid} (như tự mua thuốc của client).</summary>
    public Task BuyPotionAsync(int goodsId, CancellationToken ct = default)
        => SendAsync(210001, new PbWriter().Int(1, goodsId).Int(2, 1).Int(4, 1).ToArray(), ct);

    // ResGetBossMapAndCount: bosses(#1){ bossId #1, mapCount(#2){ mapId #1, count #2, line #3 } }
    private void ParseBossCounts(byte[] body)
    {
        var f = Pb.Parse(body);
        lock (_viewLock)
        {
            _bossCounts.Clear();
            foreach (var b in Pb.SubAll(f, 1))
            {
                int bossId = Pb.Int(b, 1);
                foreach (var mc in Pb.SubAll(b, 2))
                    _bossCounts[(Pb.Int(mc, 1), bossId, Math.Max(1, Pb.Int(mc, 3)))] = Pb.Int(mc, 2);
            }
            BossDataAt = DateTime.UtcNow;
        }
    }

    /// <summary>Đếm số lần nhận ResLoginMap (để biết đã vào map mới xong).</summary>
    public int LoginMapSeq { get; private set; }

    /// <summary>Tiền tệ hiện có: itemId -> số lượng tuyệt đối (CoinInfo). 1000020 vàng, 1000021 vàng khóa, 1000030 kim cương, 1000050 kim cương khóa.</summary>
    private readonly Dictionary<int, long> _coins = new();
    public const int CoinGold = 1000020, CoinBoundGold = 1000021, CoinGem = 1000030, CoinBoundGem = 1000050;
    public long Coin(int itemId) { lock (_viewLock) return _coins.TryGetValue(itemId, out var v) ? v : 0; }
    public event Action? CoinsChanged;

    private void ParseCoins(List<PbField> f, int fieldNo)
    {
        bool any = false;
        lock (_viewLock)
            foreach (var c in Pb.SubAll(f, fieldNo))
            {
                int id = Pb.Int(c, 1);
                if (id <= 0) continue;
                _coins[id] = Pb.Long(c, 2); any = true;
            }
        if (any) CoinsChanged?.Invoke();
    }

    /// <summary>Xin thông tin túi đồ (có số vàng, kim cương) như client: ReqBagInfo 203001 (rỗng).</summary>
    public Task RequestBagInfoAsync(CancellationToken ct = default) => SendAsync(203001, null, ct);

    private void ClearView() { lock (_viewLock) { _monsters.Clear(); _ground.Clear(); } }

    // ---------------- Đồ rơi dưới đất ----------------
    private readonly Dictionary<long, GroundItem> _ground = new();
    public List<GroundItem> GroundSnapshot() { lock (_viewLock) return _ground.Values.ToList(); }

    /// <summary>RoundItem: #1 ItemInfo, #2 x, #3 y.</summary>
    private void ParseRoundItem(List<PbField> r)
    {
        var item = Pb.SubAll(r, 1).FirstOrDefault();
        if (item == null) return;
        long id = Pb.Long(item, 2);
        if (id == 0) return;
        lock (_viewLock)
            _ground[id] = new GroundItem { Id = id, ItemId = Pb.Int(item, 1), Count = Pb.Long(item, 3), X = Pb.Int(r, 2), Y = Pb.Int(r, 3) };
    }

    private void RemoveGround(long id) { lock (_viewLock) _ground.Remove(id); }

    /// <summary>Hút đồ như client: ReqPickUpMapItem 100311 {objId} cho từng món + ReqPickUpMapItems 100314 {objIds}.</summary>
    public async Task PickUpAsync(IReadOnlyList<long> ids, CancellationToken ct = default)
    {
        if (ids.Count == 0) return;
        foreach (var id in ids) await SendAsync(100311, new PbWriter().Longs(1, new[] { id }).ToArray(), ct);
        await SendAsync(100314, new PbWriter().Longs(1, ids).ToArray(), ct);
    }

    // ---------------- Túi đồ ----------------
    private readonly Dictionary<long, BagItem> _bag = new();
    public List<BagItem> BagSnapshot() { lock (_viewLock) return _bag.Values.ToList(); }
    public bool BagLoaded { get; private set; }

    private static BagItem ParseBagItem(List<PbField> it)
    {
        var b = new BagItem
        {
            ItemId = Pb.Int(it, 1), Id = Pb.Long(it, 2), Count = Pb.Long(it, 3),
            Intensify = Pb.Int(it, 7), CanSmelt = Pb.Int(it, 39) != 0, Additional = Pb.Int(it, 9),
            HasSpecial = it.Any(x => x.No == 26),
            HasRegen = it.Any(x => x.No == 28 && x.Wire == 2),
        };
        foreach (var ex in Pb.SubAll(it, 25))
            foreach (var at in Pb.SubAll(ex, 2)) { var n = Pb.Str(at, 1); if (n != "") { b.ExcAttrs.Add(n); b.Exc.Add((n, Pb.Long(at, 2))); } }
        return b;
    }

    private void ParseBagFull(List<PbField> f)
    {
        lock (_viewLock)
        {
            _bag.Clear();
            foreach (var it in Pb.SubAll(f, 2)) { var b = ParseBagItem(it); if (b.Id != 0) _bag[b.Id] = b; }
            BagLoaded = true;
        }
    }

    /// <summary>ResBagChange: #1 items (thêm/cập nhật), #3 removeItem, #6 storageType (chỉ nhận túi chính).</summary>
    private void ParseBagChange(List<PbField> f)
    {
        int st = Pb.Int(f, 6);
        if (st != 0 && st != 1) return;
        lock (_viewLock)
        {
            foreach (var it in Pb.SubAll(f, 1)) { var b = ParseBagItem(it); if (b.Id != 0) _bag[b.Id] = b; }
            foreach (var id in Pb.Longs(f, 3)) _bag.Remove(id);
        }
    }

    /// <summary>Tách đồ: EquipDecomposeReq 206017 {equipId (repeated)}.</summary>
    public Task DecomposeAsync(IEnumerable<long> ids, CancellationToken ct = default)
        => SendAsync(206017, new PbWriter().Longs(1, ids).ToArray(), ct);

    /// <summary>Thu hồi đồ rác: ReqItemRecycle 209001 {map&lt;int64,int32&gt; recycleItems, recycleType=1 (túi)}.</summary>
    public Task RecycleAsync(IEnumerable<(long Id, long Count)> items, CancellationToken ct = default)
    {
        var w = new PbWriter();
        foreach (var (id, cnt) in items)
            w.Msg(1, new PbWriter().Int(1, id).Int(2, cnt).ToArray());
        w.Int(2, 1);
        return SendAsync(209001, w.ToArray(), ct);
    }

    /// <summary>Hủy vật phẩm (nguyên chồng): ReqDestroyItem 203019 {itemId = id duy nhất}.</summary>
    public Task DestroyItemAsync(long id, CancellationToken ct = default)
        => SendAsync(203019, new PbWriter().Int(1, id).ToArray(), ct);

    // ---------------- Map Ẩn / buff / dùng vật phẩm ----------------
    /// <summary>Cổng Map Ẩn mới nhất (ResCallBossInfo 100941 {id, mid}) - client hiện popup Tip_MonsterTipUI.</summary>
    public (int Id, int Mid, DateTime At)? Portal { get; private set; }
    public void ClearPortal() => Portal = null;
    /// <summary>Triệu hồi boss ẩn: ReqCallBoss 100942 {id, mid, state 1 = thường/vàng, 2 = kim cương}.</summary>
    public Task CallBossAsync(int id, int mid, int state, CancellationToken ct = default)
        => SendAsync(100942, new PbWriter().Int(1, id).Int(2, mid).Int(3, state).ToArray(), ct);
    /// <summary>Dùng vật phẩm trong túi: UseItem 203003 {count, itemId = id duy nhất}.</summary>
    public Task UseItemAsync(long uid, int count = 1, CancellationToken ct = default)
        => SendAsync(203003, new PbWriter().Int(1, count).Int(2, uid).ToArray(), ct);

    private readonly HashSet<int> _myBuffs = new();
    public bool HasBuff(int buffCfgId) { lock (_viewLock) return _myBuffs.Contains(buffCfgId); }
    private void ParseBuff(List<PbField> f, bool add)
    {
        if (Pb.Long(f, 3) != Info.RoleId) return;
        lock (_viewLock) { if (add) _myBuffs.Add(Pb.Int(f, 2)); else _myBuffs.Remove(Pb.Int(f, 2)); }
    }

    private void ParsePlayerInfo(byte[] body)
    {
        var f = Pb.Parse(body);
        Info.SkillIds = Pb.SubAll(f, 4).Select(sk => Pb.Int(sk, 1)).Where(i => i > 0).ToList();
        var basic = Pb.Sub(f, 1);
        var info = Pb.Sub(basic, 1);
        string name = Pb.Str(info, 2);
        if (name.Length > 0)
        {
            Info.Name = name;
            Info.Level = Pb.Int(info, 3);
            Info.Career = Pb.Int(info, 4);
            Info.Union = Pb.Str(info, 8);
            Info.Fight = Pb.Int(info, 11);
            int mapId = Pb.Int(info, 22);
            if (mapId > 0 && Info.MapId == 0) Info.MapId = mapId;
            Info.GotPlayerInfo = true;
        }
    }

    // Server báo: nhân vật đang vào bản đồ mid, kênh line (chưa có toạ độ)
    private void ParseTryEnterMap(byte[] body)
    {
        var f = Pb.Parse(body);
        int mid = Pb.Int(f, 1), line = Pb.Int(f, 2);
        if (mid > 0) { Info.MapId = mid; Info.Line = line; Info.GotTryEnter = true; }
    }

    private void ParseLoginMap(byte[] body)
    {
        var f = Pb.Parse(body);
        ClearView();
        LoginMapSeq++;
        Info.MapId = Pb.Int(f, 2);
        Info.Line = Pb.Int(f, 3);
        Info.X = Pb.Int(f, 4);
        Info.Y = Pb.Int(f, 5);
        Info.GotMap = true;
        MapChanged?.Invoke(Info);
    }

    /// <summary>Vị trí/map đổi (ResLoginMap hoặc ResChangeMap).</summary>
    public event Action<InGameInfo>? MapChanged;

    // Server báo đổi map (dịch chuyển): có sẵn x,y đích. Client thật tải cảnh xong rồi gửi ReqLoginMap (100301, rỗng) để vào map.
    private void ParseChangeMap(byte[] body)
    {
        var f = Pb.Parse(body);
        Info.MapId = Pb.Int(f, 1);
        Info.Line = Pb.Int(f, 2);
        Info.X = Pb.Int(f, 3);
        Info.Y = Pb.Int(f, 4);
        Info.GotMap = true;
        Log?.Invoke($"Server báo đổi map -> {Info.MapId} {GameData.MapName(Info.MapId)} kênh {Info.Line} tại ({Info.X}, {Info.Y})");
        MapChanged?.Invoke(Info);
        _ = Task.Run(async () =>
        {
            try { await Task.Delay(1000); await _sock.SendAsync(100301, null, CancellationToken.None); } catch { }
        });
    }

    /// <summary>Dịch chuyển kiểu client mod: ReqCallFlag 100313 {mapId, line, x, y} (không gửi type).</summary>
    public Task CallFlagAsync(int mapId, int line, int x, int y, CancellationToken ct = default)
        => SendAsync(100313, new PbWriter().Int(3, mapId).Int(4, line).Int(5, x).Int(6, y).ToArray(), ct);

    /// <summary>Dịch chuyển bằng điểm dịch chuyển (cfg_Map_transfer.id), giống client: ReqTransferTransmit 100308.</summary>
    public async Task TransferAsync(int transferId, int line, CancellationToken ct = default)
    {
        var body = new PbWriter().Int(1, transferId).Int(2, line).ToArray();
        await SendAsync(100308, body, ct);
    }

    private void StartBeat()
    {
        StopBeat();
        _beat = new CancellationTokenSource();
        var ct = _beat.Token;
        _ = Task.Run(async () =>
        {
            int tick = 0;
            try
            {
                while (!ct.IsCancellationRequested)
                {
                    await Task.Delay(5000, ct);
                    tick++;
                    await _sock.SendAsync(303015, null, ct); // gói rỗng ~5 giây (keepalive tầng khung)
                    if (tick % 3 == 0)
                    {
                        long ms = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
                        await _sock.SendAsync(1011, new PbWriter().Int(1, ms).ToArray(), ct);
                    }
                }
            }
            catch { }
        });
    }

    private void StopBeat() { try { _beat?.Cancel(); } catch { } _beat = null; }

    public void Dispose() { StopBeat(); _sock.Dispose(); }
}
