using System.Globalization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;
using MaterialDesignThemes.Wpf;
using WarehouseManagement.BLL.Services;

namespace WarehouseManagement.UI.Views.Inbound;

// Người phụ trách: Vương Quốc Đức
// Cửa sổ chọn hàng cho phiếu nhập: tìm hàng, nhập số lượng và đơn giá.
// Ghi chú: theo phân công, Thuận làm Pop-up chọn hàng dùng chung (Catalog). Khi có bản dùng chung thì thay cửa sổ này.
public class ProductPickerWindow : Window
{
    private readonly List<ProductPickItem> _allProducts;
    private readonly TextBox _searchBox = new();
    private readonly ListBox _productList = new() { DisplayMemberPath = nameof(ProductPickItem.Display), Height = 220 };
    private readonly TextBox _quantityBox = new() { Text = "1" };
    private readonly TextBox _priceBox = new();
    private readonly TextBlock _messageText = new() { Foreground = Brushes.Firebrick, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 8, 0, 0) };

    /// <summary>Dòng hàng người dùng đã chọn (null nếu bấm Hủy).</summary>
    public ImportLineItem? SelectedLine { get; private set; }

    public ProductPickerWindow(ImportService importService)
    {
        Title = "Chọn hàng nhập kho";
        Width = 520;
        SizeToContent = SizeToContent.Height;
        ResizeMode = ResizeMode.NoResize;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;

        _allProducts = importService.GetActiveProducts();

        HintAssist.SetHint(_searchBox, "Tìm theo mã hoặc tên hàng");
        HintAssist.SetHint(_quantityBox, "Số lượng");
        HintAssist.SetHint(_priceBox, "Đơn giá nhập");

        var okButton = new Button { Content = "THÊM VÀO PHIẾU", Margin = new Thickness(0, 0, 4, 0) };
        var cancelButton = new Button { Content = "HỦY", Margin = new Thickness(4, 0, 0, 0), IsCancel = true };
        cancelButton.SetResourceReference(StyleProperty, "MaterialDesignOutlinedButton");

        var buttons = new UniformGrid { Columns = 2, Margin = new Thickness(0, 16, 0, 0) };
        buttons.Children.Add(okButton);
        buttons.Children.Add(cancelButton);

        var panel = new StackPanel { Margin = new Thickness(20) };
        panel.Children.Add(_searchBox);
        panel.Children.Add(new TextBlock { Text = "Hàng đang kinh doanh", Margin = new Thickness(0, 12, 0, 4), Opacity = 0.7 });
        panel.Children.Add(_productList);
        panel.Children.Add(Spacer());
        panel.Children.Add(_quantityBox);
        panel.Children.Add(Spacer());
        panel.Children.Add(_priceBox);
        panel.Children.Add(_messageText);
        panel.Children.Add(buttons);
        Content = panel;

        _productList.ItemsSource = _allProducts;
        _searchBox.TextChanged += (_, _) => Filter();
        _productList.SelectionChanged += (_, _) => FillDefaultPrice();
        okButton.Click += (_, _) => Accept();

        if (_allProducts.Count == 0)
        {
            _messageText.Text = "Chưa có mặt hàng nào đang kinh doanh. Hãy thêm hàng ở màn hình Hàng hóa trước.";
        }
    }

    private static FrameworkElement Spacer() => new Border { Height = 8 };

    private void Filter()
    {
        var k = _searchBox.Text.Trim();
        _productList.ItemsSource = k.Length == 0
            ? _allProducts
            : _allProducts.Where(p =>
                p.Code.Contains(k, StringComparison.OrdinalIgnoreCase) ||
                p.Name.Contains(k, StringComparison.OrdinalIgnoreCase)).ToList();
    }

    /// <summary>Gợi ý đơn giá = giá nhập đang lưu của mặt hàng; người dùng có thể sửa.</summary>
    private void FillDefaultPrice()
    {
        if (_productList.SelectedItem is ProductPickItem p)
        {
            _priceBox.Text = p.ImportPrice.ToString("0.##", CultureInfo.CurrentCulture);
        }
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

        if (!decimal.TryParse(_priceBox.Text.Trim(), NumberStyles.Number, CultureInfo.CurrentCulture, out var price) || price < 0)
        {
            _messageText.Text = "Đơn giá phải là số không âm.";
            return;
        }

        SelectedLine = new ImportLineItem(p.Id, p.Code, p.Name, p.UnitName, quantity, price);
        DialogResult = true;
    }
}
