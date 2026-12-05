using System;
using System.Globalization;
using System.Windows;

using WarehouseManagement.BLL.DTOs;
using WarehouseManagement.BLL.Services;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.UI.Views.Catalog;

// Người phụ trách: Võ Văn Thuận
public partial class AddProductWindow : Window
{
    private readonly ProductService _productService = new();
    private readonly CategoryService _categoryService = new();
    private readonly UnitService _unitService = new();

    // null: thêm mới
    // Có giá trị: chỉnh sửa
    private Product? _editingProduct;

    // ==========================================
    // 1. CONSTRUCTOR THÊM SẢN PHẨM
    // ==========================================

    public AddProductWindow()
    {
        InitializeComponent();

        LoadCategories();
        LoadUnits();
    }

    // ==========================================
    // 2. CONSTRUCTOR CHỈNH SỬA SẢN PHẨM
    // ==========================================

    public AddProductWindow(Product product) : this()
    {
        if (product == null)
            throw new ArgumentNullException(nameof(product));

        _editingProduct = product;

        Title = "Chỉnh sửa sản phẩm";
        txtTitle.Text = "CHỈNH SỬA SẢN PHẨM";

        // Hiển thị dữ liệu hiện tại
        txtCode.Text = product.Code;
        txtName.Text = product.Name;

        cboCategory.SelectedValue = product.CategoryId;
        cboUnit.SelectedValue = product.UnitId;

        txtImportPrice.Text = product.ImportPrice.ToString(
            "0.##",
            CultureInfo.CurrentCulture);

        txtExportPrice.Text = product.ExportPrice.ToString(
            "0.##",
            CultureInfo.CurrentCulture);

        txtMinQuantity.Text = product.MinQuantity.ToString();

        // Không cho thay đổi mã sản phẩm
        txtCode.IsReadOnly = true;
    }

    // ==========================================
    // 3. TẢI DANH MỤC
    // ==========================================

