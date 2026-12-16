// =========================================================================
// [MOD FEATURE]: MU BOT - PROTOBUF TOI GIAN (doc/ghi tay, khong can sinh ma)
// Mo ta: Du cho cac goi dang nhap/vao game. Truong theo so hieu trong *.proto (xem docs cua MU_VUT).
// =========================================================================
using System.IO;
using System.Text;

namespace MuBot;

public readonly record struct PbField(int No, int Wire, ulong Varint, byte[]? Bytes);

public sealed class PbWriter
{
    private readonly MemoryStream _ms = new();

    private void Varint(ulong v)
    {
        while (v >= 0x80) { _ms.WriteByte((byte)(v | 0x80)); v >>= 7; }
        _ms.WriteByte((byte)v);
    }

    public PbWriter Int(int no, long v)
    {
        if (v == 0) return this; // proto3: giá trị mặc định không ghi
        Varint((ulong)(no << 3)); Varint((ulong)v); return this;
    }

    public PbWriter Str(int no, string? s)
    {
        if (string.IsNullOrEmpty(s)) return this;
        var b = Encoding.UTF8.GetBytes(s);
        Varint((ulong)((no << 3) | 2)); Varint((ulong)b.Length); _ms.Write(b); return this;
    }

    /// <summary>Ghi 1 message con (length-delimited).</summary>
    public PbWriter Msg(int no, byte[] body)
    {
        Varint((ulong)((no << 3) | 2)); Varint((ulong)body.Length); _ms.Write(body); return this;
    }

    /// <summary>Ghi repeated int64 dạng từng varint (parser protobuf nhận cả packed lẫn không packed).</summary>
    public PbWriter Longs(int no, IEnumerable<long> vs)
    {
        foreach (var v in vs) { Varint((ulong)(no << 3)); Varint((ulong)v); }
        return this;
    }

    public byte[] ToArray() => _ms.ToArray();
}

public static class Pb
{
    public static List<PbField> Parse(byte[]? data)
    {
        var list = new List<PbField>();
        if (data == null) return list;
        int i = 0;
        while (i < data.Length)
        {
            ulong tag = ReadVarint(data, ref i);
            int no = (int)(tag >> 3), wire = (int)(tag & 7);
            switch (wire)
            {
                case 0: list.Add(new PbField(no, 0, ReadVarint(data, ref i), null)); break;
                case 1: list.Add(new PbField(no, 1, BitConverter.ToUInt64(data, i), null)); i += 8; break;
                case 2:
                    int len = (int)ReadVarint(data, ref i);
                    if (len < 0 || i + len > data.Length) return list;
                    list.Add(new PbField(no, 2, 0, data[i..(i + len)])); i += len; break;
                case 5: list.Add(new PbField(no, 5, BitConverter.ToUInt32(data, i), null)); i += 4; break;
                default: return list; // định dạng lạ -> dừng
            }
        }
        return list;
    }

    private static ulong ReadVarint(byte[] d, ref int i)
    {
        ulong r = 0; int shift = 0;
        while (i < d.Length)
        {
            byte b = d[i++];
            r |= (ulong)(b & 0x7F) << shift;
            if ((b & 0x80) == 0) break;
            shift += 7;
        }
        return r;
    }

    /// <summary>Đọc repeated int64 (cả dạng packed lẫn từng varint).</summary>
    public static List<long> Longs(List<PbField> f, int no)
    {
        var r = new List<long>();
        foreach (var x in f.Where(x => x.No == no))
        {
            if (x.Wire == 0) r.Add((long)x.Varint);
            else if (x.Wire == 2 && x.Bytes != null)
            {
                int i = 0;
                while (i < x.Bytes.Length)
                {
                    ulong v = 0; int sh = 0;
                    while (i < x.Bytes.Length) { byte b = x.Bytes[i++]; v |= (ulong)(b & 0x7F) << sh; if ((b & 0x80) == 0) break; sh += 7; }
                    r.Add((long)v);
                }
            }
        }
        return r;
    }

    public static long Long(List<PbField> f, int no) => f.Where(x => x.No == no && x.Wire == 0).Select(x => (long)x.Varint).FirstOrDefault();
    public static int Int(List<PbField> f, int no) => (int)Long(f, no);
    public static string Str(List<PbField> f, int no)
        => f.Where(x => x.No == no && x.Wire == 2 && x.Bytes != null).Select(x => Encoding.UTF8.GetString(x.Bytes!)).FirstOrDefault() ?? "";
    public static List<PbField> Sub(List<PbField> f, int no)
        => Parse(f.Where(x => x.No == no && x.Wire == 2).Select(x => x.Bytes).FirstOrDefault());
    public static IEnumerable<List<PbField>> SubAll(List<PbField> f, int no)
        => f.Where(x => x.No == no && x.Wire == 2).Select(x => Parse(x.Bytes));

