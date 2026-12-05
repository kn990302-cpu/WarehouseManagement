using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;

namespace WarehouseManagement.UI.Views.Outbound;

// Người phụ trách: Cao Xuân Thành
// Giao diện chỉ gọi CustomerService, không truy cập database trực tiếp (quy tắc 3 lớp).
public partial class CustomerView : UserControl
{
    private readonly CustomerService _customerService = new();

    /// <summary>Khách hàng đang được chọn để sửa. null = đang thêm mới.</summary>
    private CustomerItem? _selected;

    public CustomerView()
    {
        InitializeComponent();
    }

    private void UserControl_Loaded(object sender, RoutedEventArgs e)
    {
        Run(() =>
        {
            LoadCustomers();
            ResetForm();
        });
    }

    // ===== Danh sách =====

    private void LoadCustomers(int? selectId = null)
    {
        var customers = _customerService.GetAll(SearchBox.Text);
        CustomerGrid.ItemsSource = customers;

        if (selectId is not null)
        {
            CustomerGrid.SelectedItem = customers.FirstOrDefault(s => s.Id == selectId);
        }
    }

    private void SearchButton_Click(object sender, RoutedEventArgs e) => Run(() => LoadCustomers());

    private void SearchBox_KeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.Enter)
        {
            Run(() => LoadCustomers());
        }
    }

    private void CustomerGrid_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (CustomerGrid.SelectedItem is CustomerItem customer)
        {
            FillForm(customer);
        }
    }

    // ===== Form =====

    private void ResetForm()
    {
        _selected = null;
        CustomerGrid.SelectedItem = null;

        FormTitle.Text = "Thêm khách hàng mới";
        CodeBox.Text = string.Empty;
        NameBox.Text = string.Empty;
        PhoneBox.Text = string.Empty;
        EmailBox.Text = string.Empty;
        AddressBox.Text = string.Empty;
        DeleteButton.IsEnabled = false;
    }

    private void FillForm(CustomerItem customer)
    {
        _selected = customer;

        FormTitle.Text = $"Sửa khách hàng: {customer.Code}";
        CodeBox.Text = customer.Code;
        NameBox.Text = customer.Name;
        PhoneBox.Text = customer.Phone ?? string.Empty;
        EmailBox.Text = customer.Email ?? string.Empty;
        AddressBox.Text = customer.Address ?? string.Empty;
        DeleteButton.IsEnabled = true;
    }

    private void NewButton_Click(object sender, RoutedEventArgs e)
    {
        ResetForm();
        MessageText.Text = string.Empty;
    }

    private void SaveButton_Click(object sender, RoutedEventArgs e)
    {
        Run(() =>
        {
            var editingId = _selected?.Id;

            var result = editingId is null
                ? _customerService.Create(CodeBox.Text, NameBox.Text, PhoneBox.Text, EmailBox.Text, AddressBox.Text)
                : _customerService.Update(editingId.Value, CodeBox.Text, NameBox.Text, PhoneBox.Text, EmailBox.Text, AddressBox.Text);

            ShowMessage(result);
            if (!result.Success)
            {
                return;
            }

            if (editingId is null)
            {
                LoadCustomers();
                ResetForm();
            }
            else
            {
                LoadCustomers(editingId);
            }
        });
    }

    private void DeleteButton_Click(object sender, RoutedEventArgs e)
    {
        if (_selected is not { } target)
        {
            return;
        }

        var confirm = MessageBox.Show(
            $"Bạn có chắc muốn xóa khách hàng '{target.Code} – {target.Name}'?",
            "Xác nhận",
            MessageBoxButton.YesNo,
            MessageBoxImage.Question);

        if (confirm != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _customerService.Delete(target.Id);
            ShowMessage(result);

            if (result.Success)
            {
                LoadCustomers();
                ResetForm();
            }
        });
    }

    // ===== Hàm phụ =====

    private void ShowMessage(ServiceResult result)
    {
        MessageText.Text = result.Message;
        MessageText.Foreground = result.Success ? Brushes.SeaGreen : Brushes.Firebrick;
    }

    /// <summary>Chạy một thao tác; nếu lỗi (mất kết nối, không đủ quyền...) thì báo lỗi thay vì làm sập chương trình.</summary>
    private void Run(Action action)
    {
        try
        {
            action();
        }
        catch (UnauthorizedAccessException ex)
        {
            ShowMessage(ServiceResult.Fail(ex.Message));
        }
        catch (Exception)
        {
            ShowMessage(ServiceResult.Fail("Không kết nối được database hoặc có lỗi khi xử lý. Vui lòng thử lại."));
        }
    }
}
