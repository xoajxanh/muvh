using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace MuBot;

/// <summary>Màn hình ngoài của MAP VIP (port từ client mod): 4 họ map + toạ độ farm + giữ trang sức / tách đồ / đá chuyển bộ.</summary>
public partial class FarmPanel : UserControl
{
    private static readonly Brush On = new SolidColorBrush(Color.FromRgb(0x1f, 0x61, 0x33));
    private static readonly Brush Off = new SolidColorBrush(Color.FromRgb(0x59, 0x33, 0x33));
    private static readonly Brush Stop = new SolidColorBrush(Color.FromRgb(0xc6, 0x28, 0x28));
    private static readonly Brush Blue = new SolidColorBrush(Color.FromRgb(0x23, 0x4a, 0x73));

    private AccountVm? _vm;
    private FarmSettings _s = new();

    /// <summary>Bấm nút FARM VÀNG: bật/tắt cho acc đang hiển thị (MainWindow xử lý).</summary>
    public event Action<AccountVm>? ToggleRequested;
    /// <summary>Sao chép cấu hình acc đang hiển thị sang: tất cả acc (all=true) hoặc hộp chọn acc (all=false). MainWindow xử lý.</summary>
    public event Action<AccountVm, bool>? CopyRequested;

    public FarmPanel() { InitializeComponent(); IsEnabled = false; }

    /// <summary>Hiển thị cài đặt của tài khoản vm (mỗi acc một bộ riêng); null = chưa chọn acc.</summary>
    public void Bind(AccountVm? vm)
    {
        if (_vm != null) _vm.PropertyChanged -= OnVmChanged;
        _vm = vm;
        IsEnabled = vm != null;
        if (vm != null) { _s = vm.Farm; vm.PropertyChanged += OnVmChanged; }
        Refresh();
    }

    private void OnVmChanged(object? s, System.ComponentModel.PropertyChangedEventArgs e)
    {
        if (e.PropertyName == nameof(AccountVm.FarmGold) || e.PropertyName == nameof(AccountVm.Training) || e.PropertyName == nameof(AccountVm.BossOn) || e.PropertyName == nameof(AccountVm.Status) || e.PropertyName == nameof(AccountVm.FarmStats) || e.PropertyName == nameof(AccountVm.FarmNow)) Dispatcher.BeginInvoke(Refresh);
    }

    // "thời gian|vàng|vàng khóa" -> THỐNG KÊ (thời gian): Vàng +X  Vàng khóa +Y (màu như client mod)
    private void ShowStats(string raw)
    {
        TxtFarmStats.Inlines.Clear();
        var p = raw.Split('|');
        if (p.Length != 3) return;
        TxtFarmStats.Inlines.Add(new System.Windows.Documents.Run($"THỐNG KÊ ({p[0]}): ") { Foreground = Brushes.White });
        TxtFarmStats.Inlines.Add(new System.Windows.Documents.Run($"Vàng {p[1]}") { Foreground = new SolidColorBrush(Color.FromRgb(0xFF, 0xD7, 0x00)) });
        TxtFarmStats.Inlines.Add(new System.Windows.Documents.Run("   "));
        TxtFarmStats.Inlines.Add(new System.Windows.Documents.Run($"Vàng khóa {p[2]}") { Foreground = new SolidColorBrush(Color.FromRgb(0x4F, 0xC3, 0xF7)) });
    }

    private void BtnFarm_Click(object sender, RoutedEventArgs e) { if (_vm != null) ToggleRequested?.Invoke(_vm); }

    private Button Tog(string key) => key switch { "hd" => TogHd, "ts" => TogTs, "tl" => TogTl, _ => TogLn };
    private Button Set(string key) => key switch { "hd" => SetHd, "ts" => SetTs, "tl" => SetTl, _ => SetLn };

