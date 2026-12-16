// =========================================================================
// [MOD FEATURE]: MU BOT - CAI DAT FARM VANG (map VIP). Port tu tab MAP VIP cua client mod.
// Du lieu map/boss: data\farm_maps.json (trich tu Mod_MapsConfig_vip/ts/tl/ln cua client). Cai dat luu: userdata\farm_settings.json
// Khoa boss = "<mapId>_<bossId>" (client: mapId*1e8 + id).
// =========================================================================
using System.IO;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace MuBot;

public sealed class FarmBossDef { public long Id { get; set; } public string Name { get; set; } = ""; }
public sealed class FarmMapDef { public int MapId { get; set; } public string Title { get; set; } = ""; public List<FarmBossDef> Bosses { get; set; } = new(); }

public sealed record FarmFamily(string Key, string Label, int Tiers, Func<int, string> TierLabel);

public sealed record FarmSpot(int Map, int X, int Y);

public sealed class FarmSettings : ICombatSettings
{
    /// <summary>File lưu của tài khoản này (userdata\farm\&lt;email&gt;.json).</summary>
    [JsonIgnore] public string? FilePath { get; set; }

    public void Save()
    {
        if (FilePath == null) return;
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(FilePath)!);
            File.WriteAllText(FilePath, JsonSerializer.Serialize(this, new JsonSerializerOptions { WriteIndented = true }));
        }
        catch { }
    }

    /// <summary>Chép toàn bộ cấu hình farm từ acc khác vào acc này (giữ nguyên đối tượng để engine đang chạy đọc được giá trị mới).
    /// Không chép BossRefreshSec: chu kỳ lấy dữ liệu boss theo từng nhân vật/server.</summary>
    public void CopyFrom(FarmSettings o)
    {
        FamOn = new Dictionary<string, bool>(o.FamOn);
        FamTier = new Dictionary<string, int>(o.FamTier);
        Channels = (bool[])o.Channels.Clone();
        Bosses = new HashSet<string>(o.Bosses);
        Limits = new Dictionary<string, string>(o.Limits);
        ReturnCoord = o.ReturnCoord; CoordOn = o.CoordOn;
        TrainOn = o.TrainOn; TrainCoord = o.TrainCoord;
        KeepGold = o.KeepGold; SmeltMaxC = o.SmeltMaxC; StoneAuto = o.StoneAuto; StoneKeep = o.StoneKeep;
        AttackRangeMult = o.AttackRangeMult; DetectRange = o.DetectRange; AutoAoe = o.AutoAoe;
    }

    /// <summary>Họ map nào đang ON (mặc định chỉ Hoang Dã).</summary>
    public Dictionary<string, bool> FamOn { get; set; } = new() { ["hd"] = true };
    /// <summary>Tầng đang chọn trong popup của từng họ.</summary>
    public Dictionary<string, int> FamTier { get; set; } = new();
    /// <summary>Kênh 1/2/3 được phép đánh.</summary>
    public bool[] Channels { get; set; } = { true, true, true };
    /// <summary>Boss đã chọn (khoá "mapId_bossId").</summary>
    public HashSet<string> Bosses { get; set; } = new();
    /// <summary>Giới hạn số lần giết từng boss (khoá như trên; trống/0 = không giới hạn).</summary>
    public Dictionary<string, string> Limits { get; set; } = new();
    public string ReturnCoord { get; set; } = "";
    public bool CoordOn { get; set; } = true;
    /// <summary>Cấu hình AUTO BOSS (riêng hoàn toàn với AUTO VÀNG; chỉ chung file lưu theo tài khoản).</summary>
    public BossSettings AutoBoss { get; set; } = new();
    /// <summary>Điểm Train Gốc "mapId#x#y": 7:50–8:05 farm vàng tự tắt thì bay về đây đánh quái.</summary>
    public bool TrainOn { get; set; }
    public string TrainCoord { get; set; } = "";
    public bool KeepGold { get; set; } = true;
    public int SmeltMaxC { get; set; }
    public bool StoneAuto { get; set; }
    public int StoneKeep { get; set; }
    /// <summary>Chu kỳ luồng ngầm lấy dữ liệu boss (giây), theo từng nhân vật (mỗi server có thể khác).</summary>
    public int BossRefreshSec { get; set; } = 5;
    /// <summary>Hệ số tầm đánh (nhân vào releaseDistance của skill), như client mod: 0.1..1.8, mặc định 1.8.</summary>
    public double AttackRangeMult { get; set; } = 1.8;
    /// <summary>Phát hiện địch (ô) = bán kính quét quái của AutoFight, như client mod: 0..15, mặc định 15.</summary>
    public int DetectRange { get; set; } = 15;
    /// <summary>AUTO AOE (như lệnh /autoaoe của client mod): ở bãi farm ưu tiên chiêu AOE theo lớp nhân vật. Mặc định bật.</summary>
    public bool AutoAoe { get; set; } = true;
}

