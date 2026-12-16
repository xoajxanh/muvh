// =========================================================================
// [MOD FEATURE]: MU BOT - CAU HINH AUTO BOSS (thuong) - RIENG, khong dung chung gi voi AUTO VANG
// =========================================================================
using System.IO;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace MuBot;

public sealed class BossSettings : ICombatSettings
{
    /// <summary>Boss đã chọn (khoá "mapId_bossId").</summary>
    public HashSet<string> Bosses { get; set; } = new();
    /// <summary>Giới hạn số con mỗi boss, tính từ lúc bấm bật (0 = không giới hạn).</summary>
    public Dictionary<string, int> Limits { get; set; } = new();
    /// <summary>Boss máu dưới X% và đang thuộc người khác = bị KS, bỏ qua (0 = tắt).</summary>
    public int SkipHpPct { get; set; } = 90;
    /// <summary>Chờ nhặt đồ sau khi boss chết / sạch Map Ẩn (giây).</summary>
    public int LootWaitSec { get; set; } = 5;

    public bool SpotOn { get; set; } = true;
    /// <summary>Bãi farm khi hết boss: "mapId#x#y;mapId#x#y".</summary>
    public string SpotCoord { get; set; } = "";

    public bool HiddenOn { get; set; }
    public bool HiddenDiamond { get; set; }
    public bool HiddenExpCard { get; set; }
    /// <summary>Số Map Ẩn tối đa vào từ lúc bấm bật (0 = không giới hạn).</summary>
    public int HiddenLimit { get; set; }

    public double AttackRangeMult { get; set; } = 1.8;
    public int DetectRange { get; set; } = 15;
    public bool AutoAoe { get; set; } = true;

    /// <summary>Chuyển hiện tại của nhân vật (để xác định cột tách đồ), mặc định 8 như client.</summary>
    public int CurTier { get; set; } = 8;
    /// <summary>Cài đặt tách đồ: "Ring_C8", "Hat_C7", "Fumo_C8", "KeepGood_C8", "KeepGoodTV_C8", "KeepGoodJS_C8"...</summary>
    public Dictionary<string, bool> Smelt { get; set; } = new();
    /// <summary>Quy định dòng ngon: "EquipTV_Weapon_Main|atk2"... (chưa lưu = bật, như client).</summary>
    public Dictionary<string, bool> Good { get; set; } = new();

    public bool SmeltOn(string key) => Smelt.TryGetValue(key, out var v) ? v : key.StartsWith("KeepGood");
    public bool GoodOn(string cat, string key) => !Good.TryGetValue(cat + "|" + key, out var v) || v;

    public void CopyFrom(BossSettings o)
    {
        var c = JsonSerializer.Deserialize<BossSettings>(JsonSerializer.Serialize(o))!; // bản sao sâu
        Bosses = c.Bosses; Limits = c.Limits; SkipHpPct = c.SkipHpPct; LootWaitSec = c.LootWaitSec;
        SpotOn = c.SpotOn; SpotCoord = c.SpotCoord;
        HiddenOn = c.HiddenOn; HiddenDiamond = c.HiddenDiamond; HiddenExpCard = c.HiddenExpCard; HiddenLimit = c.HiddenLimit;
        AttackRangeMult = c.AttackRangeMult; DetectRange = c.DetectRange; AutoAoe = c.AutoAoe;
        CurTier = c.CurTier; Smelt = c.Smelt; Good = c.Good;
    }
}

public sealed class BossDef
{
    [JsonPropertyName("id")] public long Id { get; set; }
    [JsonPropertyName("name")] public string Name { get; set; } = "";
    [JsonPropertyName("spots")] public int[][] Spots { get; set; } = Array.Empty<int[]>();
    [JsonPropertyName("gates")] public long[] Gates { get; set; } = Array.Empty<long>();
}

public sealed class BossMapDef
{
    [JsonPropertyName("map")] public int MapId { get; set; }
    [JsonPropertyName("title")] public string Title { get; set; } = "";
    [JsonPropertyName("bosses")] public List<BossDef> Bosses { get; set; } = new();
}

public sealed class BossTierDef
{
    [JsonPropertyName("tier")] public int Tier { get; set; }
    [JsonPropertyName("maps")] public List<BossMapDef> Maps { get; set; } = new();
}

/// <summary>data\boss_maps.json: bảng boss C1-C15 trích từ client mod (Mod_MapsConfig_c1..c15 + Mod_BossTransferCoords).</summary>
public static class BossData
{
    private static List<BossTierDef>? _tiers;
    public static List<BossTierDef> Tiers
    {
        get
        {
            if (_tiers != null) return _tiers;
            try { _tiers = JsonSerializer.Deserialize<List<BossTierDef>>(File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "data", "boss_maps.json"))); }
            catch { }
            return _tiers ??= new();
        }
    }
}
