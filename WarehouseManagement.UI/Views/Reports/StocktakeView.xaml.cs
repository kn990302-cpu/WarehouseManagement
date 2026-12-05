using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;

namespace WarehouseManagement.UI.Views.Reports;

// Người phụ trách: Trần Thái Anh
// Quy trình: Lập phiếu mới (hệ thống chụp tồn hiện tại) → nhập số đếm thực tế + lý do → Lưu nháp
//            → chọn phiếu → Chốt phiếu (tồn kho = số thực tế). Phiếu đã chốt thì khóa.
// Giao diện chỉ gọi StocktakeService, không truy cập database trực tiếp (quy tắc 3 lớp).
public partial class StocktakeView : UserControl
{
    private enum EditorMode { View, New, Edit }

    private readonly StocktakeService _stocktakeService = new();

    private EditorMode _mode = EditorMode.View;
    private int? _editingId;
    private List<StocktakeLine> _lines = new();

    public StocktakeView()
    {
        InitializeComponent();

        // Thứ tự phải khớp với hàm SelectedStatus()
        StatusFilterBox.ItemsSource = new[] { "Tất cả", "Nháp", "Đã chốt" };
        StatusFilterBox.SelectedIndex = 0;
    }

    private void UserControl_Loaded(object sender, RoutedEventArgs e) => Run(() => LoadStocktakes());

    // ===== Danh sách phiếu =====

    private void LoadStocktakes(int? selectId = null)
    {
        var items = _stocktakeService.GetAll(SelectedStatus());
        StocktakeGrid.ItemsSource = items;
        StocktakeGrid.SelectedItem = selectId is null ? null : items.FirstOrDefault(s => s.Id == selectId);
        UpdateButtons();
    }

    private bool? SelectedStatus() => StatusFilterBox.SelectedIndex switch
    {
        1 => false,
        2 => true,
        _ => null,
    };

