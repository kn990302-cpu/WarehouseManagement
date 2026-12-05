using System.Globalization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using MaterialDesignThemes.Wpf;
using WarehouseManagement.BLL.Services;

namespace WarehouseManagement.UI.Views.Catalog;

// Người phụ trách: Võ Văn Thuận
// Cửa sổ chọn hàng DÙNG CHUNG cho Nhập kho (Đức) và Xuất kho (Thành).
//
// Cách dùng:
//   var picker = new ProductPickerWindow(PickerMode.Import) { Owner = Window.GetWindow(this) };
//   if (picker.ShowDialog() == true && picker.Result is { } picked) { ... picked.Product, picked.Quantity, picked.UnitPrice ... }

/// <summary>Cửa sổ chọn hàng đang được dùng cho nghiệp vụ nào.</summary>
public enum PickerMode
{
    /// <summary>Nhập kho: gợi ý giá nhập, không giới hạn số lượng.</summary>
    Import,

    /// <summary>Xuất kho: gợi ý giá xuất, không cho chọn quá số tồn hiện tại.</summary>
    Export,
}

/// <summary>Kết quả người dùng chọn.</summary>
public sealed record PickedProduct(ProductPickItem Product, int Quantity, decimal UnitPrice);

public class ProductPickerWindow : Window
{
    private readonly PickerMode _mode;
    private readonly List<ProductPickItem> _allProducts;
    private readonly TextBox _searchBox = new();
    private readonly ListBox _productList = new() { DisplayMemberPath = nameof(ProductPickItem.Display), Height = 240 };
    private readonly TextBox _quantityBox = new() { Text = "1" };
    private readonly TextBox _priceBox = new();
    private readonly TextBlock _messageText = new() { Foreground = Brushes.Firebrick, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 8, 0, 0) };

    /// <summary>Mặt hàng, số lượng, đơn giá đã chọn (null nếu bấm Hủy).</summary>
    public PickedProduct? Result { get; private set; }

    public ProductPickerWindow(PickerMode mode)
    {
        _mode = mode;

        Title = mode == PickerMode.Import ? "Chọn hàng nhập kho" : "Chọn hàng xuất kho";
        Width = 560;
        SizeToContent = SizeToContent.Height;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;

        // Lớp giao diện chỉ gọi service, không đọc database trực tiếp
        _allProducts = new ProductService().GetActiveForPicker();

        HintAssist.SetHint(_searchBox, "Tìm theo mã hoặc tên hàng");
        HintAssist.SetHint(_quantityBox, "Số lượng");
        HintAssist.SetHint(_priceBox, mode == PickerMode.Import ? "Đơn giá nhập" : "Đơn giá xuất");

        var okButton = new Button { Content = "THÊM VÀO PHIẾU", Margin = new Thickness(0, 0, 4, 0), IsDefault = true };
        var cancelButton = new Button { Content = "HỦY", Margin = new Thickness(4, 0, 0, 0), IsCancel = true };
        cancelButton.SetResourceReference(StyleProperty, "MaterialDesignOutlinedButton");

        var buttons = new UniformGrid { Columns = 2, Margin = new Thickness(0, 16, 0, 0) };
        buttons.Children.Add(okButton);
        buttons.Children.Add(cancelButton);

        var panel = new StackPanel { Margin = new Thickness(20) };
        panel.Children.Add(_searchBox);
        panel.Children.Add(new TextBlock { Text = "Hàng đang kinh doanh", Margin = new Thickness(0, 12, 0, 4), Opacity = 0.7 });
        panel.Children.Add(_productList);
        panel.Children.Add(new Border { Height = 8 });
        panel.Children.Add(_quantityBox);
        panel.Children.Add(new Border { Height = 8 });
        panel.Children.Add(_priceBox);
        panel.Children.Add(_messageText);
        panel.Children.Add(buttons);
        Content = panel;

        _productList.ItemsSource = _allProducts;
        _searchBox.TextChanged += (_, _) => Filter();
        _productList.SelectionChanged += (_, _) => FillDefaultPrice();
        _productList.MouseDoubleClick += (_, _) => _quantityBox.Focus();
        okButton.Click += (_, _) => Accept();

        if (_allProducts.Count == 0)
        {
            _messageText.Text = "Chưa có mặt hàng nào đang kinh doanh. Hãy thêm hàng ở màn hình Hàng hóa trước.";
        }

        Loaded += (_, _) => _searchBox.Focus();
    }

    private void Filter()
    {
        var k = _searchBox.Text.Trim();
        _productList.ItemsSource = k.Length == 0
            ? _allProducts
            : _allProducts.Where(p =>
                p.Code.Contains(k, StringComparison.OrdinalIgnoreCase) ||
                p.Name.Contains(k, StringComparison.OrdinalIgnoreCase)).ToList();
    }

    /// <summary>Gợi ý đơn giá theo giá đang lưu của mặt hàng; người dùng có thể sửa.</summary>
    private void FillDefaultPrice()
    {
        if (_productList.SelectedItem is not ProductPickItem p)
        {
            return;
        }

        var price = _mode == PickerMode.Import ? p.ImportPrice : p.ExportPrice;
        _priceBox.Text = price.ToString("0.##", CultureInfo.CurrentCulture);
        _messageText.Text = _mode == PickerMode.Export && p.Stock == 0
            ? $"{p.Code} đang hết hàng (tồn 0), không xuất được."
            : string.Empty;
    }

    private void Accept()
    {
        if (_productList.SelectedItem is not ProductPickItem p)
        {
            _messageText.Text = "Vui lòng chọn một mặt hàng.";
            return;
        }

        if (!int.TryParse(_quantityBox.Text.Trim(), out var quantity) || quantity <= 0)
        {
            _messageText.Text = "Số lượng phải là số nguyên lớn hơn 0.";
            return;
        }

        // Kiểm tra sơ bộ ở giao diện; lúc xác nhận phiếu xuất, BLL vẫn phải kiểm tra lại tồn.
        if (_mode == PickerMode.Export && quantity > p.Stock)
        {
            _messageText.Text = $"Số lượng xuất vượt tồn hiện tại của {p.Code} ({p.Stock} {p.UnitName}).";
            return;
        }

        if (!decimal.TryParse(_priceBox.Text.Trim(), NumberStyles.Number, CultureInfo.CurrentCulture, out var price) || price < 0)
        {
            _messageText.Text = "Đơn giá phải là số không âm.";
            return;
        }

        Result = new PickedProduct(p, quantity, price);
        DialogResult = true;
    }
}
