// =========================================================================
// [MOD FEATURE]: MU BOT - DANG NHAP SDK + GAME CHECK LOGIN (khop Main.lua StartFullLoginProcess ban Farm)
// Buoc 1: POST https://user.muvh.vn/vie/user_login (phong bi XXTEA) -> user_id, access_token, server_ts, login_verify_sign
// Buoc 2: POST https://login-qj2yn.muvh.vn/<opName>/login (form thuong) -> loginName, sign, time, token (dung cho ReqLogin TCP)
// =========================================================================
using System.Net.Http;
using System.Text;
using System.Text.Json;
using MuBot.Crypto;

namespace MuBot;

public sealed record GameAuth(string LoginName, string Sign, string Time, string Token, string UserId);

public sealed class SdkClient : IDisposable
{
    private const string SdkSalt = "oxKddFw0opc2ayAqm-WJCfzwdukeFwMFxPy6ClJWe_s";
    private const string SdkSignature = "YhAY9FjSeo2WC7oeyhhoGZupa8g";
    private const string LoginUrl = "https://user.muvh.vn/vie/user_login";
    private const string CheckLoginUrlFormat = "https://login-qj2yn.muvh.vn/{0}/login";
    private const string OpName = "ad_ky_vietnam";
    private const string Gid = "1320";
    private const string AppId = "300270";

    private readonly HttpClient _http = new() { Timeout = TimeSpan.FromSeconds(20) };

    /// <summary>Mã thiết bị giả cố định theo từng tài khoản (một tài khoản luôn dùng cùng một thiết bị).</summary>
    public static string DeviceFor(string email) => SdkEnvelope.Md5Hex("mubot_device_" + email.Trim().ToLowerInvariant());

    public async Task<GameAuth> LoginAsync(string email, string password, CancellationToken ct = default)
    {
        string equip = DeviceFor(email);
        var p = new Dictionary<string, string>(StringComparer.Ordinal)
        {
            ["username"] = email,
            ["pass"] = SdkEnvelope.Md5Hex(password),
            ["appid"] = AppId,
            ["equip"] = equip,
            ["device_id"] = equip,
            ["device_name"] = "SM-G975F",
            ["reg_from"] = "1",
            ["reg_type"] = "0",
            ["ad_id"] = "0",
            ["app_version"] = "1.0.0",
            ["sdk_version"] = "1.0.7",
            ["token"] = "",
            ["package_name"] = "com.vnyh.gp",
            ["_af"] = SdkEnvelope.UrlEncode("appid=300270&gps_adid=&appsflyer_id="),
            ["_dana_v2"] = SdkEnvelope.UrlEncode("terminal=android&bundle_name=MU Vĩnh Hằng&bundle_id=com.vnyh.gp&appid=300270&did=" + equip),
            ["__hw"] = SdkEnvelope.UrlEncode("_res=1920*1080&bundle_name=MU Vĩnh Hằng&did=" + equip),
        };

        string t = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
        var (tt, o) = SdkEnvelope.Seal(p, SdkSalt, SdkSignature, t);

        using var req = new HttpRequestMessage(HttpMethod.Post, LoginUrl)
        {
            Content = new FormUrlEncodedContent(new Dictionary<string, string> { ["t"] = tt, ["o"] = o })
        };
        req.Headers.TryAddWithoutValidation("encrypt-type", "xxtea");
        req.Headers.TryAddWithoutValidation("Accept", "application/json");

        string text = await SendAsync(req, ct);
        using var doc = ParseJson(text, "SDK");
        var root = doc.RootElement;
        if (!IsRetZero(root) || !root.TryGetProperty("data", out var data) || data.ValueKind != JsonValueKind.Object)
            throw new Exception("SDK từ chối: " + (Str(root, "msg") ?? Str(root, "message") ?? ("ret=" + Str(root, "ret"))));

        string userId = Str(data, "user_id") ?? "";
        string username = Str(data, "username") ?? email;
        string token = Str(data, "access_token") ?? "";
        string serverTs = Str(data, "server_ts") ?? "";
        string verify = Str(data, "login_verify_sign") ?? "";

        var form = new Dictionary<string, string>
        {
            ["gid"] = Gid,
            ["time"] = serverTs,
            ["token"] = token,
            ["uid"] = userId,
            ["pid"] = Gid,
            ["login_token"] = token,
            ["game_account_no"] = userId,
            ["username"] = username,
            ["login_verify_sign"] = verify,
        };
        using var ckReq = new HttpRequestMessage(HttpMethod.Post, string.Format(CheckLoginUrlFormat, OpName))
        {
            Content = new FormUrlEncodedContent(form)
        };
        string ckText = await SendAsync(ckReq, ct);
        using var ckDoc = ParseJson(ckText, "check login");
        var ck = ckDoc.RootElement;
        if (ck.TryGetProperty("errno", out _))
            throw new Exception($"Check login lỗi {Str(ck, "errno")}: {Str(ck, "msg")}");

        string loginName = Str(ck, "loginName") ?? "";
        if (loginName.Length == 0)
            throw new Exception("Check login không trả loginName: " + ckText);
        return new GameAuth(loginName, Str(ck, "sign") ?? "", Str(ck, "time") ?? "", Str(ck, "token") ?? "", userId);
    }

    private async Task<string> SendAsync(HttpRequestMessage req, CancellationToken ct)
    {
        using var resp = await _http.SendAsync(req, ct);
        string body = await resp.Content.ReadAsStringAsync(ct);
        if (string.IsNullOrWhiteSpace(body))
            throw new Exception($"Máy chủ không phản hồi (HTTP {(int)resp.StatusCode})");
        return body;
    }

    private static JsonDocument ParseJson(string text, string what)
    {
        try { return JsonDocument.Parse(text); }
        catch (JsonException) { throw new Exception($"Phản hồi {what} không phải JSON: " + (text.Length > 200 ? text[..200] : text)); }
    }

    private static bool IsRetZero(JsonElement e)
        => e.TryGetProperty("ret", out var r) && (r.ValueKind == JsonValueKind.Number ? r.GetInt32() == 0 : r.GetString() == "0");

    private static string? Str(JsonElement e, string name)
    {
        if (e.ValueKind != JsonValueKind.Object || !e.TryGetProperty(name, out var v)) return null;
        return v.ValueKind switch
        {
            JsonValueKind.String => v.GetString(),
            JsonValueKind.Number => v.GetRawText(),
            JsonValueKind.True => "true",
            JsonValueKind.False => "false",
            _ => null
        };
    }

    public void Dispose() => _http.Dispose();
}