    private void LoadCategories()
    {
        try
        {
            cboCategory.ItemsSource =
                _categoryService.GetAll();

            cboCategory.DisplayMemberPath = "Name";
            cboCategory.SelectedValuePath = "Id";

            if (cboCategory.Items.Count > 0)
                cboCategory.SelectedIndex = 0;
            else
                ShowWarning("Chưa có loại hàng nào. Hãy bấm nút \"Loại hàng\" ở màn hình Hàng hóa để thêm trước.");
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Không thể tải danh sách danh mục.\n\n" + FriendlyError(ex),
                "Lỗi",
                MessageBoxButton.OK,
                MessageBoxImage.Error);
        }
    }

    // ==========================================
    // 4. TẢI ĐƠN VỊ TÍNH
    // ==========================================

    private void LoadUnits()
    {
        try
        {
            cboUnit.ItemsSource =
                _unitService.GetAll();

            cboUnit.DisplayMemberPath = "Name";
            cboUnit.SelectedValuePath = "Id";

            if (cboUnit.Items.Count > 0)
                cboUnit.SelectedIndex = 0;
            else
                ShowWarning("Chưa có đơn vị tính nào. Hãy bấm nút \"Đơn vị tính\" ở màn hình Hàng hóa để thêm trước.");
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Không thể tải danh sách đơn vị tính.\n\n" + FriendlyError(ex),
                "Lỗi",
                MessageBoxButton.OK,
                MessageBoxImage.Error);
        }
    }

    // ==========================================
    // 5. CHUYỂN ĐỔI SỐ THẬP PHÂN
    // ==========================================

    private bool TryParsePrice(string input, out decimal value)
    {
        return decimal.TryParse(
                   input.Trim(),
                   NumberStyles.Number,
                   CultureInfo.CurrentCulture,
                   out value)
               ||
               decimal.TryParse(
                   input.Trim(),
                   NumberStyles.Number,
                   CultureInfo.InvariantCulture,
                   out value);
    }

    // ==========================================
    // 6. KIỂM TRA DỮ LIỆU
    // ==========================================

    private bool ValidateInput(
        out int categoryId,
        out int unitId,
        out decimal importPrice,
        out decimal exportPrice,
        out int minQuantity)
    {
        categoryId = 0;
        unitId = 0;
        importPrice = 0;
        exportPrice = 0;
        minQuantity = 0;

        string code = txtCode.Text.Trim();
        string name = txtName.Text.Trim();

        if (string.IsNullOrWhiteSpace(code))
        {
            ShowWarning("Vui lòng nhập mã sản phẩm.");
            txtCode.Focus();
            return false;
        }

        if (string.IsNullOrWhiteSpace(name))
        {
            ShowWarning("Vui lòng nhập tên sản phẩm.");
            txtName.Focus();
            return false;
        }

        if (code.Length > 30)
        {
            ShowWarning("Mã sản phẩm không được vượt quá 30 ký tự.");
            txtCode.Focus();
            return false;
        }

        if (name.Length > 200)
        {
            ShowWarning("Tên sản phẩm không được vượt quá 200 ký tự.");
            txtName.Focus();
            return false;
        }

        if (cboCategory.SelectedValue == null ||
            !int.TryParse(
                cboCategory.SelectedValue.ToString(),
                out categoryId))
        {
            ShowWarning("Vui lòng chọn danh mục.");
            cboCategory.Focus();
            return false;
        }

        if (cboUnit.SelectedValue == null ||
            !int.TryParse(
                cboUnit.SelectedValue.ToString(),
                out unitId))
        {
            ShowWarning("Vui lòng chọn đơn vị tính.");
            cboUnit.Focus();
            return false;
        }

        if (!TryParsePrice(txtImportPrice.Text, out importPrice)
            || importPrice < 0)
        {
            ShowWarning("Giá nhập không hợp lệ.");
            txtImportPrice.Focus();
            return false;
        }

        if (!TryParsePrice(txtExportPrice.Text, out exportPrice)
            || exportPrice < 0)
        {
            ShowWarning("Giá xuất không hợp lệ.");
            txtExportPrice.Focus();
            return false;
        }

        if (!int.TryParse(
                txtMinQuantity.Text.Trim(),
                out minQuantity)
            || minQuantity < 0)
        {
            ShowWarning(
                "Định mức tồn kho phải là số nguyên không âm.");

            txtMinQuantity.Focus();
            return false;
        }

        return true;
    }

    /// <summary>Không hiện nguyên văn lỗi kỹ thuật (lỗi SQL tiếng Anh) cho người dùng.</summary>
    private static string FriendlyError(Exception ex) =>
        ex is UnauthorizedAccessException
            ? ex.Message
            : "Không kết nối được database hoặc có lỗi khi xử lý. Vui lòng thử lại.";

    private void ShowWarning(string message)
    {
        MessageBox.Show(
            message,
            "Kiểm tra dữ liệu",
            MessageBoxButton.OK,
            MessageBoxImage.Warning);
    }

    // ==========================================
    // 7. LƯU SẢN PHẨM
    // ==========================================

    private void BtnSave_Click(object sender, RoutedEventArgs e)
    {
        if (!ValidateInput(
                out int categoryId,
                out int unitId,
                out decimal importPrice,
                out decimal exportPrice,
                out int minQuantity))
        {
            return;
        }

        try
        {
            string code = txtCode.Text.Trim();
            string name = txtName.Text.Trim();

            // ----------------------------------
            // TRƯỜNG HỢP 1: THÊM MỚI
            // ----------------------------------

            if (_editingProduct == null)
            {
                var request = new CreateProductRequest(
                    code,
                    name,
                    categoryId,
                    unitId,
                    importPrice,
                    exportPrice,
                    minQuantity);

                var result = _productService.Create(request);

                if (!result.Success)
                {
                    MessageBox.Show(
                        result.Message,
                        "Không thể thêm sản phẩm",
                        MessageBoxButton.OK,
                        MessageBoxImage.Warning);

                    return;
                }

                MessageBox.Show(
                    result.Message,
                    "Thêm sản phẩm thành công",
                    MessageBoxButton.OK,
                    MessageBoxImage.Information);

                DialogResult = true;
                return;
            }

            // ----------------------------------
            // TRƯỜNG HỢP 2: CHỈNH SỬA
            // ----------------------------------

            if (_editingProduct.RowVersion == null ||
                _editingProduct.RowVersion.Length == 0)
            {
                ShowWarning(
                    "Không tìm thấy RowVersion của sản phẩm. "
                    + "Vui lòng tải lại sản phẩm trước khi chỉnh sửa.");

                return;
            }

            var updateRequest = new UpdateProductRequest(
                code,
                name,
                categoryId,
                unitId,
                importPrice,
                exportPrice,
                minQuantity,
                _editingProduct.RowVersion);

            var updateResult = _productService.Update(
                _editingProduct.Id,
                updateRequest);

            if (!updateResult.Success)
            {
                MessageBox.Show(
                    updateResult.Message,
                    "Không thể cập nhật sản phẩm",
                    MessageBoxButton.OK,
                    MessageBoxImage.Warning);

                return;
            }

            MessageBox.Show(
                updateResult.Message,
                "Cập nhật sản phẩm thành công",
                MessageBoxButton.OK,
                MessageBoxImage.Information);

            DialogResult = true;
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Đã xảy ra lỗi khi lưu sản phẩm.\n\n" + FriendlyError(ex),
                "Lỗi",
                MessageBoxButton.OK,
                MessageBoxImage.Error);
        }
    }
}
