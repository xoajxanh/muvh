// =========================================================================
// [MOD FEATURE]: MU BOT - HOP CHON BOSS (C1-C15) VA HOP CAI DAT TACH DO / DONG NGON cua AUTO BOSS
// =========================================================================
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace MuBot;

internal static class BossUi
{
    public static Brush Rgb(byte r, byte g, byte b) => new SolidColorBrush(Color.FromRgb(r, g, b));

    public static Window Setup(Window w, string title, double width, double height)
    {
        w.Title = title; w.Width = width; w.Height = height;
        w.WindowStartupLocation = WindowStartupLocation.CenterOwner;
        w.Background = Rgb(0x10, 0x10, 0x1c); w.Foreground = Rgb(0xe6, 0xe6, 0xf5);
        return w;
    }

    public static Button Btn(string text, Brush? bg = null)
    {
        var b = new Button { Content = text, Margin = new Thickness(0, 0, 4, 4), Padding = new Thickness(10, 4, 10, 4) };
        b.SetResourceReference(FrameworkElement.StyleProperty, "Btn");
        if (bg != null) b.Background = bg;
        return b;
    }

    public static TextBlock Head(string text) => new() { Text = text, FontWeight = FontWeights.Bold, Foreground = Rgb(0xFF, 0xD7, 0x00), Margin = new Thickness(0, 10, 0, 4), FontSize = 14 };

    public static CheckBox Check(string text, bool on, Action<bool> set)
    {
        var c = new CheckBox { Content = text, IsChecked = on, Foreground = Rgb(0xe6, 0xe6, 0xf5), Margin = new Thickness(0, 3, 14, 3), VerticalContentAlignment = VerticalAlignment.Center };
        c.Checked += (_, _) => set(true);
        c.Unchecked += (_, _) => set(false);
        return c;
    }
}

/// <summary>Chọn boss cần đánh theo chuyển C1-C15, mỗi boss có ô giới hạn số con (0/trống = không giới hạn).</summary>
public sealed class BossSelectWindow : Window
{
    private readonly BossSettings _s;
    private readonly StackPanel _list = new();
    private readonly WrapPanel _tiers = new();
    private int _tier;

    public BossSelectWindow(BossSettings s, string email)
    {
        _s = s;
        BossUi.Setup(this, $"AUTO BOSS — chọn boss ({email})", 720, 640);
        // mở ở chuyển đầu tiên đang có boss được chọn, không thì chuyển hiện tại
        _tier = BossData.Tiers.FirstOrDefault(t => t.Maps.Any(m => m.Bosses.Any(b => s.Bosses.Contains(FarmData.BossKey(m.MapId, b.Id)))))?.Tier ?? s.CurTier;
        var root = new DockPanel { Margin = new Thickness(12) };
        DockPanel.SetDock(_tiers, Dock.Top);
        root.Children.Add(_tiers);
        var close = BossUi.Btn("XONG", BossUi.Rgb(0x1f, 0x61, 0x33));
        close.HorizontalAlignment = HorizontalAlignment.Right; close.MinWidth = 120;
        close.Click += (_, _) => Close();
        DockPanel.SetDock(close, Dock.Bottom);
        root.Children.Add(close);
        root.Children.Add(new ScrollViewer { Content = _list, VerticalScrollBarVisibility = ScrollBarVisibility.Auto });
        Content = root;
        Build();
    }

