// =========================================================================
// [MOD FEATURE]: MU BOT - MAN HINH CHINH (them tai khoan, login SDK + game check login)
// =========================================================================
using System.Windows.Controls;
using System.Collections.ObjectModel;
using System.Windows;

namespace MuBot;

public partial class MainWindow : Window
{
    private readonly ObservableCollection<AccountVm> _rows = new();
    private readonly SdkClient _sdk = new();
    private List<ServerEntry> _servers = [];

    public MainWindow()
    {
        InitializeComponent();
        Title += $" v{GetType().Assembly.GetName().Version?.ToString(3)}";
        foreach (var p in AccountStore.Load())
            _rows.Add(new AccountVm(p));
        foreach (var r in _rows) r.PropertyChanged += RowChecked;
        _rows.CollectionChanged += (_, e) =>
        {
            if (e.NewItems != null) foreach (AccountVm r in e.NewItems) r.PropertyChanged += RowChecked;
            if (e.OldItems != null) foreach (AccountVm r in e.OldItems) r.PropertyChanged -= RowChecked;
            RebuildFilterServers(); UpdateSelectAllUi();
        };
        LstAccounts.ItemsSource = _rows;
        _view = System.Windows.Data.CollectionViewSource.GetDefaultView(_rows);
        RebuildFilterServers();
        UpdateSelectAllUi();
        Closed += (_, _) =>
        {
            foreach (var r in _rows) r.Session?.Dispose();
            _sdk.Dispose();
        };
        Farm.CopyRequested += (src, all) => CopyFarmConfig(src, all, "AUTO VÀNG", t => t.Farm.CopyFrom(src.Farm));
        Boss.CopyRequested += (src, all) => CopyFarmConfig(src, all, "AUTO BOSS", t => t.Farm.AutoBoss.CopyFrom(src.Farm.AutoBoss));
        Boss.ToggleRequested += vm =>
        {
            if (vm.BossOn)
            {
                vm.Engine?.Stop(); vm.Engine = null; vm.BossOn = false;
                vm.Status = vm.Session != null ? "Đang trong game" : vm.Status;
                Log(vm, "AUTO BOSS: TẮT");
                return;
            }
            if (vm.FarmGold || vm.Training) { Log(vm, "Đang chạy AUTO VÀNG, tắt trước rồi mới bật AUTO BOSS."); return; }
            if (vm.Session == null) { Log(vm, "Chưa vào game, không bật AUTO BOSS được."); return; }
            vm.Engine?.Stop();
            vm.Engine = new BossEngine(vm.Session, vm.Farm.AutoBoss, msg => Log(vm, msg), st => Dispatcher.BeginInvoke(() => vm.Status = st), st => Dispatcher.BeginInvoke(() => vm.FarmNow = st));
            vm.BossOn = true;
            vm.Engine.Start();
            Log(vm, "AUTO BOSS: BẬT");
        };
        Farm.ToggleRequested += vm =>
        {
            if (vm.Training)
            {
                vm.Engine?.Stop(); vm.Engine = null; vm.Training = false;
                vm.Status = vm.Session != null ? "Đang trong game" : vm.Status;
                return;
            }
            if (vm.BossOn) { Log(vm, "Đang chạy AUTO BOSS, tắt trước rồi mới bật AUTO VÀNG."); return; }
            bool on = !vm.FarmGold;
            if (on && InResetWindow(DateTime.Now) && HasTrainSpot(vm)) { Log(vm, "Đang trong giờ game reset (7:50–8:05): không bật FARM VÀNG được, đợi sau 8:05."); return; }
            if (on && vm.Session == null) { Log(vm, "Chưa vào game, không bật FARM VÀNG được."); return; }
            vm.FarmGold = on;
            if (on)
            {
                vm.Engine?.Stop();
                vm.Engine = new FarmEngine(vm.Session!, vm.Farm, msg => Log(vm, msg), st => Dispatcher.BeginInvoke(() => vm.Status = st), st => Dispatcher.BeginInvoke(() => vm.FarmStats = st), st => Dispatcher.BeginInvoke(() => vm.FarmNow = st));
                vm.Engine.Start();
            }
            else
            {
                vm.Engine?.Stop(); vm.Engine = null;
                vm.Status = vm.Session != null ? "Đang trong game" : vm.Status;
            }
            Log(vm, $"FARM VÀNG: {(on ? "BẬT" : "TẮT")}");
        };
        // 8h game reset: 7:50–8:05 acc có Điểm Train Gốc thì tắt farm vàng, chuyển sang train (và không cho bật lại trong khung)
        var resetTimer = new System.Windows.Threading.DispatcherTimer { Interval = TimeSpan.FromSeconds(5) };
        resetTimer.Tick += (_, _) =>
        {
            if (!InResetWindow(DateTime.Now)) return;
            foreach (var r in _rows.Where(r => r.FarmGold && HasTrainSpot(r)).ToList()) // chưa bật/chưa nhập điểm train: vẫn farm vàng bình thường
            {
                r.Engine?.Stop(); r.Engine = null; r.FarmGold = false;
                r.Status = r.Session != null ? "Đang trong game" : r.Status;
                Log(r, "FARM VÀNG: TẮT (giờ game reset 7:50–8:05, bật lại sau 8:05)");
                if (r.Session != null)
                {
                    var vm = r;
                    vm.Engine = new FarmEngine(vm.Session!, vm.Farm, msg => Log(vm, msg), st => Dispatcher.BeginInvoke(() => vm.Status = st), st => Dispatcher.BeginInvoke(() => vm.FarmStats = st), st => Dispatcher.BeginInvoke(() => vm.FarmNow = st)) { TrainOnly = true };
                    vm.Training = true;
                    vm.Engine.Start();
                }
            }
        };
        resetTimer.Start();
        LstAccounts.SelectedIndex = _rows.Count > 0 ? 0 : -1;
        Log($"Đã nạp {_rows.Count} tài khoản. Dữ liệu lưu ở {AccountStore.DataDir}");
        Loaded += async (_, _) => await LoadServersAsync();
    }

