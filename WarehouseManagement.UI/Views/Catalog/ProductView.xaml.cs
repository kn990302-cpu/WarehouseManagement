using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;

using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.UI.Views.Catalog;

// Người phụ trách: Võ Văn Thuận
public partial class ProductView : UserControl
{
    /// <summary>Một lựa chọn trong ô lọc danh mục. Id = null nghĩa là "Tất cả".</summary>
    private sealed record CategoryFilterItem(int? Id, string Name);

    private readonly ProductService _productService = new();
    private readonly CategoryService _categoryService = new();

    private List<Product> _allProducts = new();

    public ProductView()
    {
        InitializeComponent();

        // Đăng ký sự kiện
        btnSearch.Click += BtnSearch_Click;
        btnAdd.Click += BtnAdd_Click;
        btnEdit.Click += BtnEdit_Click;
        btnToggleActive.Click += BtnToggleActive_Click;
        btnCategories.Click += BtnCategories_Click;
        btnUnits.Click += BtnUnits_Click;

        txtSearch.KeyDown += TxtSearch_KeyDown;
        cboCategoryFilter.SelectionChanged += CboCategoryFilter_SelectionChanged;
        dgvProducts.SelectionChanged += DgvProducts_SelectionChanged;

        Loaded += ProductView_Loaded;
    }

    // ==========================================
    // 1. KHỞI TẠO MÀN HÌNH
    // ==========================================

    private void ProductView_Loaded(object sender, RoutedEventArgs e)
    {
        LoadCategories();
        LoadProducts();
        UpdateToggleButton();
    }

    // ==========================================
    // 2. TẢI DANH MỤC (có lựa chọn "Tất cả" để bỏ lọc)
    // ==========================================

    private void LoadCategories()
    {
        try
        {
            var selected = cboCategoryFilter.SelectedValue as int?;

            var items = new List<CategoryFilterItem> { new(null, "Tất cả danh mục") };
            items.AddRange(_categoryService.GetAll().Select(c => new CategoryFilterItem(c.Id, c.Name)));

            cboCategoryFilter.ItemsSource = items;
            cboCategoryFilter.DisplayMemberPath = nameof(CategoryFilterItem.Name);
            cboCategoryFilter.SelectedValuePath = nameof(CategoryFilterItem.Id);

            // Giữ lựa chọn cũ nếu danh mục đó còn, không thì về "Tất cả"
            var keep = items.FirstOrDefault(i => i.Id == selected) ?? items[0];
            cboCategoryFilter.SelectedItem = keep;
        }
        catch (Exception ex)
        {
            ShowError(ex, "Không thể tải danh sách danh mục.");
        }
    }

    // ==========================================
    // 3. TẢI DANH SÁCH SẢN PHẨM
    // ==========================================

    private void LoadProducts()
    {
        try
        {
            _allProducts = _productService.GetAll();

            UpdateStatistics();
            ApplyFilters();
        }
        catch (Exception ex)
        {
            ShowError(ex, "Không thể tải danh sách sản phẩm.");
        }
    }

    // ==========================================
    // 4. CẬP NHẬT THỐNG KÊ
    // ==========================================

    private void UpdateStatistics()
    {
        txtTotalProducts.Text = _allProducts.Count.ToString();
        txtActiveProducts.Text = _allProducts.Count(p => p.IsActive).ToString();
        txtInactiveProducts.Text = _allProducts.Count(p => !p.IsActive).ToString();
    }

    // ==========================================
    // 5. TÌM KIẾM VÀ LỌC SẢN PHẨM
    // ==========================================

    private void BtnSearch_Click(object sender, RoutedEventArgs e)
    {
        ApplyFilters();
    }

