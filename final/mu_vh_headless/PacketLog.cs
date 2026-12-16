using System.Collections.Concurrent;
using System.IO;

namespace MuBot;

/// <summary>Log gói tin: mỗi bộ email-server một file logs\packets_&lt;email&gt;_S&lt;server&gt;.txt, tối đa 5000 dòng.</summary>
public sealed class PacketLog
{
    private const int MaxLines = 5000, KeepLines = 4000;
    private static readonly ConcurrentDictionary<string, PacketLog> Files = new(StringComparer.OrdinalIgnoreCase);
    private static readonly object CleanGate = new();
    private static bool _cleaned;

    private readonly object _gate = new();
    private readonly string _path;
    private readonly Queue<string> _lines = new();
    private StreamWriter? _writer;

    private PacketLog(string path) => _path = path;

    public static void Write(string dir, string key, string text)
    {
        CleanOld(dir);
        string name = string.Join("_", key.Trim().ToLowerInvariant().Split(Path.GetInvalidFileNameChars()));
        Files.GetOrAdd(Path.Combine(dir, $"packets_{name}.txt"), p => new PacketLog(p)).Append(text);
    }

    private void Append(string text)
    {
        lock (_gate)
        {
            if (_writer == null) Open();
            var added = text.TrimEnd('\r', '\n').Split('\n');
            for (int i = 0; i < added.Length; i++) { added[i] = added[i].TrimEnd('\r'); _lines.Enqueue(added[i]); }
            if (_lines.Count <= MaxLines) { foreach (var line in added) _writer!.WriteLine(line); }
            else Rewrite();
        }
    }

    /// <summary>Nạp lại phần cuối file của chính tài khoản này rồi ghi tiếp.</summary>
    private void Open()
    {
        _lines.Clear();
        if (File.Exists(_path))
            foreach (var line in File.ReadLines(_path))
            {
                _lines.Enqueue(line);
                if (_lines.Count > KeepLines) _lines.Dequeue();
            }
        var fs = new FileStream(_path, FileMode.OpenOrCreate, FileAccess.Write, FileShare.ReadWrite);
        _writer = new StreamWriter(fs) { AutoFlush = true };
        Rewrite();
    }

    /// <summary>Bỏ phần cũ, ghi lại file từ đầu (chừa chỗ để không phải ghi lại theo từng gói).</summary>
    private void Rewrite()
    {
        while (_lines.Count > KeepLines) _lines.Dequeue();
        _writer!.BaseStream.SetLength(0);
        foreach (var line in _lines) _writer.WriteLine(line);
    }

    /// <summary>Dọn log kiểu cũ (packets_ngày_giờ.txt và packets.txt chung), có thể lên vài GB.</summary>
    private static void CleanOld(string dir)
    {
        lock (CleanGate)
        {
            if (_cleaned) return;
            _cleaned = true;
            foreach (var old in Directory.GetFiles(dir, "packets*.txt"))
            {
                if (!System.Text.RegularExpressions.Regex.IsMatch(Path.GetFileName(old), @"^packets(_\d{8}_\d{6}(_[^@]*)?)?\.txt$")) continue;
                try { File.Delete(old); } catch (IOException) { } catch (UnauthorizedAccessException) { }
            }
        }
    }
}
