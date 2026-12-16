// =========================================================================
// [MOD FEATURE]: VUT SERVER - PHONG BI SDK (form t + o, XXTEA, sign MD5)
// Mo ta: Khop voi ham gui dang ky / dang nhap trong ban Farm (Main.lua StartFullLoginProcess,
//        reg-accounts.txt). Client: params -> sign -> chuoi "k=v&..." -> XXTEA(key = md5(Signature + t)) -> base64 -> form {t, o}.
// =========================================================================
using System.Security.Cryptography;
using System.Text;

namespace MuBot.Crypto;

public static class SdkEnvelope
{
    public static string Md5Hex(string s)
        => Convert.ToHexString(MD5.HashData(Encoding.UTF8.GetBytes(s))).ToLowerInvariant();

    /// <summary>Khop UrlEncode trong Lua: giu A-Z a-z 0-9 - _ . ~, dau cach -> +, con lai %XX (HOA) theo byte UTF-8.</summary>
    public static string UrlEncode(string s)
    {
        s = s.Replace("\n", "\r\n");
        var sb = new StringBuilder();
        foreach (byte b in Encoding.UTF8.GetBytes(s))
        {
            char c = (char)b;
            if ((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-' || c == '_' || c == '.' || c == '~')
                sb.Append(c);
            else if (c == ' ')
                sb.Append('+');
            else
                sb.Append('%').Append(b.ToString("X2"));
        }
        return sb.ToString();
    }

    public static string UrlDecode(string s) => Uri.UnescapeDataString(s.Replace('+', ' '));

    /// <summary>Khop FixKey trong Lua: lay 16 ky tu dau (ASCII), thieu thi chen byte 0.</summary>
    public static byte[] FixKey(string key)
    {
        var bytes = new byte[16];
        for (int i = 0; i < 16 && i < key.Length; i++) bytes[i] = (byte)key[i];
        return bytes;
    }

    public static byte[] KeyFor(string signature, string t) => FixKey(Md5Hex(signature + t));

    /// <summary>Giai ma truong "o". Tra ve null neu t/o sai dinh dang hoac giai ma that bai.</summary>
    public static Dictionary<string, string>? Open(string? t, string? o, string signature)
    {
        if (string.IsNullOrEmpty(t) || string.IsNullOrEmpty(o)) return null;
        byte[] cipher;
        try { cipher = Convert.FromBase64String(o); } catch (FormatException) { return null; }
        var plain = XxTea.Decrypt(cipher, KeyFor(signature, t));
        if (plain == null) return null;
        string text;
        try { text = new UTF8Encoding(false, true).GetString(plain); } catch (ArgumentException) { return null; }
        var dict = new Dictionary<string, string>(StringComparer.Ordinal);
        foreach (var pair in text.Split('&', StringSplitOptions.RemoveEmptyEntries))
        {
            int eq = pair.IndexOf('=');
            if (eq <= 0) return null;
            dict[UrlDecode(pair[..eq])] = UrlDecode(pair[(eq + 1)..]);
        }
        return dict;
    }

    /// <summary>Tinh chu ky: bo key "sign" va moi key chua "__"; sap xep theo byte; "k=UrlEncode(v)" noi bang &; MD5(salt + chuoi).</summary>
    public static string ComputeSign(IReadOnlyDictionary<string, string> p, string salt)
    {
        var keys = p.Keys.Where(k => k != "sign" && !k.Contains("__", StringComparison.Ordinal)).ToList();
        keys.Sort(StringComparer.Ordinal);
        var items = keys.Select(k => k + "=" + UrlEncode(p[k]));
        return Md5Hex(salt + string.Join("&", items));
    }

    public static bool SignOk(IReadOnlyDictionary<string, string> p, string salt)
        => p.TryGetValue("sign", out var sign)
           && string.Equals(sign, ComputeSign(p, salt), StringComparison.OrdinalIgnoreCase);

    /// <summary>Dung phong bi nhu client (dung cho test): tinh sign, XXTEA, base64.</summary>
    public static (string t, string o) Seal(Dictionary<string, string> p, string salt, string signature, string t)
    {
        var all = new Dictionary<string, string>(p, StringComparer.Ordinal);
        all["sign"] = ComputeSign(all, salt);
        var keys = all.Keys.ToList();
        keys.Sort(StringComparer.Ordinal);
        string plain = string.Join("&", keys.Select(k => UrlEncode(k) + "=" + UrlEncode(all[k])));
        var enc = XxTea.Encrypt(Encoding.UTF8.GetBytes(plain), KeyFor(signature, t));
        return (t, Convert.ToBase64String(enc));
    }
}
