// =========================================================================
// [MOD FEATURE]: VUT SERVER - XXTEA (khop 100% voi XXTEA_Encrypt trong EmmyluaDebug.lua cua ban Farm)
// Mo ta: Du lieu duoc dong goi thanh mang uint32 little-endian, them 1 phan tu cuoi = do dai byte goc.
//        Khoa 16 byte (4 uint32 little-endian). Dung voi du lieu rong: tra ve nguyen mang rong.
// =========================================================================
namespace MuBot.Crypto;

public static class XxTea
{
    private const uint Delta = 0x9E3779B9;

    private static uint[] ToUInts(byte[] bytes, bool includeLength)
    {
        int n = (bytes.Length & 3) == 0 ? bytes.Length >> 2 : (bytes.Length >> 2) + 1;
        var result = new uint[includeLength ? n + 1 : n];
        if (includeLength) result[n] = (uint)bytes.Length;
        for (int i = 0; i < bytes.Length; i++)
            result[i >> 2] |= (uint)bytes[i] << ((i & 3) << 3);
        return result;
    }

    private static uint Mx(uint sum, uint y, uint z, int p, uint e, uint[] k)
        => (((z >> 5) ^ (y << 2)) + ((y >> 3) ^ (z << 4))) ^ ((sum ^ y) + (k[(p & 3) ^ (int)e] ^ z));

    public static byte[] Encrypt(byte[] data, byte[] key16)
    {
        if (data.Length == 0) return data;
        var v = ToUInts(data, true);
        var k = ToUInts(key16, false);
        int n = v.Length - 1;
        uint z = v[n], y, sum = 0;
        int rounds = 6 + 52 / v.Length;
        while (rounds-- > 0)
        {
            sum += Delta;
            uint e = (sum >> 2) & 3;
            int p;
            for (p = 0; p < n; p++)
            {
                y = v[p + 1];
                z = v[p] += Mx(sum, y, z, p, e, k);
            }
            y = v[0];
            z = v[n] += Mx(sum, y, z, p, e, k);
        }
        var outBytes = new byte[v.Length * 4];
        for (int i = 0; i < outBytes.Length; i++)
            outBytes[i] = (byte)(v[i >> 2] >> ((i & 3) << 3));
        return outBytes;
    }

    /// <summary>Tra ve null neu du lieu hong (khong boi cua 4, qua ngan, do dai sai).</summary>
    public static byte[]? Decrypt(byte[] data, byte[] key16)
    {
        if (data.Length < 8 || (data.Length & 3) != 0) return null;
        var v = ToUInts(data, false);
        var k = ToUInts(key16, false);
        int n = v.Length - 1;
        uint y = v[0], z, sum;
        int rounds = 6 + 52 / v.Length;
        sum = unchecked((uint)rounds * Delta);
        while (rounds-- > 0)
        {
            uint e = (sum >> 2) & 3;
            int p;
            for (p = n; p > 0; p--)
            {
                z = v[p - 1];
                y = v[p] -= Mx(sum, y, z, p, e, k);
            }
            z = v[n];
            y = v[0] -= Mx(sum, y, z, p, e, k);
            sum -= Delta;
        }
        uint len = v[n];
        if (len > (uint)(n << 2) || len < (uint)((n - 1) << 2)) return null;
        var outBytes = new byte[len];
        for (int i = 0; i < outBytes.Length; i++)
            outBytes[i] = (byte)(v[i >> 2] >> ((i & 3) << 3));
        return outBytes;
    }
}
