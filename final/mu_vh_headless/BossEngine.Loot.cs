// =========================================================================
// [MOD FEATURE]: MU BOT - AUTO BOSS: HUT DO, THU HOI, TACH DO GIU DONG NGON
// Port tu Mod_PerformBagRecycle / Mod_ExecuteAutoSmelt / Mod_IsGoodItem / Mod_SmeltEffTier cua client mod.
// =========================================================================
using System.Globalization;

namespace MuBot;

public sealed partial class BossEngine
{
    private readonly Dictionary<long, int> _pickTries = new();
    private readonly Dictionary<long, DateTime> _recycleSent = new();
    private readonly Dictionary<long, DateTime> _smeltSent = new();
    private readonly HashSet<long> _smeltFail = new();

    private static Dictionary<string, int[]>? _items;          // itemId -> [type, subType, quality, needLevel, suitId, destroy]
    private static Dictionary<string, string[]>? _excAttrs;    // attributeName -> [kiểu tính, mẫu chữ]
    private static int[]? ItemCfg(int id)
    {
        _items ??= LoadJson<Dictionary<string, int[]>>("items.json") ?? new();
        return _items.TryGetValue(id.ToString(), out var v) ? v : null;
    }

    /// <summary>Hút đồ trong <paramref name="seconds"/> giây (0 = hút 1 lượt); mỗi món xin hút tối đa 3 lần.</summary>
    /// <summary>Gửi lệnh hút 1 lượt mọi món đang thấy trên đất (mỗi món tối đa 3 lần); trả về số món đã gửi.</summary>
    private async Task<int> PickGroundAsync(CancellationToken ct)
    {
        var all = _s.GroundSnapshot().Select(g => g.Id).ToList();
        var present = all.ToHashSet();
        foreach (var k in _pickTries.Keys.Where(k => !present.Contains(k)).ToList()) _pickTries.Remove(k);
        var ids = all.Where(i => _pickTries.GetValueOrDefault(i) < 3).ToList();
        if (ids.Count == 0) return 0;
        foreach (var i in ids) _pickTries[i] = _pickTries.GetValueOrDefault(i) + 1;
        await _s.PickUpAsync(ids, ct);
        return ids.Count;
    }

    private async Task WaitLootAsync(int seconds, CancellationToken ct)
    {
        var end = DateTime.UtcNow.AddSeconds(seconds);
        int got = 0;
        do
        {
            await Task.Delay(300, ct);
            got += await PickGroundAsync(ct);
        } while (DateTime.UtcNow < end && !ct.IsCancellationRequested);
        if (got > 0) _log($"[Hút] Đã gửi lệnh hút {got} món.");
        if (seconds > 0) await Task.Delay(400, ct); // chờ túi cập nhật
    }

    private static bool IsArmor(int sub) => sub >= 13 && sub <= 17;
    private static bool IsWeapon(int sub) => (sub >= 1 && sub <= 12) || sub == 24 || sub == 25 || sub == 56 || sub == 57 || sub == 81;
    private static bool IsSetWeapon(int sub) => (sub >= 101 && sub <= 112) || sub == 124 || sub == 125 || sub == 156 || sub == 157 || sub == 181;

    /// <summary>Đồ đã nâng cấp: cường hóa, gia cường, tái sinh, kỹ năng trang sức bộ (và đồ dung nếu không bỏ qua) — không bao giờ tách/thu hồi.</summary>
    private static bool Enhanced(BagItem b, bool ignoreCanSmelt) =>
        b.Intensify > 0 || b.Additional > 0 || b.HasRegen || (!ignoreCanSmelt && b.CanSmelt) || b.HasSpecial;

