using System.Windows;

namespace MuBot;

public partial class EditAccountWindow : Window
{
    public string Email => TxtEmail.Text;
    public string Password => TxtPass.Text;
    public int ServerId => (CmbServer.SelectedItem as ServerEntry)?.Id ?? 0;

    public EditAccountWindow(List<ServerEntry> servers, AccountProfile p)
    {
        InitializeComponent();
        TxtEmail.Text = p.Email;
        TxtPass.Text = p.Password;
        CmbServer.ItemsSource = servers;
        CmbServer.SelectedItem = servers.FirstOrDefault(s => s.Id == p.ServerId);
    }

    private void Ok_Click(object sender, RoutedEventArgs e)
    {
        if (TxtEmail.Text.Trim().Length == 0 || TxtPass.Text.Length == 0)
        {
            MessageBox.Show(this, "Cần nhập email và mật khẩu.", "Sửa tài khoản");
            return;
        }
        if (ServerId <= 0)
        {
            MessageBox.Show(this, "Cần chọn server: một tài khoản phải gắn với một server.", "Sửa tài khoản");
            return;
        }
        DialogResult = true;
    }
}
