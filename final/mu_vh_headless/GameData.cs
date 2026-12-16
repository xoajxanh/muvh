// =========================================================================
// [MOD FEATURE]: MU BOT - BANG TRA CUU: ten goi tin (message_ids.tsv) va ten map (map_names.txt)
// Nguon: trich tu bundle Lua / cfg_Map_map cua ban decompiled.
// =========================================================================
using System.IO;

namespace MuBot;

public static class GameData
{
    private static Dictionary<int, string>? _msg;
    private static Dictionary<int, string>? _maps;
    private static string Dir => Path.Combine(AppContext.BaseDirectory, "data");

    public static string MessageName(int id)
    {
        _msg ??= LoadMessages();
        return _msg.TryGetValue(id, out var n) ? n : "?";
    }

    public static string MapName(int mapId)
    {
        _maps ??= LoadMaps();
        return _maps.TryGetValue(mapId, out var n) ? n : "?";
    }

    private static Dictionary<int, string> LoadMessages()
    {
        var d = new Dictionary<int, string>();
        try
        {
            foreach (var line in File.ReadLines(Path.Combine(Dir, "message_ids.tsv")).Skip(1))
            {
                var p = line.Split('\t');
                if (p.Length >= 2 && int.TryParse(p[0], out int id)) d[id] = p[1];
            }
        }
        catch { }
        return d;
    }

    private static Dictionary<int, string> LoadMaps()
    {
        var d = new Dictionary<int, string>();
        try
        {
            foreach (var line in File.ReadLines(Path.Combine(Dir, "map_names.txt")))
            {
                int c = line.IndexOf(':');
                if (c > 0 && int.TryParse(line[..c].Trim(), out int id)) d[id] = line[(c + 1)..].Trim();
            }
        }
        catch { }
        return d;
    }
}
