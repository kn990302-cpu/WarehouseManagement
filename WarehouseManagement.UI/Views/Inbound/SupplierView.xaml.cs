using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;

namespace WarehouseManagement.UI.Views.Inbound;

// Người phụ trách: Vương Quốc Đức
// Giao diện chỉ gọi SupplierService, không truy cập database trực tiếp (quy tắc 3 lớp).
public partial class SupplierView : UserControl
{
    private readonly SupplierService _supplierService = new();

    /// <summary>Nhà cung cấp đang được chọn để sửa. null = đang thêm mới.</summary>
    private SupplierItem? _selected;

    public SupplierView()
    {
        InitializeComponent();
    }

    private void UserControl_Loaded(object sender, RoutedEventArgs e)
    {
        Run(() =>
        {
            LoadSuppliers();
            ResetForm();
        });
    }

    // ===== Danh sách =====

    private void LoadSuppliers(int? selectId = null)
    {
        var suppliers = _supplierService.GetAll(SearchBox.Text);
        SupplierGrid.ItemsSource = suppliers;

        if (selectId is not null)
        {
            SupplierGrid.SelectedItem = suppliers.FirstOrDefault(s => s.Id == selectId);
        }
    }

    private void SearchButton_Click(object sender, RoutedEventArgs e) => Run(() => LoadSuppliers());

    private void SearchBox_KeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.Enter)
        {
            Run(() => LoadSuppliers());
        }
    }

    private void SupplierGrid_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (SupplierGrid.SelectedItem is SupplierItem supplier)
        {
            FillForm(supplier);
        }
    }

    // ===== Form =====

    private void ResetForm()
    {
        _selected = null;
        SupplierGrid.SelectedItem = null;

        FormTitle.Text = "Thêm nhà cung cấp mới";
        CodeBox.Text = string.Empty;
        NameBox.Text = string.Empty;
        PhoneBox.Text = string.Empty;
        EmailBox.Text = string.Empty;
        AddressBox.Text = string.Empty;
        DeleteButton.IsEnabled = false;
    }

    private void FillForm(SupplierItem supplier)
    {
        _selected = supplier;

        FormTitle.Text = $"Sửa nhà cung cấp: {supplier.Code}";
        CodeBox.Text = supplier.Code;
        NameBox.Text = supplier.Name;
        PhoneBox.Text = supplier.Phone ?? string.Empty;
        EmailBox.Text = supplier.Email ?? string.Empty;
        AddressBox.Text = supplier.Address ?? string.Empty;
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
                ? _supplierService.Create(CodeBox.Text, NameBox.Text, PhoneBox.Text, EmailBox.Text, AddressBox.Text)
                : _supplierService.Update(editingId.Value, CodeBox.Text, NameBox.Text, PhoneBox.Text, EmailBox.Text, AddressBox.Text);

            ShowMessage(result);
            if (!result.Success)
            {
                return;
            }

            if (editingId is null)
            {
                LoadSuppliers();
                ResetForm();
            }
            else
            {
                LoadSuppliers(editingId);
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
            $"Bạn có chắc muốn xóa nhà cung cấp '{target.Code} – {target.Name}'?",
            "Xác nhận",
            MessageBoxButton.YesNo,
            MessageBoxImage.Question);

        if (confirm != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _supplierService.Delete(target.Id);
            ShowMessage(result);

            if (result.Success)
            {
                LoadSuppliers();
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