    // ---------------- mô tả dòng Trác Việt + khớp dòng ngon (như client) ----------------
    private static List<string> Lines(BagItem b)
    {
        _excAttrs ??= LoadJson<Dictionary<string, string[]>>("exc_attrs.json") ?? new();
        var res = new List<string>();
        foreach (var (name, v) in b.Exc)
        {
            if (v == 0) continue;
            if (!_excAttrs.TryGetValue(name, out var a)) { res.Add(name.ToLowerInvariant()); continue; } // dòng lạ: không khớp quy định nào
            string F(double d) => Math.Round(d, 1).ToString("0.#", CultureInfo.InvariantCulture);
            string num, suffix = "";
            switch (a[0])
            {
                case "tTRatio": num = Math.Floor(v * 0.01).ToString(CultureInfo.InvariantCulture); suffix = "%"; break;
                case "ratioInterval": num = F(v * 0.01); suffix = "%"; break;
                case "fixed": num = Math.Floor(10000.0 / v + 0.5).ToString(CultureInfo.InvariantCulture); break;
                case "fixedInterval": num = F(10000.0 / v); break;
                default: num = v.ToString(CultureInfo.InvariantCulture); break;
            }
            string s = a[1];
            int i = s.IndexOf('%');
            if (i >= 0 && i + 1 < s.Length && (s[i + 1] == 'd' || s[i + 1] == 's')) s = s[..i] + num + s[(i + 2)..];
            s = s.Replace("%s", suffix);
            res.Add(s.ToLowerInvariant());
        }
        return res;
    }

    private static bool Match(string s, string key)
    {
        bool H(string x) => s.Contains(x, StringComparison.Ordinal);
        bool red = H("giảm");
        return key switch
        {
            "atk2" => H("tấn công") && H("2") && H("%"),
            "speed7" => H("công tốc") && H("7"),
            "crit10" => H("trác việt") && H("10"),
            "atk_lv20" => H("cấp/20") || (H("tấn công") && H("cấp")),
            "hp4" => H("hp") && H("4"),
            "def10" => H("phòng ngự") && H("10"),
            "reflect5" => H("phản") && H("5"),
            "gold10" => H("vàng") && H("10"),
            "speed2" => H("công tốc") && H("2"),
            "atk1" => H("tấn công") && H("1") && H("%"),
            "crit3" => H("trác việt") && H("3"),
            "reflect4" => H("phản") && H("4"),
            "dmgred2" => red && H("2"),
            "hp3" => H("hp") && H("3"),
            "def5" => H("phòng ngự") && H("5"),
            "gold5" => H("vàng") && H("5"),
            "dmgred4" => red && H("4"),
            "speed3" => H("công tốc") && H("3"),
            "def4" => H("phòng ngự") && H("4"),
            "reflect2" => H("phản") && H("2"),
            _ => false,
        };
    }

    public static readonly Dictionary<string, string> OptNames = new()
    {
        ["atk2"] = "Tấn công +2.0%", ["speed7"] = "Công tốc +7", ["crit10"] = "Đòn TV +10.0%", ["atk_lv20"] = "Atk +cấp/20",
        ["hp4"] = "HP tối đa +4.0%", ["def10"] = "Phòng ngự +10%", ["reflect5"] = "Phản DMG +5.0%", ["gold10"] = "Vàng tăng +10%",
        ["speed2"] = "Công tốc +2", ["atk1"] = "Tấn công +1.0%", ["crit3"] = "Đòn TV +3.0%",
        ["reflect4"] = "Phản DMG +4.0%", ["dmgred2"] = "ST giảm +2.0%", ["hp3"] = "HP tối đa +3.0%", ["def5"] = "Phòng ngự +5.0%",
        ["gold5"] = "Vàng tăng +5.0%", ["dmgred4"] = "ST giảm +4.0%", ["speed3"] = "Công tốc +3", ["def4"] = "Phòng ngự +4.0%",
        ["reflect2"] = "Phản DMG +2.0%",
    };