    private void StatusFilterBox_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        if (IsLoaded)
        {
            Run(() => LoadStocktakes());
        }
    }

    private void ReloadButton_Click(object sender, RoutedEventArgs e)
    {
        MessageText.Text = string.Empty;
        Run(() => LoadStocktakes());
    }

    private void StocktakeGrid_SelectionChanged(object sender, SelectionChangedEventArgs e)
    {
        UpdateButtons();

        // Đang lập / sửa phiếu thì không thay nội dung khung dưới, tránh mất số liệu chưa lưu
        if (_mode == EditorMode.View && StocktakeGrid.SelectedItem is StocktakeItem item)
        {
            Run(() => ShowLines(item));
        }
    }

    private void UpdateButtons()
    {
        var draftSelected = StocktakeGrid.SelectedItem is StocktakeItem { IsClosed: false };
        var viewing = _mode == EditorMode.View;

        EditButton.IsEnabled = draftSelected && viewing;
        DeleteButton.IsEnabled = draftSelected && viewing;
        CloseButton.IsEnabled = draftSelected && viewing;
    }

    // ===== Các nút thao tác trên phiếu =====

    private void NewButton_Click(object sender, RoutedEventArgs e)
    {
        Run(() =>
        {
            var lines = _stocktakeService.CreateNewSheet();
            if (lines.Count == 0)
            {
                ShowMessage(ServiceResult.Fail("Chưa có mặt hàng nào đang kinh doanh để kiểm kê."));
                return;
            }

            StartEditing(EditorMode.New, null, "Lập phiếu kiểm kê mới (số tồn hệ thống chụp lúc " + DateTime.Now.ToString("HH:mm") + ")", null, lines);
            ShowMessage(ServiceResult.Ok("Nhập số đếm thực tế vào cột Thực tế. Mặc định bằng tồn hệ thống, chỉ cần sửa dòng đếm ra khác."));
        });
    }

    private void EditButton_Click(object sender, RoutedEventArgs e)
    {
        if (StocktakeGrid.SelectedItem is not StocktakeItem { IsClosed: false } item)
        {
            return;
        }

        Run(() => StartEditing(EditorMode.Edit, item.Id, $"Sửa phiếu kiểm kê nháp {item.Code}", item.Note, _stocktakeService.GetLines(item.Id)));
    }

    private void DeleteButton_Click(object sender, RoutedEventArgs e)
    {
        if (StocktakeGrid.SelectedItem is not StocktakeItem { IsClosed: false } item)
        {
            return;
        }

        if (MessageBox.Show($"Xóa phiếu kiểm kê nháp {item.Code}?", "Xác nhận",
                MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _stocktakeService.DeleteDraft(item.Id);
            ShowMessage(result);
            ClearEditor();
            LoadStocktakes();
        });
    }

    private void CloseButton_Click(object sender, RoutedEventArgs e)
    {
        if (StocktakeGrid.SelectedItem is not StocktakeItem { IsClosed: false } item)
        {
            return;
        }

        var message = item.DifferenceCount == 0
            ? $"Chốt phiếu {item.Code}? Phiếu không có chênh lệch nên tồn kho giữ nguyên. Phiếu sẽ bị khóa."
            : $"Chốt phiếu {item.Code}?\nTồn kho của {item.DifferenceCount} mặt hàng sẽ được đặt bằng số đếm thực tế và phiếu bị khóa.";

        if (MessageBox.Show(message, "Chốt phiếu kiểm kê", MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _stocktakeService.Close(item.Id);
            ShowMessage(result);
            LoadStocktakes(item.Id);
        });
    }

    // ===== Khung nội dung phiếu =====

    /// <summary>Xem phiếu (chỉ đọc).</summary>
    private void ShowLines(StocktakeItem item)
    {
        _lines = _stocktakeService.GetLines(item.Id);
        LineGrid.ItemsSource = _lines;
        LineGrid.IsReadOnly = true;
        NoteBox.Text = item.Note ?? string.Empty;
        NoteBox.IsEnabled = false;
        EditorTitle.Text = item.IsClosed
            ? $"Phiếu {item.Code} – đã chốt lúc {item.ClosedAt:dd/MM/yyyy HH:mm} (chỉ xem)"
            : $"Phiếu {item.Code} – nháp (bấm Sửa phiếu nháp để sửa)";
        UpdateSummary();
    }

    private void StartEditing(EditorMode mode, int? id, string title, string? note, List<StocktakeLine> lines)
    {
        _mode = mode;
        _editingId = id;
        _lines = lines;

        LineGrid.ItemsSource = _lines;
        LineGrid.IsReadOnly = false;
        NoteBox.Text = note ?? string.Empty;
        NoteBox.IsEnabled = true;
        EditorTitle.Text = title;
        SaveButton.Content = mode == EditorMode.New ? "LƯU NHÁP" : "LƯU THAY ĐỔI";
        SaveButton.IsEnabled = true;
        CancelButton.IsEnabled = true;

        UpdateButtons();
        UpdateSummary();
    }

    private void ClearEditor()
    {
        _mode = EditorMode.View;
        _editingId = null;
        _lines = new();

        LineGrid.ItemsSource = null;
        LineGrid.IsReadOnly = true;
        NoteBox.Text = string.Empty;
        NoteBox.IsEnabled = false;
        EditorTitle.Text = "Chọn một phiếu để xem, hoặc bấm Lập phiếu mới";
        SaveButton.IsEnabled = false;
        CancelButton.IsEnabled = false;
        SummaryText.Text = string.Empty;

        UpdateButtons();
    }

    private void LineGrid_CellEditEnding(object? sender, DataGridCellEditEndingEventArgs e)
    {
        // Chờ giá trị mới được ghi vào dòng rồi mới đếm lại số dòng chênh lệch
        Dispatcher.BeginInvoke(new Action(UpdateSummary));
    }

    private void UpdateSummary()
    {
        var diff = _lines.Where(l => l.Difference != 0).ToList();
        SummaryText.Text = $"{_lines.Count} mặt hàng  ·  {diff.Count} dòng chênh lệch  ·  thiếu {-diff.Where(l => l.Difference < 0).Sum(l => l.Difference):N0}  ·  thừa {diff.Where(l => l.Difference > 0).Sum(l => l.Difference):N0}";
    }

    private void SaveButton_Click(object sender, RoutedEventArgs e)
    {
        // Ghi nốt ô đang sửa dở vào dữ liệu trước khi lưu
        LineGrid.CommitEdit(DataGridEditingUnit.Cell, true);
        LineGrid.CommitEdit(DataGridEditingUnit.Row, true);

        Run(() =>
        {
            var result = _mode == EditorMode.Edit && _editingId is int id
                ? _stocktakeService.UpdateDraft(id, NoteBox.Text, _lines)
                : _stocktakeService.SaveDraft(NoteBox.Text, _lines);

            ShowMessage(result);
            if (!result.Success)
            {
                return;
            }

            var keepId = _editingId;
            ClearEditor();
            LoadStocktakes(keepId);
        });
    }

    private void CancelButton_Click(object sender, RoutedEventArgs e)
    {
        if (MessageBox.Show("Bỏ các thay đổi chưa lưu?", "Xác nhận",
                MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes)
        {
            return;
        }

        ClearEditor();
        MessageText.Text = string.Empty;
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