    private void Build()
    {
        _tiers.Children.Clear();
        foreach (var t in BossData.Tiers)
        {
            int n = t.Maps.Sum(m => m.Bosses.Count(b => _s.Bosses.Contains(FarmData.BossKey(m.MapId, b.Id))));
            var b = BossUi.Btn($"C{t.Tier}" + (n > 0 ? $" ({n})" : ""), t.Tier == _tier ? BossUi.Rgb(0x2d, 0x2d, 0x6e) : null);
            int tier = t.Tier;
            b.Click += (_, _) => { _tier = tier; Build(); };
            _tiers.Children.Add(b);
        }
        _list.Children.Clear();
        var def = BossData.Tiers.FirstOrDefault(t => t.Tier == _tier);
        if (def == null) { _list.Children.Add(new TextBlock { Text = "Không có dữ liệu boss (data\\boss_maps.json)." }); return; }
        foreach (var map in def.Maps)
        {
            var head = new StackPanel { Orientation = Orientation.Horizontal };
            head.Children.Add(BossUi.Head(map.Title + "   "));
            var keys = map.Bosses.Select(b => FarmData.BossKey(map.MapId, b.Id)).ToList();
            var all = BossUi.Btn(keys.All(_s.Bosses.Contains) ? "Bỏ chọn map" : "Chọn cả map");
            all.FontSize = 11; all.Margin = new Thickness(0, 8, 0, 2);
            all.Click += (_, _) =>
            {
                if (keys.All(_s.Bosses.Contains)) foreach (var k in keys) _s.Bosses.Remove(k);
                else foreach (var k in keys) _s.Bosses.Add(k);
                Build();
            };
            head.Children.Add(all);
            _list.Children.Add(head);
            foreach (var boss in map.Bosses)
            {
                string bk = FarmData.BossKey(map.MapId, boss.Id);
                var row = new StackPanel { Orientation = Orientation.Horizontal };
                var check = BossUi.Check(boss.Name, _s.Bosses.Contains(bk), on => { if (on) _s.Bosses.Add(bk); else _s.Bosses.Remove(bk); });
                check.Width = 320;
                row.Children.Add(check);
                row.Children.Add(new TextBlock { Text = "Giới hạn số con: ", Foreground = BossUi.Rgb(0x9a, 0x9a, 0xc0), VerticalAlignment = VerticalAlignment.Center });
                var lim = new TextBox { Width = 60, Text = _s.Limits.TryGetValue(bk, out var v) && v > 0 ? v.ToString() : "" };
                lim.SetResourceReference(FrameworkElement.StyleProperty, "Inp");
                lim.TextChanged += (_, _) => { if (int.TryParse(lim.Text.Trim(), out int x) && x > 0) _s.Limits[bk] = x; else _s.Limits.Remove(bk); };
                row.Children.Add(lim);
                _list.Children.Add(row);
            }
        }
    }
}

/// <summary>Cài đặt tách đồ theo chuyển (đỏ của client = tách, giữ dòng ngon) và quy định dòng ngon.</summary>
public sealed class BossSmeltWindow : Window
{
    private readonly BossSettings _s;
    private readonly StackPanel _body = new();

    public BossSmeltWindow(BossSettings s, string email)
    {
        _s = s;
        BossUi.Setup(this, $"AUTO BOSS — tách đồ / dòng ngon ({email})", 760, 700);
        var root = new DockPanel { Margin = new Thickness(12) };
        var close = BossUi.Btn("XONG", BossUi.Rgb(0x1f, 0x61, 0x33));
        close.HorizontalAlignment = HorizontalAlignment.Right; close.MinWidth = 120;
        close.Click += (_, _) => Close();
        DockPanel.SetDock(close, Dock.Bottom);
        root.Children.Add(close);
        root.Children.Add(new ScrollViewer { Content = _body, VerticalScrollBarVisibility = ScrollBarVisibility.Auto });
        Content = root;
        Build();
    }

    private void Build()
    {
        _body.Children.Clear();
        var top = new StackPanel { Orientation = Orientation.Horizontal };
        top.Children.Add(new TextBlock { Text = "Chuyển hiện tại của nhân vật: ", VerticalAlignment = VerticalAlignment.Center });
        var combo = new ComboBox { Width = 70 };
        for (int i = 1; i <= 15; i++) combo.Items.Add($"C{i}");
        combo.SelectedIndex = Math.Clamp(_s.CurTier, 1, 15) - 1;
        combo.SelectionChanged += (_, _) => { _s.CurTier = combo.SelectedIndex + 1; Build(); };
        top.Children.Add(combo);
        _body.Children.Add(top);
        _body.Children.Add(new TextBlock { Text = "*** Luôn giữ đồ Cường Hóa, Gia Cường, Tái Sinh, Skill Bộ. Ô được tích = TÁCH (hàng \"Giữ dòng ngon\" tích = giữ lại đồ đạt quy định bên dưới).", Foreground = BossUi.Rgb(0xff, 0x9a, 0x9a), TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 6, 0, 0) });

