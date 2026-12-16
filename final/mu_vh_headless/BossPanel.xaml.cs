using System.Globalization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace MuBot;

/// <summary>Màn hình AUTO BOSS của acc đang chọn (cấu hình riêng, không dùng chung với AUTO VÀNG).</summary>
public partial class BossPanel : UserControl
{
    private static readonly Brush On = new SolidColorBrush(Color.FromRgb(0x1f, 0x61, 0x33));
    private static readonly Brush Off = new SolidColorBrush(Color.FromRgb(0x59, 0x33, 0x33));
    private static readonly Brush Stop = new SolidColorBrush(Color.FromRgb(0xc6, 0x28, 0x28));

    private AccountVm? _vm;
    private BossSettings _s = new();

    public event Action<AccountVm>? ToggleRequested;
    public event Action<AccountVm, bool>? CopyRequested;

    public BossPanel() { InitializeComponent(); IsEnabled = false; }

    public void Bind(AccountVm? vm)
    {
        if (_vm != null) _vm.PropertyChanged -= OnVmChanged;
        _vm = vm;
        IsEnabled = vm != null;
        _s = vm?.Farm.AutoBoss ?? new();
        if (vm != null) vm.PropertyChanged += OnVmChanged;
        Refresh();
    }

    private void OnVmChanged(object? s, System.ComponentModel.PropertyChangedEventArgs e)
    {
        if (e.PropertyName is nameof(AccountVm.BossOn) or nameof(AccountVm.FarmGold) or nameof(AccountVm.Training) or nameof(AccountVm.FarmNow) or nameof(AccountVm.Status))
            Dispatcher.BeginInvoke(Refresh);
    }

    private void Save() { _vm?.Farm.Save(); Refresh(); }

    private void Refresh()
    {
        bool on = _vm?.BossOn == true;
        bool gold = _vm?.FarmGold == true || _vm?.Training == true;
        BtnBoss.Content = on ? "■ STOP AUTO BOSS" : gold ? "▶ AUTO BOSS (đang chạy AUTO VÀNG)" : "▶ AUTO BOSS";
        BtnBoss.Background = on ? Stop : On;
        BtnBoss.IsEnabled = !gold;
        ShowNow();
        // đang chạy AUTO BOSS: khóa toàn bộ cài đặt bên dưới
        foreach (UIElement el in Root.Children)
            if (Grid.GetRow(el) > 0) { el.IsEnabled = !on; el.Opacity = on ? 0.55 : 1; }
        BtnPick.Content = $"CHỌN BOSS… ({_s.Bosses.Count})";
        SetToggle(TogSpot, _s.SpotOn); SetToggle(TogHidden, _s.HiddenOn); SetToggle(TogDiamond, _s.HiddenDiamond);
        SetToggle(TogExp, _s.HiddenExpCard); SetToggle(TogAoe, _s.AutoAoe);
        Put(TxtSpot, _s.SpotCoord);
        TxtSpot.IsEnabled = _s.SpotOn;
        Put(TxtSkipHp, _s.SkipHpPct.ToString());
        Put(TxtLootWait, _s.LootWaitSec.ToString());
        Put(TxtHiddenLimit, _s.HiddenLimit.ToString());
        Put(TxtRange, Math.Clamp(_s.AttackRangeMult, 0.1, 1.8).ToString("0.0", CultureInfo.InvariantCulture));
        Put(TxtDetect, (_s.DetectRange <= 0 ? 15 : Math.Min(15, _s.DetectRange)).ToString());
    }

    private static void Put(TextBox box, string value) { if (!box.IsKeyboardFocused) box.Text = value; }

    private void ShowNow()
    {
        TxtState.Inlines.Clear();
        if (_vm == null) { TxtState.Text = "Chưa chọn tài khoản."; return; }
        if (_vm.Session == null) { TxtState.Text = "Tài khoản chưa vào game."; return; }
        var p = (_vm.FarmNow ?? "").Split('|');
        if (!_vm.BossOn || p.Length < 4 || p[0] == "") return;
        void Add(string t, byte r, byte g, byte b) => TxtState.Inlines.Add(new System.Windows.Documents.Run(t) { Foreground = new SolidColorBrush(Color.FromRgb(r, g, b)) });
        Add(p[0] + ":  ", 0xb0, 0xb0, 0xcc);
        if (p[1].Trim() == "") return;
        Add(p[1], 0xFF, 0xB7, 0x4D); Add(" - ", 0x80, 0x80, 0xa0);
        Add(p[2], 0x4D, 0xD0, 0xE1); Add(" - ", 0x80, 0x80, 0xa0);
        Add(p[3], 0xA5, 0xD6, 0xA7);
    }

    private static void SetToggle(Button b, bool on)
    {
        b.Background = on ? On : Off;
        b.Foreground = on ? Brushes.White : new SolidColorBrush(Color.FromRgb(0xbb, 0xbb, 0xbb));
    }

    private void BtnBoss_Click(object sender, RoutedEventArgs e) { if (_vm != null) ToggleRequested?.Invoke(_vm); }
    private void CopyAll_Click(object sender, RoutedEventArgs e) { if (_vm != null) CopyRequested?.Invoke(_vm, true); }
    private void CopyPick_Click(object sender, RoutedEventArgs e) { if (_vm != null) CopyRequested?.Invoke(_vm, false); }

    private void Pick_Click(object sender, RoutedEventArgs e)
    {
        new BossSelectWindow(_s, _vm?.Email ?? "") { Owner = Window.GetWindow(this) }.ShowDialog();
        Save();
    }

    private void Smelt_Click(object sender, RoutedEventArgs e)
    {
        new BossSmeltWindow(_s, _vm?.Email ?? "") { Owner = Window.GetWindow(this) }.ShowDialog();
        Save();
    }

    private void Toggle_Click(object sender, RoutedEventArgs e)
    {
        if (sender == TogSpot) _s.SpotOn = !_s.SpotOn;
        else if (sender == TogHidden) _s.HiddenOn = !_s.HiddenOn;
        else if (sender == TogDiamond) _s.HiddenDiamond = !_s.HiddenDiamond;
        else if (sender == TogExp) _s.HiddenExpCard = !_s.HiddenExpCard;
        else if (sender == TogAoe) _s.AutoAoe = !_s.AutoAoe;
        Save();
    }

    private void Spot_LostFocus(object sender, RoutedEventArgs e)
    {
        var spots = FarmData.ParseSpots(TxtSpot.Text);
        _s.SpotCoord = spots.Count > 0 ? FarmData.SerializeSpots(spots) : TxtSpot.Text.Trim();
        TxtSpot.Text = _s.SpotCoord;
        Save();
    }

    private void Num_LostFocus(object sender, RoutedEventArgs e)
    {
        var box = (TextBox)sender;
        var t = box.Text.Trim().Replace(',', '.');
        bool ok = double.TryParse(t, NumberStyles.Float, CultureInfo.InvariantCulture, out double v);
        int n = ok ? (int)v : -1;
        if (box == TxtSkipHp) _s.SkipHpPct = n >= 0 && n <= 100 ? n : 90;
        else if (box == TxtLootWait) _s.LootWaitSec = n >= 1 ? Math.Min(n, 60) : 5;
        else if (box == TxtHiddenLimit) _s.HiddenLimit = Math.Max(0, n);
        else if (box == TxtRange) _s.AttackRangeMult = ok ? Math.Clamp(Math.Round(v, 1), 0.1, 1.8) : 1.8;
        else if (box == TxtDetect) _s.DetectRange = n > 0 ? Math.Min(n, 15) : 15;
        Save();
    }
}