    private static bool HasTrainSpot(AccountVm vm) => vm.Farm.TrainOn && FarmData.ParseSpots(vm.Farm.TrainCoord).Count > 0;

    /// <summary>Khung giờ game reset 8h: 7:50 đến 8:05 (giờ máy).</summary>
    private static bool InResetWindow(DateTime t) { var m = t.Hour * 60 + t.Minute; return m >= 7 * 60 + 50 && m < 8 * 60 + 5; }

    private const int MaxLogLines = LogBuf.MaxLines;
    private AccountVm? _cur;
    private readonly LogBuf _globalLog = new();

    private static void AppendTo(System.Windows.Controls.TextBox box, string text, int maxLines)
    {
        // Chỉ tự cuộn xuống cuối khi đang xem ở cuối: đang kéo lên đọc thì giữ nguyên vị trí
        bool atBottom = box.ExtentHeight <= 0 || box.VerticalOffset + box.ViewportHeight >= box.ExtentHeight - 6;
        box.AppendText(text);
        if (box.LineCount > maxLines)
        {
            int cut = box.GetCharacterIndexFromLineIndex(maxLines / 4);
            if (cut > 0) { box.Select(0, cut); box.SelectedText = ""; box.CaretIndex = box.Text.Length; }
        }
        if (atBottom) box.ScrollToEnd();
    }

    /// <summary>Nhật ký CHUNG (không thuộc acc nào): hiện ở thanh dưới, và ở tab Nhật ký khi chưa chọn acc.</summary>
    private void Log(string msg)
    {
        if (!Dispatcher.CheckAccess()) { Dispatcher.BeginInvoke(() => Log(msg)); return; }
        string line = $"[{DateTime.Now:HH:mm:ss}] {msg}\n";
        _globalLog.Append(line);
        TxtStatusBar.Text = msg;
        if (_cur == null) AppendTo(TxtLog, line, MaxLogLines);
    }

