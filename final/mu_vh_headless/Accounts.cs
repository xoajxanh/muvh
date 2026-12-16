// =========================================================================
// [MOD FEATURE]: MU BOT - DANH SACH TAI KHOAN (luu accounts.json canh file chay)
// =========================================================================
using System.ComponentModel;
using System.IO;
using System.Runtime.CompilerServices;
using System.Text.Json;

namespace MuBot;

public sealed class AccountProfile
{
    public string Email { get; set; } = "";
    public string Password { get; set; } = "";
    public int ServerId { get; set; }
    /// <summary>Tên nhân vật đã vào game gần nhất của bộ email-server này (để hiện và lọc).</summary>
    public string CharName { get; set; } = "";
}

/// <summary>Bộ đệm nhật ký: chỉ giữ 2000 dòng mới nhất.</summary>
public sealed class LogBuf
{
    public const int MaxLines = 2000;
    private readonly Queue<string> _lines = new();
    public void Append(string s)
    {
        _lines.Enqueue(s);
        while (_lines.Count > MaxLines) _lines.Dequeue();
    }
    public void Clear() => _lines.Clear();
    public override string ToString() => string.Concat(_lines);
}

public sealed class AccountVm : INotifyPropertyChanged
{
    public AccountProfile Profile { get; }
    public AccountVm(AccountProfile p) { Profile = p; Farm = FarmStore.Load(p.Email); _charName = p.CharName ?? ""; }

    /// <summary>Cài đặt FARM VÀNG riêng của tài khoản này.</summary>
    public FarmSettings Farm { get; set; }
    public EngineBase? Engine { get; set; }
    public BossDataService? BossSvc { get; set; }

    /// <summary>Nhật ký bot + gói tin game RIÊNG của tài khoản (hiện ở body khi chọn acc).</summary>
    public LogBuf Log { get; } = new();
    public LogBuf Pkt { get; } = new();

    private string _atkSpeedText = "";
    public string AtkSpeedText { get => _atkSpeedText; set => Set(ref _atkSpeedText, value); }
    private bool _farmGold;
    /// <summary>Đang bật FARM VÀNG cho tài khoản này.</summary>
    public bool FarmGold { get => _farmGold; set => Set(ref _farmGold, value); }
    private bool _checked;
    /// <summary>Đánh dấu chọn trong danh sách (cho "Vào game đã chọn" / "Ngắt kết nối đã chọn").</summary>
    public bool Checked { get => _checked; set => Set(ref _checked, value); }
    private bool _bossOn;
    /// <summary>Đang bật AUTO BOSS cho tài khoản này.</summary>
    public bool BossOn { get => _bossOn; set => Set(ref _bossOn, value); }
    private bool _training;
    /// <summary>Đang train tại Điểm Train Gốc (tự bật khi farm vàng bị tắt vào giờ game reset).</summary>
    public bool Training { get => _training; set => Set(ref _training, value); }
    public string FarmText => BossOn ? "BOSS" : FarmGold ? "FARM" : Training ? "TRAIN" : "";

    /// <summary>Dòng tóm tắt dưới email trong danh sách: server · nhân vật · cấp.</summary>
    public string Summary => string.Join(" · ", new[] { ServerText, CharName, Level.Length > 0 ? "Lv " + Level : "" }.Where(x => x.Length > 0));

    private string _status = "Chưa đăng nhập";
    private string _uid = "";
    private string _loginName = "";
    private string _serverText = "Chưa chọn server";
    private string _charName = "";
    private string _level = "";
    private string _mapText = "";
    private string _posText = "";

    public string Email => Profile.Email;
    public string Status { get => _status; set => Set(ref _status, value); }
    public string Uid { get => _uid; set => Set(ref _uid, value); }
    public string LoginName { get => _loginName; set => Set(ref _loginName, value); }
    public int ServerId => Profile.ServerId;
    public string ServerText { get => _serverText; set => Set(ref _serverText, value); }
    public string CharName { get => _charName; set => Set(ref _charName, value); }
    public string Level { get => _level; set => Set(ref _level, value); }
    public string MapText { get => _mapText; set => Set(ref _mapText, value); }
    public string PosText { get => _posText; set => Set(ref _posText, value); }
    public GameSession? Session { get; set; }

    private string _gold = "", _boundGold = "", _gem = "", _boundGem = "", _farmStats = "";
    public string Gold { get => _gold; set => Set(ref _gold, value); }
    public string BoundGold { get => _boundGold; set => Set(ref _boundGold, value); }
    public string Gem { get => _gem; set => Set(ref _gem, value); }
    public string BoundGem { get => _boundGem; set => Set(ref _boundGem, value); }
    /// <summary>Thống kê FARM VÀNG của phiên hiện tại (hiện ở tab Farm vàng).</summary>
    public string FarmStats { get => _farmStats; set => Set(ref _farmStats, value); }
    private string _farmNow = "";
    /// <summary>Mục tiêu farm hiện tại: "pha|HV13|K1|Tên boss".</summary>
    public string FarmNow { get => _farmNow; set => Set(ref _farmNow, value); }

