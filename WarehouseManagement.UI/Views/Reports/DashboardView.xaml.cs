using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using WarehouseManagement.BLL.Services;

namespace WarehouseManagement.UI.Views.Reports;

// Người phụ trách: Trần Thái Anh
// Giao diện chỉ gọi ReportService, không truy cập database trực tiếp (quy tắc 3 lớp).
public partial class DashboardView : UserControl
{
    private readonly ReportService _reportService = new();

    public DashboardView()
    {
        InitializeComponent();
    }

    private void UserControl_Loaded(object sender, RoutedEventArgs e) => LoadData();

    private void ReloadButton_Click(object sender, RoutedEventArgs e) => LoadData();

    private void LoadData()
    {
        try
        {
            var summary = _reportService.GetDashboard();

            ProductCountText.Text = summary.ActiveProductCount.ToString("N0");
            TotalStockText.Text = summary.TotalStock.ToString("N0");
            LowStockCountText.Text = summary.LowStockCount.ToString("N0");
            ImportCountText.Text = summary.ImportCountThisMonth.ToString("N0");
            ImportAmountText.Text = $"Tổng tiền: {summary.ImportAmountThisMonth:N0}";
            ExportCountText.Text = summary.ExportCountThisMonth.ToString("N0");
            OpenStocktakeText.Text = summary.OpenStocktakeCount.ToString("N0");

            LowStockGrid.ItemsSource = _reportService.GetLowStock();
            MessageText.Text = $"Cập nhật lúc {DateTime.Now:HH:mm:ss}";
            MessageText.Foreground = Brushes.Gray;
        }
        catch (UnauthorizedAccessException ex)
        {
            ShowError(ex.Message);
        }
        catch (Exception)
        {
            ShowError("Không kết nối được database hoặc có lỗi khi xử lý. Vui lòng thử lại.");
        }
    }

    private void ShowError(string message)
    {
        MessageText.Text = message;
        MessageText.Foreground = Brushes.Firebrick;
    }
}