    /// <summary>Nhật ký của MỘT acc: lưu vào bộ đệm của acc, chỉ hiện nếu acc đó đang được chọn.</summary>
    private void Log(AccountVm row, string msg)
    {
        if (!Dispatcher.CheckAccess()) { Dispatcher.BeginInvoke(() => Log(row, msg)); return; }
        string line = $"[{DateTime.Now:HH:mm:ss}] {msg}\n";
        row.Log.Append(line);
        if (row == _cur) AppendTo(TxtLog, line, MaxLogLines);
    }

    private void BossRefresh_LostFocus(object sender, RoutedEventArgs e)
    {
        if (_cur == null) return;
        _cur.Farm.BossRefreshSec = int.TryParse(TxtBossRefresh.Text.Trim(), out int n) && n >= 1 ? Math.Min(n, 600) : 5;
        TxtBossRefresh.Text = _cur.Farm.BossRefreshSec.ToString();
        _cur.Farm.Save();
    }


    // Chọn acc khác: body (header, cài đặt farm, nhật ký, gói tin) chuyển sang acc đó
    private void LstAccounts_SelectionChanged(object sender, System.Windows.Controls.SelectionChangedEventArgs e)
    {
        _cur = LstAccounts.SelectedItem as AccountVm;
        PnlHeader.DataContext = _cur;
        PnlHeader.Visibility = _cur == null ? Visibility.Collapsed : Visibility.Visible;
        Farm.Bind(_cur);
        Boss.Bind(_cur);
        TxtBossRefresh.Text = _cur == null ? "" : Math.Max(1, _cur.Farm.BossRefreshSec).ToString();
        TxtLog.Text = (_cur?.Log ?? _globalLog).ToString();
        TxtLog.ScrollToEnd();
    }

    /// <summary>Acc để Vào game / Ngắt kết nối: các acc đã tích; chưa tích acc nào thì lấy acc đang chọn.</summary>
    private List<AccountVm> Targets()
    {
        var picked = _rows.Where(r => r.Checked).ToList();
        return picked.Count > 0 ? picked : Selected();
    }

    private List<AccountVm> Selected() => _cur == null ? new() : new() { _cur };

    private void Save() => AccountStore.Save(_rows.Select(r => r.Profile));

    private bool AddAccount(string email, string pass, int serverId)
    {
        email = email.Trim();
        if (email.Length == 0 || pass.Length == 0 || serverId <= 0) return false;
        if (_rows.Any(r => string.Equals(r.Email, email, StringComparison.OrdinalIgnoreCase))) return false;
        var vm = new AccountVm(new AccountProfile { Email = email, Password = pass, ServerId = serverId });
        vm.RefreshServerText(_servers);
        _rows.Add(vm);
        LstAccounts.SelectedItem = vm;
        return true;
    }

    private void BtnAdd_Click(object sender, RoutedEventArgs e)
    {
        // Một tài khoản gồm cả server: bắt buộc chọn server trước khi thêm
        if (CmbServer.SelectedItem is not ServerEntry server)
        {
            Log("Chưa chọn server: hãy chọn server (hoặc bấm Tải danh sách server) rồi mới thêm tài khoản.");
            return;
        }
        if (AddAccount(TxtEmail.Text, TxtPass.Text.Trim(), server.Id))
        {
            Save();
            Log($"Đã thêm {TxtEmail.Text.Trim()} → server {server}");
            TxtEmail.Clear();
            TxtPass.Clear();
            TxtEmail.Focus();
        }
        else
        {
            Log("Không thêm được: thiếu email/mật khẩu hoặc tài khoản đã có.");
        }
    }