    public void RefreshServerText(IEnumerable<ServerEntry> servers)
    {
        if (Profile.ServerId <= 0) { ServerText = "Chưa chọn server"; return; }
        var sv = servers.FirstOrDefault(x => x.Id == Profile.ServerId);
        ServerText = sv != null ? sv.ToString() : $"[{Profile.ServerId}] (không có trong danh sách)";
    }

    public void NotifyEmail() => PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(nameof(Email)));

    /// <summary>Kết quả game check login gần nhất (dùng cho ReqLogin ở bước sau).</summary>
    public GameAuth? Auth { get; set; }
    public bool Busy { get; set; }

    public event PropertyChangedEventHandler? PropertyChanged;
    private void Set<T>(ref T field, T value, [CallerMemberName] string? name = null)
    {
        if (EqualityComparer<T>.Default.Equals(field, value)) return;
        field = value;
        PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(name));
        if (name is nameof(ServerText) or nameof(CharName) or nameof(Level))
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(nameof(Summary)));
        if (name is nameof(FarmGold) or nameof(Training) or nameof(BossOn))
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(nameof(FarmText)));
    }
}

public static class AccountStore
{
    /// <summary>Dữ liệu người dùng (tài khoản, server cuối, cài đặt farm theo acc, log gói tin) nằm CẠNH file chạy: &lt;thư mục chứa MuBot_Vut.exe&gt;\userdata.
    /// Copy nguyên thư mục chạy sang máy khác là mang theo đủ dữ liệu.</summary>
    public static readonly string DataDir = Path.Combine(AppContext.BaseDirectory, "userdata");

    private static readonly string FilePath = Path.Combine(DataDir, "accounts.json");

    static AccountStore()
    {
        try { Directory.CreateDirectory(DataDir); } catch { }
        MigrateOld();
    }

    // Lần đầu chạy ở thư mục này (chưa có accounts.json): chép (không xóa nguồn) dữ liệu cũ từ userdata trong thư mục dự án
    // (accounts.json, last_server.txt, farm\*.json - không chép log), nếu không có thì từ accounts.json cũ cạnh file chạy / %AppData%\MuVhHeadless.
    private static void MigrateOld()
    {
        try
        {
            if (File.Exists(FilePath)) return;
            string? projectUserdata = null;
            for (var d = new DirectoryInfo(AppContext.BaseDirectory); d != null; d = d.Parent)
                if (File.Exists(Path.Combine(d.FullName, "mu_vh_headless.csproj"))) { projectUserdata = Path.Combine(d.FullName, "userdata"); break; }

            if (projectUserdata != null && File.Exists(Path.Combine(projectUserdata, "accounts.json")))
            {
                File.Copy(Path.Combine(projectUserdata, "accounts.json"), FilePath);
                string ls = Path.Combine(projectUserdata, "last_server.txt");
                if (File.Exists(ls)) File.Copy(ls, Path.Combine(DataDir, "last_server.txt"), true);
                string farmSrc = Path.Combine(projectUserdata, "farm");
                if (Directory.Exists(farmSrc))
                {
                    string farmDst = Path.Combine(DataDir, "farm");
                    Directory.CreateDirectory(farmDst);
                    foreach (var f in Directory.GetFiles(farmSrc, "*.json")) File.Copy(f, Path.Combine(farmDst, Path.GetFileName(f)), true);
                }
                return;
            }
            var cands = new List<string> { Path.Combine(AppContext.BaseDirectory, "accounts.json"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "MuVhHeadless", "accounts.json") };
            var best = cands.Where(File.Exists).OrderByDescending(File.GetLastWriteTimeUtc).FirstOrDefault();
            if (best != null)
            {
                File.Copy(best, FilePath);
                string ls = Path.Combine(Path.GetDirectoryName(best)!, "last_server.txt");
                if (File.Exists(ls)) File.Copy(ls, Path.Combine(DataDir, "last_server.txt"), true);
            }
        }
        catch { }
    }

    private static readonly JsonSerializerOptions Opts = new() { WriteIndented = true };

    public static List<AccountProfile> Load()
    {
        try
        {
            if (!File.Exists(FilePath)) return [];
            return JsonSerializer.Deserialize<List<AccountProfile>>(File.ReadAllText(FilePath), Opts) ?? [];
        }
        catch { return []; }
    }

    private static readonly string ServerFile = Path.Combine(DataDir, "last_server.txt");
    public static int LoadLastServer()
    {
        try { return int.TryParse(File.ReadAllText(ServerFile).Trim(), out var v) ? v : 0; } catch { return 0; }
    }
    public static void SaveLastServer(int id) { try { File.WriteAllText(ServerFile, id.ToString()); } catch { } }

    public static void Save(IEnumerable<AccountProfile> list)
    {
        try { File.WriteAllText(FilePath, JsonSerializer.Serialize(list.ToList(), Opts)); }
        catch { }
    }
}