    /// <summary>Các nhóm quy định dòng ngon: (khoá, tiêu đề, các dòng).</summary>
    public static readonly (string Cat, string Title, string[] Keys)[] GoodGroups =
    {
        ("EquipTV_Weapon_Main", "Vũ khí Trác Việt — dòng chính", new[] { "atk2", "speed7", "crit10", "atk_lv20" }),
        ("EquipTV_Weapon_Sub", "Vũ khí Trác Việt — dòng phụ", new[] { "atk2", "speed7", "crit10", "atk_lv20" }),
        ("EquipTV_Armor_Main", "Trang phục Trác Việt — dòng chính", new[] { "hp4", "def10", "reflect5", "gold10" }),
        ("EquipTV_Armor_Sub", "Trang phục Trác Việt — dòng phụ", new[] { "hp4", "def10", "reflect5", "gold10" }),
        ("JewelryTV_Ring", "Nhẫn Trác Việt", new[] { "speed2", "atk1", "crit3", "atk_lv20" }),
        ("JewelryTV_Necklace", "Dây chuyền Trác Việt", new[] { "speed2", "atk1", "crit3", "atk_lv20" }),
        ("JewelryTV_Earring", "Khuyên tai Trác Việt", new[] { "reflect4", "dmgred2", "hp3", "def5", "gold5" }),
        ("Set_Weapon", "Vũ khí chuyển sinh", new[] { "atk2", "speed7", "crit10", "atk_lv20" }),
        ("Set_Armor", "Trang phục chuyển sinh", new[] { "dmgred4", "hp4", "def10", "reflect5", "gold10" }),
        ("Set_RingNecklace", "Nhẫn / dây chuyền chuyển sinh", new[] { "atk2", "speed3" }),
        ("Set_Earring", "Khuyên tai chuyển sinh", new[] { "hp3", "def4", "reflect2", "gold10" }),
    };

    private string[] Active(string cat) => GoodGroups.First(g => g.Cat == cat).Keys.Where(k => _cfg.GoodOn(cat, k)).ToArray();

    /// <summary>Đồ "ngon" (Mod_IsGoodItem): đồ đeo Trác Việt cần 1 dòng chính + 1 dòng phụ; trang sức và đồ chuyển sinh cần MỌI dòng đều nằm trong quy định.</summary>
    private bool IsGood(BagItem b, int sub, List<string> lines, bool ignoreCanSmelt)
    {
        if (Enhanced(b, ignoreCanSmelt)) return true;
        if (lines.Count == 0) return false;
        if (IsWeapon(sub) || IsArmor(sub))
        {
            string cat = IsWeapon(sub) ? "EquipTV_Weapon" : "EquipTV_Armor";
            var main = Active(cat + "_Main"); var second = Active(cat + "_Sub");
            if (main.Length == 0 && second.Length == 0) return true;
            if (second.Length == 0) return lines.Any(l => main.Any(k => Match(l, k)));
            if (main.Length == 0) return lines.Any(l => second.Any(k => Match(l, k)));
            for (int i = 0; i < lines.Count; i++)
                if (main.Any(k => Match(lines[i], k)))
                    for (int j = 0; j < lines.Count; j++)
                        if (i != j && second.Any(k => Match(lines[j], k))) return true;
            return false;
        }
        string? pure = sub == 18 ? "JewelryTV_Ring" : sub == 19 ? "JewelryTV_Necklace" : sub == 26 ? "JewelryTV_Earring"
            : IsSetWeapon(sub) ? "Set_Weapon" : sub >= 113 && sub <= 117 ? "Set_Armor"
            : sub is 35 or 36 or 38 ? "Set_RingNecklace" : sub is 34 or 37 ? "Set_Earring" : null;
        if (pure == null) return false;
        var ok = Active(pure);
        return ok.Length == 0 || lines.All(l => ok.Any(k => Match(l, k)));
    }

    // ---------------- thu hồi ----------------
    /// <summary>Thu hồi vũ khí/trang phục đeo: không dòng Trác Việt, hoặc có dòng nhưng không đạt quy định; giữ đồ đã nâng cấp.</summary>
    private async Task RecycleAsync(CancellationToken ct, bool quiet = false)
    {
        if (!_s.BagLoaded) { if (!quiet) _log("[Thu hồi] Chưa nhận được dữ liệu túi đồ."); return; }
        var now = DateTime.UtcNow;
        foreach (var id in _recycleSent.Where(kv => (now - kv.Value).TotalSeconds > 5).Select(kv => kv.Key).ToList()) _recycleSent.Remove(id);
        var map = new List<(long, long)>();
        int good = 0, seen = 0;
        foreach (var b in _s.BagSnapshot())
        {
            var c = ItemCfg(b.ItemId);
            if (c == null || c[0] != 2) continue;
            int sub = c[1];
            if (!(IsArmor(sub) || IsWeapon(sub))) continue;
            seen++;
            if (IsGood(b, sub, Lines(b), false)) { good++; continue; }
            if (_recycleSent.ContainsKey(b.Id)) continue;
            map.Add((b.Id, Math.Max(1, b.Count)));
        }
        if (map.Count == 0) { if (!quiet) _log($"[Thu hồi] Không có món cần thu hồi (túi có {seen} vũ khí/giáp, giữ {good})."); return; }
        foreach (var (id, _) in map) _recycleSent[id] = now;
        await _s.RecycleAsync(map, ct);
        _log($"[Thu hồi] Đã thu hồi {map.Count} món (giữ {good} món đồ ngon/đã nâng cấp).");
    }