    /// <summary>Mục tiêu hiện tại: "Đang đánh  HV13 - K1 - Tên boss", 3 khúc 3 màu.</summary>
    private void ShowNow()
    {
        TxtFarmState.Inlines.Clear();
        if (_vm == null) { TxtFarmState.Inlines.Add(new System.Windows.Documents.Run("Chưa chọn tài khoản.")); return; }
        if (_vm.Session == null) { TxtFarmState.Inlines.Add(new System.Windows.Documents.Run("Tài khoản chưa vào game.")); return; }
        var p = (_vm.FarmNow ?? "").Split('|');
        if (!(_vm.FarmGold || _vm.Training) || p.Length < 4 || p[0] == "") return;
        Brush B(byte r, byte g, byte b) => new SolidColorBrush(Color.FromRgb(r, g, b));
        void Add(string t, Brush br, bool bold = false) => TxtFarmState.Inlines.Add(new System.Windows.Documents.Run(t) { Foreground = br, FontWeight = bold ? FontWeights.Bold : FontWeights.Normal });
        Add(p[0] + ":  ", B(0xb0, 0xb0, 0xcc));
        if (p[1].Trim() == "") return;
        Add(p[1], B(0xFF, 0xB7, 0x4D), true);   // map: cam
        Add(" - ", B(0x80, 0x80, 0xa0));
        Add(p[2], B(0x4D, 0xD0, 0xE1), true);   // kênh: xanh lơ
        Add(" - ", B(0x80, 0x80, 0xa0));
        Add(p[3], B(0xA5, 0xD6, 0xA7), true);   // boss: xanh lá
    }

    private void Refresh()
    {
        bool farm = _vm?.FarmGold == true;
        bool training = _vm?.Training == true;
        bool boss = _vm?.BossOn == true;
        BtnFarm.Content = farm ? "■ STOP AUTO VÀNG" : training ? "■ STOP TRAIN" : boss ? "▶ AUTO VÀNG (đang chạy AUTO BOSS)" : "▶ AUTO VÀNG";
        BtnFarm.IsEnabled = !boss;
        BtnFarm.Background = farm || training ? Stop : On;
        // đang farm vàng: khóa toàn bộ cài đặt bên dưới hàng nút
        foreach (UIElement el in Root.Children)
            if (Grid.GetRow(el) > 0) { el.IsEnabled = !farm; el.Opacity = farm ? 0.55 : 1; }
        ShowStats(_vm?.FarmStats ?? "");
        ShowNow();
        if (_vm == null) return;
        foreach (var f in FarmData.Families)
        {
            bool on = _s.FamOn.TryGetValue(f.Key, out var v) && v;
            var t = Tog(f.Key);
            t.Content = f.Label;
            t.Background = on ? On : Off;
            t.Foreground = on ? Brushes.White : new SolidColorBrush(Color.FromRgb(0xbb, 0xbb, 0xbb));
            int n = FarmData.SelCount(f, _s);
            var b = Set(f.Key);
            b.Content = "CÀI ĐẶT" + (n > 0 ? $" ({n})" : "");
            b.Background = Blue;
        }
        TxtCoord.Text = _s.ReturnCoord;
        SetToggle(TogCoord, _s.CoordOn);
        TxtCoord.IsEnabled = _s.CoordOn;
        if (!TxtTrain.IsKeyboardFocused) TxtTrain.Text = _s.TrainCoord;
        SetToggle(TogTrain, _s.TrainOn);
        TxtTrain.IsEnabled = _s.TrainOn;
        SetToggle(TogKeepGold, _s.KeepGold);
        SetToggle(TogStone, _s.StoneAuto);
        SetToggle(TogAoe, _s.AutoAoe);
        LblSmelt.Text = _s.SmeltMaxC > 0 ? "Tách đồ <= C" : "KHÔNG TÁCH/THU HỒI ĐỒ";
        LblSmelt.Foreground = _s.SmeltMaxC > 0 ? Brushes.White : new SolidColorBrush(Color.FromRgb(0xff, 0x80, 0x80));
        TxtSmelt.Text = _s.SmeltMaxC.ToString();
        TxtStone.Text = _s.StoneKeep > 0 ? _s.StoneKeep.ToString() : "";
        if (!TxtRangeMult.IsKeyboardFocused) TxtRangeMult.Text = Math.Clamp(_s.AttackRangeMult, 0.1, 1.8).ToString("0.0", System.Globalization.CultureInfo.InvariantCulture);
        if (!TxtDetect.IsKeyboardFocused) TxtDetect.Text = (_s.DetectRange <= 0 ? 15 : Math.Min(15, _s.DetectRange)).ToString();
    }