public static class FarmData
{
    public static readonly FarmFamily[] Families =
    {
        new("hd", "MAP HOANG DÃ", 15, n => $"HV{n + 6}(C{n})"),
        new("ts", "MAP TRANG SỨC", 15, n => $"Bí Cảnh {n}"),
        new("tl", "MAP THÍ LUYỆN", 14, n => $"T.Luyện {n}"),
        new("ln", "MAP LUYỆN NGỤC", 13, n => $"L.Ngục {n}"),
    };

    private static Dictionary<string, Dictionary<string, List<FarmMapDef>>>? _maps;

    public static List<FarmMapDef> Maps(string fam, int tier)
    {
        if (_maps == null)
        {
            try
            {
                string p = Path.Combine(AppContext.BaseDirectory, "data", "farm_maps.json");
                _maps = JsonSerializer.Deserialize<Dictionary<string, Dictionary<string, List<FarmMapDef>>>>(
                    File.ReadAllText(p), new JsonSerializerOptions { PropertyNameCaseInsensitive = true });
            }
            catch { }
            _maps ??= new();
        }
        return _maps.TryGetValue(fam, out var t) && t.TryGetValue(tier.ToString(), out var l) ? l : new();
    }

    public static string BossKey(int mapId, long bossId) => $"{mapId}_{bossId}";

    /// <summary>Số kênh của map VIP (như Mod_VipChannelCount của client): Hoang Dã (1014xx) 3 kênh; Bí Cảnh / Thí Luyện / Luyện Ngục 1 kênh.</summary>
    public static int ChannelCount(int mapId) => mapId / 100 == 1014 ? 3 : 1;

    /// <summary>Số boss đã chọn của 1 họ (hiện trên nút CÀI ĐẶT).</summary>
    public static int SelCount(FarmFamily f, FarmSettings s)
    {
        int n = 0;
        for (int t = 1; t <= f.Tiers; t++)
            foreach (var m in Maps(f.Key, t))
                foreach (var b in m.Bosses)
                    if (s.Bosses.Contains(BossKey(m.MapId, b.Id))) n++;
        return n;
    }

    // Toạ độ farm: "mapId#x#y;mapId#x#y" (chấp nhận cả dạng cũ "mapId;x#y")
    public static List<FarmSpot> ParseSpots(string str)
    {
        var res = new List<FarmSpot>();
        int? lead = null;
        foreach (var raw in (str ?? "").Split(';', StringSplitOptions.RemoveEmptyEntries))
        {
            string seg = new string(raw.Where(c => !char.IsWhiteSpace(c)).ToArray());
            var a = seg.Split('#');
            if (a.Length == 3 && int.TryParse(a[0], out int m) && int.TryParse(a[1], out int x) && int.TryParse(a[2], out int y)) res.Add(new(m, x, y));
            else if (a.Length == 2 && lead != null && int.TryParse(a[0], out x) && int.TryParse(a[1], out y)) res.Add(new(lead.Value, x, y));
            else if (a.Length == 1 && res.Count == 0 && int.TryParse(a[0], out int ld)) lead = ld;
        }
        return res;
    }

    public static string SerializeSpots(IEnumerable<FarmSpot> spots) => string.Join(";", spots.Select(s => $"{s.Map}#{s.X}#{s.Y}"));
}

/// <summary>Cài đặt FARM VÀNG theo TỪNG TÀI KHOẢN: userdata\farm\&lt;email&gt;.json (mỗi acc một file, không dùng chung).</summary>
public static class FarmStore
{
    private static string Dir => Path.Combine(AccountStore.DataDir, "farm");

    public static string PathFor(string email)
    {
        string safe = string.Concat(email.Trim().ToLowerInvariant().Select(c => Path.GetInvalidFileNameChars().Contains(c) ? '_' : c));
        return Path.Combine(Dir, safe + ".json");
    }

    public static FarmSettings Load(string email)
    {
        string path = PathFor(email);
        FarmSettings? s = null;
        try { if (File.Exists(path)) s = JsonSerializer.Deserialize<FarmSettings>(File.ReadAllText(path)); } catch { }
        s ??= new FarmSettings();
        if (s.Channels == null || s.Channels.Length != 3) s.Channels = new[] { true, true, true };
        s.FilePath = path;
        return s;
    }

    /// <summary>Đổi email của acc: chuyển file cài đặt sang tên mới.</summary>
    public static void Rename(string oldEmail, string newEmail)
    {
        try
        {
            string a = PathFor(oldEmail), b = PathFor(newEmail);
            if (a != b && File.Exists(a) && !File.Exists(b)) File.Move(a, b);
        }
        catch { }
    }

    public static void Delete(string email) { try { File.Delete(PathFor(email)); } catch { } }
}
