// =========================================================================
// [MOD FEATURE]: MU BOT - DANH SACH MAY CHU (tai serverlist_<pid>.txt + giai ma ReplaceValue)
// Mo ta: Game tai file nay roi giai ma bang CS.Encryption.ReplaceValue (thay ky tu 1-1/1-nhieu).
//        Bang giai ma nam o data\replace_map.json (key = ky tu ma hoa, value = chuoi giai ra).
//        Moi may chu la mang: [1]=ten, [2]=host, [3]=trang thai, [4]=cong, [5]=id (theo LoginData.lua).
// =========================================================================
using System.IO;
using System.Net.Http;
using System.Text;
using System.Text.Json;

namespace MuBot;

public sealed record ServerEntry(string Name, string Host, int State, int Port, int Id)
{
    public override string ToString() => $"[{Id}] {Name}";
}

public static class ServerList
{
    public const string Url = "https://list-qj2yn.muvh.vn/serverlist/android/serverlist_1320.txt";
    private static string MapPath => Path.Combine(AppContext.BaseDirectory, "data", "replace_map.json");

    public static async Task<List<ServerEntry>> FetchAsync(CancellationToken ct = default)
    {
        using var http = new HttpClient { Timeout = TimeSpan.FromSeconds(20) };
        string raw = await http.GetStringAsync(Url, ct);
        string json = raw.TrimStart().StartsWith("{\"") ? raw : Decode(raw);
        return Parse(json);
    }

    public static string Decode(string cipher)
    {
        if (!File.Exists(MapPath))
            throw new Exception("Chưa có bảng giải mã danh sách server (data\\replace_map.json).");
        var map = JsonSerializer.Deserialize<Dictionary<string, string>>(File.ReadAllText(MapPath, Encoding.UTF8)) ?? [];
        var sb = new StringBuilder(cipher.Length);
        foreach (char c in cipher)
            sb.Append(map.TryGetValue(c.ToString(), out var r) ? r : c.ToString());
        return sb.ToString();
    }

    public static List<ServerEntry> Parse(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var list = new List<ServerEntry>();
        if (!doc.RootElement.TryGetProperty("server_lists", out var arr)) throw new Exception("Danh sách server không có khóa server_lists.");
        foreach (var e in arr.EnumerateArray())
        {
            if (e.ValueKind != JsonValueKind.Array || e.GetArrayLength() < 5) continue;
            list.Add(new ServerEntry(Txt(e[0]), Txt(e[1]), (int)Num(e[2]), (int)Num(e[3]), (int)Num(e[4])));
        }
        return list;
    }

    private static string Txt(JsonElement e) => e.ValueKind == JsonValueKind.String ? e.GetString() ?? "" : e.GetRawText();
    private static long Num(JsonElement e)
        => e.ValueKind == JsonValueKind.Number ? e.GetInt64() : long.TryParse(e.GetString(), out var v) ? v : 0;
}
