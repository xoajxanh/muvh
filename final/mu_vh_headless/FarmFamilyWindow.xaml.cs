using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace MuBot;

/// <summary>Popup CÀI ĐẶT 1 họ map (port từ client mod): chọn Map (tầng) > Kênh > Boss (+ giới hạn số lần giết).</summary>
public partial class FarmFamilyWindow : Window
{
    private static readonly Brush On = new SolidColorBrush(Color.FromRgb(0x1f, 0x61, 0x33));
    private static readonly Brush OffB = new SolidColorBrush(Color.FromRgb(0x33, 0x33, 0x33));
    private static readonly Brush Gray = new SolidColorBrush(Color.FromRgb(0xaa, 0xaa, 0xaa));

    private readonly FarmFamily _fam;
    private readonly FarmSettings _s;
    private int _tier;

    public FarmFamilyWindow(FarmFamily fam, FarmSettings settings, string email)
    {
        InitializeComponent();
        _fam = fam;
        _s = settings;
        Title = $"Cài đặt {fam.Label} — {email}";
        TxtTitle.Text = "CÀI ĐẶT " + fam.Label;
        _tier = _s.FamTier.TryGetValue(fam.Key, out var t) && t >= 1 && t <= fam.Tiers ? t : 1;
        Build();
    }

    private Button MakeBtn(string text, bool on, double w, double h, RoutedEventHandler click)
    {
        var b = new Button
        {
            Content = text, Width = w, Height = h, Margin = new Thickness(0, 0, 4, 4), Background = on ? On : OffB,
            Foreground = on ? Brushes.White : Gray, BorderBrush = new SolidColorBrush(Color.FromRgb(0x48, 0x48, 0x88)),
            Cursor = System.Windows.Input.Cursors.Hand,
        };
        b.Click += click;
        return b;
    }

    private void Build()
    {
        bool famOn = _s.FamOn.TryGetValue(_fam.Key, out var v) && v;
        TxtStatus.Text = famOn
            ? "Đang BẬT (ON) ở ngoài - các lựa chọn bên dưới có hiệu lực."
            : "Đang TẮT (OFF) ở ngoài - bật ON ngoài màn hình thì lựa chọn mới có hiệu lực.";
        TxtStatus.Foreground = famOn ? new SolidColorBrush(Color.FromRgb(0x66, 0xff, 0x66)) : new SolidColorBrush(Color.FromRgb(0xff, 0x77, 0x77));

        PnlTiers.Children.Clear();
        for (int t = 1; t <= _fam.Tiers; t++)
        {
            int tt = t;
            PnlTiers.Children.Add(MakeBtn(_fam.TierLabel(t), t == _tier, 84, 28, (_, _) =>
            {
                _tier = tt; _s.FamTier[_fam.Key] = tt; _s.Save(); Build();
            }));
        }

        // Chỉ Hoang Dã có 3 kênh; các họ map khác 1 kênh nên không có gì để chọn
        PnlChannels.Children.Clear();
        int channels = FarmData.Maps(_fam.Key, _tier).Select(m => FarmData.ChannelCount(m.MapId)).DefaultIfEmpty(1).Max();
        if (channels == 1)
            PnlChannels.Children.Add(new TextBlock { Text = "Map này chỉ có 1 kênh.", Foreground = Gray });
        for (int ch = 1; channels > 1 && ch <= channels; ch++)
        {
            int c = ch;
            PnlChannels.Children.Add(MakeBtn($"Kênh {ch}", _s.Channels[ch - 1], 111, 28, (_, _) =>
            {
                _s.Channels[c - 1] = !_s.Channels[c - 1]; _s.Save(); Build();
            }));
        }

        PnlBosses.Children.Clear();
        foreach (var map in FarmData.Maps(_fam.Key, _tier))
        {
            PnlBosses.Children.Add(new TextBlock
            {
                Text = $"--- {map.Title} ---", Foreground = new SolidColorBrush(Color.FromRgb(0xff, 0xd7, 0x00)),
                HorizontalAlignment = HorizontalAlignment.Center, Margin = new Thickness(0, 6, 0, 6),
            });
            var wrap = new WrapPanel();
            foreach (var boss in map.Bosses)
            {
                string key = FarmData.BossKey(map.MapId, boss.Id);
                bool sel = _s.Bosses.Contains(key);
                var cell = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 0, 8, 6) };
                var btn = MakeBtn(boss.Name, sel, 190, 34, (_, _) =>
                {
                    if (!_s.Bosses.Remove(key)) _s.Bosses.Add(key);
                    _s.Save(); Build();
                });
                btn.Margin = new Thickness(0, 0, 3, 0);
                var lim = new TextBox
                {
                    Width = 42, Height = 34, Text = _s.Limits.TryGetValue(key, out var l) ? l : "",
                    Background = new SolidColorBrush(Color.FromRgb(0x0d, 0x0d, 0x1a)), Foreground = new SolidColorBrush(Color.FromRgb(0xff, 0xd7, 0x00)),
                    BorderBrush = new SolidColorBrush(Color.FromRgb(0x34, 0x34, 0x58)), HorizontalContentAlignment = HorizontalAlignment.Center,
                    VerticalContentAlignment = VerticalAlignment.Center, ToolTip = "Giới hạn số lần giết (trống = không giới hạn)",
                };
                lim.LostFocus += (_, _) =>
                {
                    string t = lim.Text.Trim();
                    if (t == "" || t == "0") _s.Limits.Remove(key); else _s.Limits[key] = t;
                    _s.Save();
                };
                cell.Children.Add(btn);
                cell.Children.Add(lim);
                wrap.Children.Add(cell);
            }
            PnlBosses.Children.Add(wrap);
        }
    }
}