    private static void SetToggle(Button b, bool on)
    {
        b.Background = on ? On : Off;
        b.Foreground = on ? Brushes.White : new SolidColorBrush(Color.FromRgb(0xbb, 0xbb, 0xbb));
    }

    private void Fam_Toggle(object sender, RoutedEventArgs e)
    {
        string key = (string)((Button)sender).Tag;
        _s.FamOn[key] = !(_s.FamOn.TryGetValue(key, out var v) && v);
        _s.Save();
        Refresh();
    }

    private void Fam_Settings(object sender, RoutedEventArgs e)
    {
        string key = (string)((Button)sender).Tag;
        new FarmFamilyWindow(FarmData.Families.First(f => f.Key == key), _s, _vm?.Email ?? "") { Owner = Window.GetWindow(this) }.ShowDialog();
        Refresh();
    }

    private void SaveCoord(string coord)
    {
        _s.ReturnCoord = coord;
        TxtCoord.Text = coord;
        _s.Save();
    }

    private void Coord_LostFocus(object sender, RoutedEventArgs e)
    {
        // Chuẩn hóa dạng cũ (mapId;x#y) sang mapId#x#y khi sửa tay
        var spots = FarmData.ParseSpots(TxtCoord.Text);
        SaveCoord(spots.Count > 0 ? FarmData.SerializeSpots(spots) : TxtCoord.Text.Trim());
    }

    private void CopyAll_Click(object sender, RoutedEventArgs e) { if (_vm != null) CopyRequested?.Invoke(_vm, true); }
    private void CopyPick_Click(object sender, RoutedEventArgs e) { if (_vm != null) CopyRequested?.Invoke(_vm, false); }

    private void CoordOn_Click(object sender, RoutedEventArgs e) { _s.CoordOn = !_s.CoordOn; _s.Save(); Refresh(); }
    private void TrainOn_Click(object sender, RoutedEventArgs e) { _s.TrainOn = !_s.TrainOn; _s.Save(); Refresh(); }
    private void Train_LostFocus(object sender, RoutedEventArgs e)
    {
        var spots = FarmData.ParseSpots(TxtTrain.Text);
        _s.TrainCoord = spots.Count > 0 ? FarmData.SerializeSpots(spots.Take(1)) : TxtTrain.Text.Trim();
        TxtTrain.Text = _s.TrainCoord;
        _s.Save();
    }
    private void KeepGold_Click(object sender, RoutedEventArgs e) { _s.KeepGold = !_s.KeepGold; _s.Save(); Refresh(); }
    private void Aoe_Click(object sender, RoutedEventArgs e) { _s.AutoAoe = !_s.AutoAoe; _s.Save(); Refresh(); }
    private void Stone_Click(object sender, RoutedEventArgs e) { _s.StoneAuto = !_s.StoneAuto; _s.Save(); Refresh(); }

    private void Smelt_LostFocus(object sender, RoutedEventArgs e)
    {
        _s.SmeltMaxC = int.TryParse(TxtSmelt.Text.Trim(), out int n) && n > 0 ? n : 0;
        _s.Save(); Refresh();
    }

    private void RangeMult_LostFocus(object sender, RoutedEventArgs e)
    {
        var t = TxtRangeMult.Text.Trim().Replace(',', '.');
        _s.AttackRangeMult = double.TryParse(t, System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out double v)
            ? Math.Clamp(Math.Round(v, 1), 0.1, 1.8) : 1.8;
        _s.Save(); Refresh();
    }

    private void Detect_LostFocus(object sender, RoutedEventArgs e)
    {
        _s.DetectRange = int.TryParse(TxtDetect.Text.Trim(), out int n) && n > 0 ? Math.Min(n, 15) : 15;
        _s.Save(); Refresh();
    }

    private void Stone_LostFocus(object sender, RoutedEventArgs e)
    {
        _s.StoneKeep = int.TryParse(TxtStone.Text.Trim(), out int n) && n > 0 ? n : 0;
        _s.Save(); Refresh();
    }
}