    private void BtnBulk_Click(object sender, RoutedEventArgs e)
    {
        if (CmbServer.SelectedItem is not ServerEntry defServer)
        {
            Log("Chưa chọn server: hãy chọn server mặc định rồi mới thêm hàng loạt.");
            return;
        }
        var dlg = new BulkAddWindow { Owner = this, DefaultServerText = defServer.ToString() };
        if (dlg.ShowDialog() != true) return;
        int added = 0, skipped = 0;
        foreach (var raw in dlg.Lines)
        {
            string line = raw.Trim();
            if (line.Length == 0) continue;
            // Định dạng: email|mật khẩu|idServer  (idServer bỏ trống = server đang chọn ở trên)
            string[] parts = line.Contains('|')
                ? line.Split('|', 3, StringSplitOptions.TrimEntries)
                : line.Split([':', ' ', '\t'], 2, StringSplitOptions.RemoveEmptyEntries);
            int sid = defServer.Id;
            if (parts.Length == 3 && parts[2].Length > 0 && !int.TryParse(parts[2], out sid)) { skipped++; continue; }
            if (parts.Length >= 2 && AddAccount(parts[0], parts[1].Trim(), sid)) added++; else skipped++;
        }
        Save();
        Log($"Thêm hàng loạt: +{added} tài khoản, bỏ qua {skipped} dòng (sai định dạng, trùng hoặc server không hợp lệ).");
    }

    private void BtnEdit_Click(object sender, RoutedEventArgs e)
    {
        if (_cur is not AccountVm row) { Log("Chưa chọn tài khoản để sửa."); return; }
        if (_servers.Count == 0) { Log("Chưa tải danh sách server: bấm Tải danh sách server trước khi sửa."); return; }
        if (row.Session != null || row.Busy) { Log("Tài khoản đang đăng nhập/trong game: hãy Thoát game trước khi sửa."); return; }
        var dlg = new EditAccountWindow(_servers, row.Profile) { Owner = this };
        if (dlg.ShowDialog() != true) return;
        string newEmail = dlg.Email.Trim();
        if (!string.Equals(newEmail, row.Email, StringComparison.OrdinalIgnoreCase)
            && _rows.Any(r => string.Equals(r.Email, newEmail, StringComparison.OrdinalIgnoreCase)))
        {
            Log("Không sửa được: email mới đã có trong danh sách.");
            return;
        }
        FarmStore.Rename(row.Email, newEmail);
        row.Farm.FilePath = FarmStore.PathFor(newEmail);
        row.Profile.Email = newEmail;
        row.Profile.Password = dlg.Password;
        if (row.Profile.ServerId != dlg.ServerId) { row.Profile.CharName = ""; row.CharName = ""; row.Level = ""; } // nhân vật thuộc server cũ
        row.Profile.ServerId = dlg.ServerId;
        row.NotifyEmail();
        row.RefreshServerText(_servers);
        row.Auth = null; row.Uid = ""; row.LoginName = ""; row.Status = "Chưa đăng nhập";
        Save();
        Log($"Đã sửa tài khoản {newEmail} → server {row.ServerText}");
    }

    private void BtnRemove_Click(object sender, RoutedEventArgs e)
    {
        var sel = Selected();
        foreach (var r in sel) _rows.Remove(r);
        Save();
        Log($"Đã xóa {sel.Count} tài khoản.");
    }

    private async void BtnLoginSel_Click(object sender, RoutedEventArgs e)
    {
        var sel = Selected();
        if (sel.Count == 0) { Log("Chưa chọn tài khoản nào."); return; }
        await LoginManyAsync(sel);
    }

    private async void BtnLoginAll_Click(object sender, RoutedEventArgs e) => await LoginManyAsync(_rows.ToList());