    // ---------------- tách đồ ----------------
    private int EffTier(int t, bool tv) => Math.Max(t, Math.Max(1, _cfg.CurTier - (tv ? 3 : 2)));

    private static string? SmeltPrefix(int sub) => sub switch
    {
        35 => "RingL", 38 => "RingR", 36 => "Necklace2", 34 => "EarringL", 37 => "EarringR",
        113 => "Hat", 114 => "Armor", 115 => "Pants", 116 => "Gloves", 117 => "Boots",
        _ => IsSetWeapon(sub) ? "Weapon" : null,
    };

    private static bool OnlyGoldLines(List<string> lines) => lines.Count > 0 && lines.All(l => l.Contains("vàng") && l.Contains("tăng"));

    private async Task SmeltAsync(CancellationToken ct)
    {
        if (!_s.BagLoaded) return;
        var now = DateTime.UtcNow;
        var bag = _s.BagSnapshot();
        var present = bag.Select(b => b.Id).ToHashSet();
        foreach (var id in _smeltSent.Keys.ToList()) if (!present.Contains(id)) _smeltSent.Remove(id);
        var list = new List<long>();
        foreach (var b in bag)
        {
            var c = ItemCfg(b.ItemId);
            if (c == null || c[0] != 2) continue;
            int sub = c[1], quality = c[2], tier = c[3] / 400;
            bool dung = b.CanSmelt;
            string? key = null, keep = null;
            if (dung)
            {
                if (tier is >= 1 and <= 15) { int t = Math.Max(9, EffTier(tier, false)); key = $"Fumo_C{t}"; /* Phụ Ma có từ chuyển 9 */ keep = (sub is >= 34 and <= 38 ? "KeepGoodJS_C" : "KeepGood_C") + t; }
            }
            else if (sub is 18 or 19 or 26)
            {
                int qt = quality > 0 ? quality : tier;
                if (qt is >= 1 and <= 15) { int t = EffTier(qt, true); key = (sub == 18 ? "Ring" : sub == 19 ? "Necklace" : "Earring") + $"_C{t}"; keep = $"KeepGoodTV_C{t}"; }
            }
            else if (SmeltPrefix(sub) is { } pf && tier is >= 1 and <= 15)
            {
                int t = EffTier(tier, false); key = $"{pf}_C{t}"; keep = (sub is >= 34 and <= 38 ? "KeepGoodJS_C" : "KeepGood_C") + t;
            }
            if (key == null || !_cfg.SmeltOn(key)) continue;
            var lines = Lines(b);
            if (keep != null && _cfg.SmeltOn(keep) && IsGood(b, sub, lines, dung)) continue;
            if (OnlyGoldLines(lines) || Enhanced(b, dung) || _smeltFail.Contains(b.Id)) continue;
            if (_smeltSent.TryGetValue(b.Id, out var at) && (now - at).TotalSeconds > 4) { _smeltFail.Add(b.Id); continue; } // game từ chối
            list.Add(b.Id);
        }
        if (list.Count == 0) return;
        for (int i = 0; i < list.Count; i += 4)
        {
            var batch = list.Skip(i).Take(4).ToList();
            foreach (var id in batch) _smeltSent.TryAdd(id, now);
            await _s.DecomposeAsync(batch, ct);
        }
        _log($"[Tách] Đã gửi lệnh tách {list.Count} món.");
    }
}