    /// <summary>Giải mã đại khái mọi thông điệp protobuf thành cây văn bản (để đọc gói chưa rõ định nghĩa).</summary>
    public static string Dump(byte[] data, int depth = 0, int maxDepth = 4)
    {
        var sb = new StringBuilder();
        DumpInto(sb, data, depth, maxDepth);
        return sb.ToString();
    }

    private static void DumpInto(StringBuilder sb, byte[] data, int depth, int maxDepth)
    {
        string pad = new(' ', depth * 2);
        var fields = ParseStrict(data);
        if (fields == null) { sb.Append(pad).Append("(không phải protobuf) hex=").AppendLine(Hex(data, 96)); return; }
        foreach (var f in fields)
        {
            switch (f.Wire)
            {
                case 0: sb.Append(pad).Append('#').Append(f.No).Append(" = ").Append((long)f.Varint).AppendLine(); break;
                case 1: sb.Append(pad).Append('#').Append(f.No).Append(" = fixed64 ").Append(f.Varint).AppendLine(); break;
                case 5: sb.Append(pad).Append('#').Append(f.No).Append(" = fixed32 ").Append(f.Varint).AppendLine(); break;
                case 2:
                    var b = f.Bytes!;
                    if (IsText(b)) { sb.Append(pad).Append('#').Append(f.No).Append(" = \"").Append(Encoding.UTF8.GetString(b)).AppendLine("\""); }
                    else if (b.Length > 0 && depth < maxDepth && ParseStrict(b) != null)
                    {
                        sb.Append(pad).Append('#').Append(f.No).Append(" {  (").Append(b.Length).AppendLine(" byte)");
                        DumpInto(sb, b, depth + 1, maxDepth);
                        sb.Append(pad).AppendLine("}");
                    }
                    else sb.Append(pad).Append('#').Append(f.No).Append(" = bytes[").Append(b.Length).Append("] ").AppendLine(Hex(b, 48));
                    break;
            }
        }
    }

    // Phân tích nghiêm ngặt: null nếu dữ liệu không đọc hết được thành các trường hợp lệ
    private static List<PbField>? ParseStrict(byte[] data)
    {
        var list = new List<PbField>();
        int i = 0;
        while (i < data.Length)
        {
            ulong tag = ReadVarintSafe(data, ref i, out bool ok);
            if (!ok) return null;
            int no = (int)(tag >> 3), wire = (int)(tag & 7);
            if (no <= 0 || no > 2000) return null;
            switch (wire)
            {
                case 0:
                    ulong v = ReadVarintSafe(data, ref i, out ok); if (!ok) return null;
                    list.Add(new PbField(no, 0, v, null)); break;
                case 1: if (i + 8 > data.Length) return null; list.Add(new PbField(no, 1, BitConverter.ToUInt64(data, i), null)); i += 8; break;
                case 5: if (i + 4 > data.Length) return null; list.Add(new PbField(no, 5, BitConverter.ToUInt32(data, i), null)); i += 4; break;
                case 2:
                    ulong len = ReadVarintSafe(data, ref i, out ok);
                    if (!ok || len > (ulong)(data.Length - i)) return null;
                    list.Add(new PbField(no, 2, 0, data[i..(i + (int)len)])); i += (int)len; break;
                default: return null;
            }
        }
        return list;
    }

    private static ulong ReadVarintSafe(byte[] d, ref int i, out bool ok)
    {
        ulong r = 0; int shift = 0; ok = false;
        while (i < d.Length && shift < 64)
        {
            byte b = d[i++];
            r |= (ulong)(b & 0x7F) << shift;
            if ((b & 0x80) == 0) { ok = true; break; }
            shift += 7;
        }
        return r;
    }

    private static bool IsText(byte[] b)
    {
        if (b.Length == 0) return false;
        string s;
        try { s = new UTF8Encoding(false, true).GetString(b); } catch { return false; }
        foreach (char c in s) if (c < 32 && c != '\n' && c != '\t') return false;
        return true;
    }

    public static string Hex(byte[] b, int max)
        => Convert.ToHexString(b, 0, Math.Min(b.Length, max)) + (b.Length > max ? "…" : "");
}