    // Bấm đúp vào acc: vào thẳng game (EnterGameAsync tự đăng nhập SDK rồi vào server)
    private async void LstAccounts_DoubleClick(object sender, System.Windows.Input.MouseButtonEventArgs e)
    {
        if (e.OriginalSource is System.Windows.DependencyObject d && FindParent<System.Windows.Controls.CheckBox>(d) != null) return; // bấm đúp vào ô tích: bỏ qua
        if (_cur is not AccountVm row) return;
        if (row.Session != null) { Log(row, "Tài khoản đã trong game."); return; }
        if (_servers.Count == 0) { Log("Chưa tải danh sách server (bấm Tải danh sách server)."); return; }
        var server = _servers.FirstOrDefault(x => x.Id == row.Profile.ServerId);
        if (server == null) { row.Status = "Lỗi: chưa chọn server cho tài khoản"; Log(row, "Chưa có server hợp lệ: bấm Sửa tài khoản để chọn server."); return; }
        await EnterGameAsync(row, server);
    }

    private static T? FindParent<T>(System.Windows.DependencyObject d) where T : System.Windows.DependencyObject
    {
        while (d != null) { if (d is T t) return t; d = System.Windows.Media.VisualTreeHelper.GetParent(d); }
        return null;
    }

    // Đăng nhập lần lượt, nghỉ 1,5 giây giữa các tài khoản để không dồn dập lên máy chủ
    private async Task LoginManyAsync(List<AccountVm> list)
    {
        foreach (var row in list)
        {
            await LoginOneAsync(row);
            await Task.Delay(1500);
        }
    }

    private async Task LoginOneAsync(AccountVm row)
    {
        if (row.Busy) return;
        row.Busy = true;
        row.Status = "Đang đăng nhập…";
        Log(row, $"Đăng nhập SDK + check login…");
        try
        {
            var auth = await _sdk.LoginAsync(row.Email, row.Profile.Password);
            row.Auth = auth;
            row.Uid = auth.UserId;
            row.LoginName = auth.LoginName;
            row.Status = "Đã đăng nhập (có token)";
            Log(row, $"OK. loginName={auth.LoginName} sign={auth.Sign}");
        }
        catch (Exception ex)
        {
            row.Auth = null;
            row.Status = "Lỗi: " + ex.Message;
            Log(row, $"LỖI: {ex.Message}");
        }
        finally
        {
            row.Busy = false;
        }
    }

    // ---------------------------------------------------------------------
    // Danh sách server + vào game
    // ---------------------------------------------------------------------
    private async void BtnLoadServers_Click(object sender, RoutedEventArgs e) => await LoadServersAsync();

    private async Task LoadServersAsync()
    {
        try
        {
            _servers = await ServerList.FetchAsync();
            int keep = (CmbServer.SelectedItem as ServerEntry)?.Id ?? AccountStore.LoadLastServer();
            CmbServer.ItemsSource = _servers;
            CmbServer.SelectedItem = _servers.FirstOrDefault(s => s.Id == keep) ?? _servers.FirstOrDefault();
            foreach (var r in _rows) r.RefreshServerText(_servers);
            RebuildFilterServers();
            Log($"Đã tải {_servers.Count} server.");
        }
        catch (Exception ex)
        {
            Log("Không tải được danh sách server: " + ex.Message);
        }
    }

    private async void BtnEnter_Click(object sender, RoutedEventArgs e)
    {
        var sel = Targets();
        if (sel.Count == 0) { Log("Chưa chọn tài khoản nào."); return; }
        if (_servers.Count == 0) { Log("Chưa tải danh sách server (bấm Tải danh sách server)."); return; }
        foreach (var row in sel)
        {
            var server = _servers.FirstOrDefault(x => x.Id == row.Profile.ServerId);
            if (server == null)
            {
                row.Status = "Lỗi: chưa chọn server cho tài khoản";
                Log(row, $"Chưa có server hợp lệ: bấm Sửa tài khoản chọn để chọn server.");
                continue;
            }
            await EnterGameAsync(row, server);
            await Task.Delay(1500);
        }
    }

    private void RowChecked(object? s, System.ComponentModel.PropertyChangedEventArgs e)
    {
        if (e.PropertyName == nameof(AccountVm.Checked)) UpdateSelectAllUi();
    }