        Block("TRANG SỨC TRÁC VIỆT", true, "KeepGoodTV", 1, ("Nhẫn", "Ring", null), ("Dây chuyền", "Necklace", null), ("Khuyên tai", "Earring", null));
        Block("ĐỒ CHUYỂN SINH", false, "KeepGood", 1, ("Vũ khí", "Weapon", null), ("Nón", "Hat", null), ("Áo", "Armor", null), ("Quần", "Pants", null), ("Tay", "Gloves", null), ("Chân", "Boots", null));
        Block("TRANG SỨC CHUYỂN SINH", false, "KeepGoodJS", 1, ("Nhẫn", "RingL", "RingR"), ("Dây chuyền", "Necklace2", null), ("Khuyên tai", "EarringL", "EarringR"));
        Block("THUỘC TÍNH KHÁC (Phụ Ma có từ chuyển 9)", false, null, 9, ("Phụ Ma", "Fumo", null));

        _body.Children.Add(BossUi.Head("QUY ĐỊNH DÒNG NGON"));
        _body.Children.Add(new TextBlock { Text = "Vũ khí/trang phục Trác Việt: cần 1 dòng chính + 1 dòng phụ. Trang sức và đồ chuyển sinh: MỌI dòng phải nằm trong danh sách tích. Không tích dòng nào = giữ tất cả.", Foreground = BossUi.Rgb(0x9a, 0x9a, 0xc0), TextWrapping = TextWrapping.Wrap });
        foreach (var g in BossEngine.GoodGroups)
        {
            _body.Children.Add(new TextBlock { Text = g.Title, Margin = new Thickness(0, 8, 0, 0), FontWeight = FontWeights.Bold, Foreground = BossUi.Rgb(0x4F, 0xC3, 0xF7) });
            var wrap = new WrapPanel();
            foreach (var key in g.Keys)
            {
                string full = g.Cat + "|" + key;
                wrap.Children.Add(BossUi.Check(BossEngine.OptNames[key], _s.GoodOn(g.Cat, key), on => _s.Good[full] = on));
            }
            _body.Children.Add(wrap);
        }
    }

    /// <summary>Một khối: 4 cột chuyển (trang sức TV: x-3..x; còn lại: x-2..x+1), cột đầu là "&lt;=".</summary>
    private void Block(string title, bool tv, string? keepPrefix, int minTier, params (string Label, string Prefix, string? Linked)[] rows)
    {
        _body.Children.Add(BossUi.Head(title));
        int x = Math.Clamp(_s.CurTier, 1, 15);
        int first = tv ? x - 3 : x - 2;
        if (minTier > 1) first = Math.Max(minTier, first); // khối chỉ có từ chuyển minTier: luôn đủ 4 cột bắt đầu từ đó
        var tiers = Enumerable.Range(first, 4).Where(t => t is >= 1 and <= 15).ToList();
        var grid = new Grid();
        grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(150) });
        foreach (var _ in tiers) grid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(90) });
        int r = 0;
        void Row(string label, string prefix, string? linked)
        {
            grid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            var l = new TextBlock { Text = label, VerticalAlignment = VerticalAlignment.Center };
            Grid.SetRow(l, r); grid.Children.Add(l);
            for (int i = 0; i < tiers.Count; i++)
            {
                string key = $"{prefix}_C{tiers[i]}";
                string? key2 = linked == null ? null : $"{linked}_C{tiers[i]}";
                var c = BossUi.Check((i == 0 ? "<=" : "") + $"C{tiers[i]}", _s.SmeltOn(key), on => { _s.Smelt[key] = on; if (key2 != null) _s.Smelt[key2] = on; });
                Grid.SetRow(c, r); Grid.SetColumn(c, i + 1); grid.Children.Add(c);
            }
            r++;
        }
        if (keepPrefix != null) Row("★ Giữ dòng ngon", keepPrefix, null);
        foreach (var row in rows) Row("Tách " + row.Label, row.Prefix, row.Linked);
        _body.Children.Add(grid);
    }
}
