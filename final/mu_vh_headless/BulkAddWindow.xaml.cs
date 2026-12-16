using System.Windows;

namespace MuBot;

public partial class BulkAddWindow : Window
{
    public string[] Lines { get; private set; } = [];

    public string DefaultServerText { get; set; } = "";

    public BulkAddWindow()
    {
        InitializeComponent();
        Loaded += (_, _) => TxtHint.Text =
            "Mỗi dòng một tài khoản, dạng:  email|mật khẩu|idServer\n" +
            $"Bỏ trống idServer = dùng server đang chọn: {DefaultServerText}";
    }

    private void Ok_Click(object sender, RoutedEventArgs e)
    {
        Lines = TxtLines.Text.Split(["\r\n", "\n"], StringSplitOptions.RemoveEmptyEntries);
        DialogResult = true;
    }
}