    private void TxtSearch_KeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.Enter)
        {
            ApplyFilters();
        }
    }

    private void CboCategoryFilter_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (IsLoaded)
        {
            ApplyFilters();
        }
    }

    private void ApplyFilters()
    {
        string keyword = txtSearch.Text?.Trim() ?? "";

        IEnumerable<Product> results = _allProducts;

        // Tìm theo mã hoặc tên sản phẩm
        if (!string.IsNullOrWhiteSpace(keyword))
        {
            results = results.Where(p =>
                p.Code.Contains(keyword, StringComparison.OrdinalIgnoreCase) ||
                p.Name.Contains(keyword, StringComparison.OrdinalIgnoreCase));
        }

        // Lọc theo danh mục ("Tất cả" có Id = null nên không lọc)
        if (cboCategoryFilter.SelectedValue is int categoryId)
        {
            results = results.Where(p => p.CategoryId == categoryId);
        }

        dgvProducts.ItemsSource = results.ToList();
        UpdateToggleButton();
    }

    // ==========================================
    // 6. THÊM SẢN PHẨM
    // ==========================================

    private void BtnAdd_Click(object sender, RoutedEventArgs e)
    {
        try
        {
            var window = new AddProductWindow { Owner = Window.GetWindow(this) };

            if (window.ShowDialog() == true)
            {
                LoadProducts();
                ShowMessage(ServiceResult.Ok("Đã thêm sản phẩm."));
            }
        }
        catch (Exception ex)
        {
            ShowError(ex, "Không thể mở cửa sổ thêm sản phẩm.");
        }
    }

    // ==========================================
    // 7. CHỈNH SỬA SẢN PHẨM
    // ==========================================

    private void BtnEdit_Click(object sender, RoutedEventArgs e)
    {
        if (dgvProducts.SelectedItem is not Product selectedProduct)
        {
            ShowMessage(ServiceResult.Fail("Vui lòng chọn sản phẩm cần sửa."));
            return;
        }

        try
        {
            var window = new AddProductWindow(selectedProduct) { Owner = Window.GetWindow(this) };

            if (window.ShowDialog() == true)
            {
                LoadProducts();
                ShowMessage(ServiceResult.Ok($"Đã cập nhật sản phẩm {selectedProduct.Code}."));
            }
        }
        catch (Exception ex)
        {
            ShowError(ex, "Không thể mở cửa sổ chỉnh sửa sản phẩm.");
        }
    }

    // ==========================================
    // 8. NGỪNG KINH DOANH / KÍCH HOẠT LẠI
    // ==========================================

    private void DgvProducts_SelectionChanged(object sender, SelectionChangedEventArgs e) => UpdateToggleButton();

    /// <summary>Nút đổi chữ và màu theo trạng thái của sản phẩm đang chọn.</summary>
    private void UpdateToggleButton()
    {
        if (dgvProducts.SelectedItem is Product { IsActive: false })
        {
            btnToggleActive.Content = "Kích hoạt lại";
            btnToggleActive.Background = new SolidColorBrush(Color.FromRgb(0x16, 0xA3, 0x4A));
        }
        else
        {
            btnToggleActive.Content = "Ngừng kinh doanh";
            btnToggleActive.Background = new SolidColorBrush(Color.FromRgb(0xDC, 0x26, 0x26));
        }

        var hasSelection = dgvProducts.SelectedItem is Product;
        btnEdit.IsEnabled = hasSelection;
        btnToggleActive.IsEnabled = hasSelection;
    }

    private void BtnToggleActive_Click(object sender, RoutedEventArgs e)
    {
        if (dgvProducts.SelectedItem is not Product selectedProduct)
        {
            ShowMessage(ServiceResult.Fail("Vui lòng chọn sản phẩm."));
            return;
        }

        string action = selectedProduct.IsActive ? "ngừng kinh doanh" : "kích hoạt lại";

        var confirm = MessageBox.Show(
            $"Bạn có chắc chắn muốn {action} sản phẩm \"{selectedProduct.Name}\"?",
            "Xác nhận",
            MessageBoxButton.YesNo,
            MessageBoxImage.Question);

        if (confirm != MessageBoxResult.Yes)
            return;

        try
        {
            var result = _productService.SetActive(selectedProduct.Id, !selectedProduct.IsActive);
            ShowMessage(result);

            if (result.Success)
            {
                LoadProducts();
            }
        }
        catch (Exception ex)
        {
            ShowError(ex, "Không thể cập nhật trạng thái sản phẩm.");
        }
    }

    // ==========================================
    // 9. QUẢN LÝ LOẠI HÀNG, ĐƠN VỊ TÍNH
    // ==========================================

    private void BtnCategories_Click(object sender, RoutedEventArgs e)
    {
        try
        {
            new CategoryWindow { Owner = Window.GetWindow(this) }.ShowDialog();

            // Tên loại hàng có thể đã đổi: tải lại ô lọc và danh sách sản phẩm
            LoadCategories();
            LoadProducts();
        }
        catch (Exception ex)
        {
            ShowError(ex, "Không thể mở cửa sổ loại hàng.");
        }
    }

    private void BtnUnits_Click(object sender, RoutedEventArgs e)
    {
        try
        {
            new UnitWindow { Owner = Window.GetWindow(this) }.ShowDialog();
            LoadProducts();
        }
        catch (Exception ex)
        {
            ShowError(ex, "Không thể mở cửa sổ đơn vị tính.");
        }
    }

    // ==========================================
    // 10. THÔNG BÁO
    // ==========================================

    private void ShowMessage(ServiceResult result)
    {
        txtMessage.Text = result.Message;
        txtMessage.Foreground = result.Success ? Brushes.SeaGreen : Brushes.Firebrick;
    }

    /// <summary>Báo lỗi dễ hiểu, không hiện nguyên văn lỗi kỹ thuật của hệ thống.</summary>
    private void ShowError(Exception ex, string action)
    {
        var detail = ex is UnauthorizedAccessException
            ? ex.Message
            : "Không kết nối được database hoặc có lỗi khi xử lý. Vui lòng thử lại.";

        ShowMessage(ServiceResult.Fail($"{action} {detail}"));
    }
}
