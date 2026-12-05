using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using Microsoft.Win32;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;

namespace WarehouseManagement.UI.Views.Reports;

// Người phụ trách: Trần Thái Anh
// Giao diện chỉ gọi ReportService, không truy cập database trực tiếp (quy tắc 3 lớp).
public partial class ReportView : UserControl
{
    private readonly ReportService _reportService = new();

    /// <summary>Kết quả đang hiển thị, kèm kỳ báo cáo, để xuất Excel đúng cái người dùng đang xem.</summary>
    private List<StockReportRow> _rows = new();
    private DateTime _shownFrom;
    private DateTime _shownTo;

    public ReportView()
    {
        InitializeComponent();
    }

    private void UserControl_Loaded(object sender, RoutedEventArgs e)
    {
        // Mặc định: từ đầu tháng đến hôm nay
        FromDatePicker.SelectedDate = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);
        ToDatePicker.SelectedDate = DateTime.Today;
        LoadReport();
    }

    private void ViewButton_Click(object sender, RoutedEventArgs e) => LoadReport();

    private void KeywordBox_KeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.Enter)
        {
            LoadReport();
        }
    }

    private void LoadReport()
    {
        if (FromDatePicker.SelectedDate is not DateTime from || ToDatePicker.SelectedDate is not DateTime to)
        {
            ShowMessage(ServiceResult.Fail("Vui lòng chọn đủ \"Từ ngày\" và \"Đến ngày\"."));
            return;
        }

        if (from.Date > to.Date)
        {
            ShowMessage(ServiceResult.Fail("\"Từ ngày\" không được sau \"Đến ngày\"."));
            return;
        }

        Run(() =>
        {
            _rows = _reportService.GetStockReport(from, to, KeywordBox.Text);
            _shownFrom = from;
            _shownTo = to;
            ReportGrid.ItemsSource = _rows;

            TotalText.Text =
                $"{_rows.Count} mặt hàng  ·  Tồn đầu: {_rows.Sum(r => r.Opening):N0}  ·  Nhập: {_rows.Sum(r => r.Imported):N0}" +
                $"  ·  Xuất: {_rows.Sum(r => r.Exported):N0}  ·  Điều chỉnh: {_rows.Sum(r => r.Adjusted):N0}  ·  Tồn cuối: {_rows.Sum(r => r.Closing):N0}";
            ShowMessage(ServiceResult.Ok($"Kỳ báo cáo: {from:dd/MM/yyyy} – {to:dd/MM/yyyy}"));
        });
    }

    private void ExportButton_Click(object sender, RoutedEventArgs e)
    {
        if (_rows.Count == 0)
        {
            ShowMessage(ServiceResult.Fail("Chưa có dữ liệu để xuất. Hãy bấm Xem báo cáo trước."));
            return;
        }

        var dialog = new SaveFileDialog
        {
            Filter = "Excel (*.xlsx)|*.xlsx",
            FileName = $"NhapXuatTon_{_shownFrom:yyyyMMdd}_{_shownTo:yyyyMMdd}.xlsx",
        };

        if (dialog.ShowDialog() != true)
        {
            return;
        }

        Run(() => ShowMessage(_reportService.ExportStockReportToExcel(_rows, _shownFrom, _shownTo, dialog.FileName)));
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