    /// <summary>Sao chép cấu hình farm của acc nguồn sang tất cả acc khác hoặc các acc được chọn trong hộp thoại.</summary>
    private void CopyFarmConfig(AccountVm src, bool all, string what, Action<AccountVm> copy)
    {
        var targets = _rows.Where(r => r != src).ToList();
        if (targets.Count == 0) { Log(src, "Không có acc nào khác để sao chép."); return; }
        if (!all)
        {
            var pick = PickAccounts(src, targets);
            if (pick == null || pick.Count == 0) return;
            targets = pick;
        }
        else if (MessageBox.Show(this, $"Ghi đè cấu hình {what} của {targets.Count} acc khác bằng cấu hình của {src.Email}?", "Sao chép cấu hình",
                     MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes) return;
        foreach (var t in targets) { copy(t); t.Farm.Save(); }
        Log(src, $"Đã sao chép cấu hình {what} sang {targets.Count} acc: {string.Join(", ", targets.Select(t => t.Email).Take(5))}{(targets.Count > 5 ? "…" : "")}");
        Log($"Đã sao chép cấu hình {what} của {src.Email} sang {targets.Count} acc.");
    }

    /// <summary>Hộp thoại chọn acc đích (tích chọn, có Chọn hết).</summary>
    private List<AccountVm>? PickAccounts(AccountVm src, List<AccountVm> list)
    {
        var win = new Window
        {
            Title = "Sao chép cấu hình farm tới…", Owner = this, Width = 440, Height = 480, WindowStartupLocation = WindowStartupLocation.CenterOwner,
            Background = new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(0x14, 0x14, 0x24)), ShowInTaskbar = false,
        };
        var fg = new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(0xe6, 0xe6, 0xf5));
        var checks = list.Select(a => new CheckBox
        {
            Content = $"{a.Email}  ·  {a.ServerText}{(a.CharName.Length > 0 ? "  ·  " + a.CharName : "")}", Foreground = fg, Margin = new Thickness(2, 3, 2, 3), Tag = a,
        }).ToList();
        var panel = new StackPanel();
        foreach (var c in checks) panel.Children.Add(c);
        var btnAll = new Button { Content = "Chọn hết / bỏ hết", Style = (Style)FindResource("Btn") };
        btnAll.Click += (_, _) => { bool on = checks.Any(c => c.IsChecked != true); foreach (var c in checks) c.IsChecked = on; };
        var btnOk = new Button { Content = "Sao chép", Style = (Style)FindResource("Btn"), Background = new System.Windows.Media.SolidColorBrush(System.Windows.Media.Color.FromRgb(0x1f, 0x4d, 0x2e)) };
        btnOk.Click += (_, _) => win.DialogResult = true;
        var btnCancel = new Button { Content = "Hủy", Style = (Style)FindResource("Btn") };
        btnCancel.Click += (_, _) => win.DialogResult = false;
        var bar = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 8, 0, 0) };
        bar.Children.Add(btnAll); bar.Children.Add(btnOk); bar.Children.Add(btnCancel);
        var head = new TextBlock { Text = $"Chép cấu hình farm của {src.Email} sang các acc được tích:", Foreground = fg, Margin = new Thickness(0, 0, 0, 8), TextWrapping = TextWrapping.Wrap };
        var grid = new Grid { Margin = new Thickness(12) };
        grid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        grid.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        grid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        grid.Children.Add(head);
        var sv = new ScrollViewer { Content = panel, VerticalScrollBarVisibility = ScrollBarVisibility.Auto }; Grid.SetRow(sv, 1); grid.Children.Add(sv);
        Grid.SetRow(bar, 2); grid.Children.Add(bar);
        win.Content = grid;
        if (win.ShowDialog() != true) return null;
        return checks.Where(c => c.IsChecked == true).Select(c => (AccountVm)c.Tag).ToList();
    }

    private sealed record FilterServer(int Id, string Text) { public override string ToString() => Text; }
    private System.ComponentModel.ICollectionView? _view;

    /// <summary>Danh sách server trong bộ lọc: "Tất cả server" + các server mà acc đang dùng.</summary>
    private void RebuildFilterServers()
    {
        int keep = (CmbFilterServer.SelectedItem as FilterServer)?.Id ?? 0;
        var list = new List<FilterServer> { new(0, "Tất cả server") };
        foreach (var g in _rows.Select(r => r.Profile.ServerId).Where(id => id > 0).Distinct().OrderBy(id => id))
        {
            var sv = _servers.FirstOrDefault(s => s.Id == g);
            list.Add(new FilterServer(g, sv != null ? sv.ToString() : $"[{g}]"));
        }
        CmbFilterServer.ItemsSource = list;
        CmbFilterServer.SelectedItem = list.FirstOrDefault(f => f.Id == keep) ?? list[0];
    }

    /// <summary>Lọc danh sách theo email / tên nhân vật (chứa chuỗi, không phân biệt hoa thường) và theo server.</summary>
    private void ApplyFilter()
    {
        string q = TxtFilter.Text.Trim();
        int sid = (CmbFilterServer.SelectedItem as FilterServer)?.Id ?? 0;
        _view!.Filter = o =>
        {
            var r = (AccountVm)o;
            if (sid > 0 && r.Profile.ServerId != sid) return false;
            if (q.Length == 0) return true;
            return r.Email.Contains(q, StringComparison.OrdinalIgnoreCase) || r.CharName.Contains(q, StringComparison.OrdinalIgnoreCase);
        };
        _view.Refresh();
        UpdateSelectAllUi();
    }

    private List<AccountVm> Visible() => _view == null ? _rows.ToList() : _view.Cast<AccountVm>().ToList();

    private void BtnFilter_Click(object sender, RoutedEventArgs e) => ApplyFilter();
    private void TxtFilter_KeyDown(object sender, System.Windows.Input.KeyEventArgs e) { if (e.Key == System.Windows.Input.Key.Enter) ApplyFilter(); }

    /// <summary>Chọn tất cả (các acc đang hiện sau khi lọc); bấm lại khi đã chọn hết thì bỏ chọn.</summary>
    private void BtnSelAll_Click(object sender, RoutedEventArgs e)
    {
        var vis = Visible();
        bool on = vis.Any(r => !r.Checked);
        foreach (var r in vis) r.Checked = on;
        UpdateSelectAllUi();
    }

    private void UpdateSelectAllUi()
    {
        var vis = Visible();
        bool all = vis.Count > 0 && vis.All(r => r.Checked);
        BtnSelAll.Content = all ? "Bỏ chọn tất cả" : "Chọn tất cả";
        TxtFilterCount.Text = $"{vis.Count}/{_rows.Count} acc · đã tích {_rows.Count(r => r.Checked)}";
    }

    private static string N(long v) => v.ToString("N0", System.Globalization.CultureInfo.GetCultureInfo("vi-VN"));

    /// <summary>Cập nhật vàng / vàng khóa / kim cương / kim cương khóa của acc (realtime theo gói tin).</summary>
    private static void RefreshMoney(AccountVm row, GameSession s)
    {
        row.Gold = N(s.Coin(GameSession.CoinGold));
        row.BoundGold = N(s.Coin(GameSession.CoinBoundGold));
        row.Gem = N(s.Coin(GameSession.CoinGem));
        row.BoundGem = N(s.Coin(GameSession.CoinBoundGem));
    }

    private void BtnLeave_Click(object sender, RoutedEventArgs e)
    {
        foreach (var row in Targets())
            LeaveGame(row, "Đã thoát game");
    }

    private void LeaveGame(AccountVm row, string status)
    {
        row.Engine?.Stop(); row.Engine = null;
        row.BossSvc?.Stop(); row.BossSvc = null;
        row.Session?.Dispose();
        row.Session = null;
        row.FarmGold = false; row.Training = false; row.BossOn = false;
        row.Status = status;
    }

    private async Task EnterGameAsync(AccountVm row, ServerEntry server)
    {
        if (row.Busy) return;
        LeaveGame(row, "Đang đăng nhập…");
        row.Busy = true;
        try
        {
            // Luôn làm mới token trước khi vào (token SDK / sign có hạn dùng)
            Log(row, $"Đăng nhập SDK + check login…");
            var auth = await _sdk.LoginAsync(row.Email, row.Profile.Password);
            row.Auth = auth; row.Uid = auth.UserId; row.LoginName = auth.LoginName;

            var session = new GameSession();
            row.AtkSpeedText = "chưa đánh";
            session.SpeedChanged += () => Dispatcher.BeginInvoke(() =>
            {
                // hiển thị như bảng nhân vật trong game: phần cộng thêm trên 100%
                row.AtkSpeedText = ((session.SpeedUp - 1) * 100).ToString("0.00", System.Globalization.CultureInfo.InvariantCulture) + "%";
                Log(row, $"Tốc đánh: {row.AtkSpeedText}");
            });
            string logDir = System.IO.Path.Combine(AccountStore.DataDir, "logs");
            System.IO.Directory.CreateDirectory(logDir);
            session.DumpDir = logDir;
            session.DumpTag = $"{row.Email}_S{server.Id}";
            Log(row, $"Ghi gói tin ra {logDir}\\packets_{session.DumpTag}.txt (giữ 5000 dòng mới nhất)");
            session.Log += m => Log(row, m);
            session.Closed += reason => Dispatcher.Invoke(() =>
            {
                if (row.Session == session) { row.Engine?.Stop(); row.Engine = null; row.BossSvc?.Stop(); row.BossSvc = null; row.FarmGold = false; row.Training = false; row.BossOn = false; row.Session = null; row.Status = "Mất kết nối: " + reason; }
                Log(row, $"Mất kết nối: {reason}");
            });
            session.MapChanged += inf => Dispatcher.Invoke(() =>
            {
                row.MapText = $"{inf.MapId} - {GameData.MapName(inf.MapId)} (kênh {inf.Line})";
                row.PosText = inf.GotMap ? $"({inf.X}, {inf.Y})" : "(chưa nhận)";
            });
            session.CoinsChanged += () => Dispatcher.BeginInvoke(() => RefreshMoney(row, session));
            row.Session = session;
            row.Status = $"Đang vào server {server.Id}…";
            var info = await session.EnterAsync(auth, SdkClient.DeviceFor(row.Email), server, 0);

            row.CharName = info.Name;
            if (row.Profile.CharName != info.Name) { row.Profile.CharName = info.Name; Save(); } // lưu theo bộ email-server để hiện/lọc lần sau
            row.Level = info.Level.ToString();
            row.MapText = $"{info.MapId} - {GameData.MapName(info.MapId)} (kênh {info.Line})";
            row.PosText = info.GotMap ? $"({info.X}, {info.Y})" : "(chưa nhận)";
            row.Status = $"Đang trong game (server {server.Id})";
            row.BossSvc?.Stop();
            row.BossSvc = new BossDataService(session, row.Farm, m => Log(row, m)); // luồng ngầm lấy dữ liệu boss, chu kỳ theo cài đặt của nhân vật
            row.BossSvc.Start();
            Log(row, $"TRONG GAME: {info.Name} | Lv {info.Level} | Lực chiến {info.Fight} | Bang {info.Union} | Map {info.MapId} {GameData.MapName(info.MapId)} kênh {info.Line} | Vị trí {(info.GotMap ? $"({info.X}, {info.Y})" : "(chưa nhận ResLoginMap)")}");
        }
        catch (Exception ex)
        {
            row.Session?.Dispose();
            row.Session = null;
            row.Status = "Lỗi: " + ex.Message;
            Log(row, $"LỖI: {ex.Message}");
        }
        finally
        {
            row.Busy = false;
        }
    }
}
