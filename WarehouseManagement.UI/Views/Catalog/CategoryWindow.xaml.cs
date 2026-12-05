using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.UI.Views.Catalog;

// Người phụ trách: Võ Văn Thuận
// Thêm / sửa / xóa loại hàng. Giao diện chỉ gọi CategoryService.
public partial class CategoryWindow : Window
{
    private readonly CategoryService _categoryService = new();

    /// <summary>Loại hàng đang được chọn để sửa. null = đang thêm mới.</summary>
    private Category? _selected;

    public CategoryWindow()
    {
        InitializeComponent();
    }

    private void Window_Loaded(object sender, RoutedEventArgs e) => Run(() => LoadCategories());

    private void LoadCategories(int? selectId = null)
    {
        var categories = _categoryService.GetAll();
        CategoryGrid.ItemsSource = categories;
        CategoryGrid.SelectedItem = selectId is null ? null : categories.FirstOrDefault(c => c.Id == selectId);

        if (CategoryGrid.SelectedItem is null)
        {
            ResetForm();
        }
    }

    private void CategoryGrid_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (CategoryGrid.SelectedItem is not Category category)
        {
            return;
        }

        _selected = category;
        FormTitle.Text = $"Sửa loại hàng: {category.Code}";
        CodeBox.Text = category.Code;
        NameBox.Text = category.Name;
        DescriptionBox.Text = category.Description ?? string.Empty;
        DeleteButton.IsEnabled = true;
    }

    private void ResetForm()
    {
        _selected = null;
        CategoryGrid.SelectedItem = null;
        FormTitle.Text = "Thêm loại hàng mới";
        CodeBox.Text = string.Empty;
        NameBox.Text = string.Empty;
        DescriptionBox.Text = string.Empty;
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
                ? _categoryService.Create(CodeBox.Text, NameBox.Text, DescriptionBox.Text)
                : _categoryService.Update(editingId.Value, CodeBox.Text, NameBox.Text, DescriptionBox.Text);

            ShowMessage(result);
            if (result.Success)
            {
                LoadCategories(editingId);
            }
        });
    }

    private void DeleteButton_Click(object sender, RoutedEventArgs e)
    {
        if (_selected is not { } target)
        {
            return;
        }

        if (MessageBox.Show($"Xóa loại hàng '{target.Code} – {target.Name}'?", "Xác nhận",
                MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _categoryService.Delete(target.Id);
            ShowMessage(result);
            if (result.Success)
            {
                LoadCategories();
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
