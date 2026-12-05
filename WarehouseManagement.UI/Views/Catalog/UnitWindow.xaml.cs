using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.UI.Views.Catalog;

// Người phụ trách: Võ Văn Thuận
// Thêm / sửa / xóa đơn vị tính. Giao diện chỉ gọi UnitService.
public partial class UnitWindow : Window
{
    private readonly UnitService _unitService = new();

    /// <summary>Đơn vị tính đang được chọn để sửa. null = đang thêm mới.</summary>
    private Unit? _selected;

    public UnitWindow()
    {
        InitializeComponent();
    }

    private void Window_Loaded(object sender, RoutedEventArgs e) => Run(() => LoadUnits());

    private void LoadUnits(int? selectId = null)
    {
        var units = _unitService.GetAll();
        UnitGrid.ItemsSource = units;
        UnitGrid.SelectedItem = selectId is null ? null : units.FirstOrDefault(u => u.Id == selectId);

        if (UnitGrid.SelectedItem is null)
        {
            ResetForm();
        }
    }

    private void UnitGrid_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (UnitGrid.SelectedItem is not Unit unit)
        {
            return;
        }

        _selected = unit;
        FormTitle.Text = $"Sửa đơn vị tính: {unit.Name}";
        NameBox.Text = unit.Name;
        DeleteButton.IsEnabled = true;
    }

    private void ResetForm()
    {
        _selected = null;
        UnitGrid.SelectedItem = null;
        FormTitle.Text = "Thêm đơn vị tính mới";
        NameBox.Text = string.Empty;
        DeleteButton.IsEnabled = false;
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
                ? _unitService.Create(NameBox.Text)
                : _unitService.Update(editingId.Value, NameBox.Text);

            ShowMessage(result);
            if (result.Success)
            {
                LoadUnits(editingId);
            }
        });
    }

    private void DeleteButton_Click(object sender, RoutedEventArgs e)
    {
        if (_selected is not { } target)
        {
            return;
        }

        if (MessageBox.Show($"Xóa đơn vị tính '{target.Name}'?", "Xác nhận",
                MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _unitService.Delete(target.Id);
            ShowMessage(result);
            if (result.Success)
            {
                LoadUnits();
            }
        });
    }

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
