using System.Collections.ObjectModel;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Services;
using WarehouseManagement.UI.Views.Catalog;

namespace WarehouseManagement.UI.Views.Outbound;

// Người phụ trách: Cao Xuân Thành
// Quy trình: Lập phiếu (bên phải) → Lưu nháp → chọn phiếu ở danh sách (bên trái) → Xác nhận xuất kho (kiểm tra đủ tồn rồi mới trừ).
// Phiếu nháp có thể Sửa (nạp lại lên khung bên phải) hoặc Xóa; phiếu đã xác nhận thì khóa.
// Giao diện chỉ gọi ExportService, không truy cập database trực tiếp (quy tắc 3 lớp).
public partial class ExportReceiptView : UserControl
{
    private readonly ExportService _exportService = new();

    /// <summary>Các dòng hàng của phiếu đang lập / đang sửa (chưa lưu).</summary>
    private readonly ObservableCollection<ExportLineItem> _draftLines = new();

    /// <summary>Phiếu nháp đang được sửa ở khung bên phải. null = đang lập phiếu mới.</summary>
    private ExportReceiptItem? _editing;

    public ExportReceiptView()
    {
        InitializeComponent();
        LineGrid.ItemsSource = _draftLines;

        // Thứ tự phải khớp với hàm SelectedStatus() bên dưới
        StatusFilterBox.ItemsSource = new[] { "Tất cả", "Nháp", "Đã xác nhận" };
        StatusFilterBox.SelectedIndex = 0;
    }

    private void UserControl_Loaded(object sender, RoutedEventArgs e)
    {
        Run(() =>
        {
            LoadReceipts();
            CustomerBox.ItemsSource = _exportService.GetCustomers();
            ResetDraft();
        });
    }

    // ===== Danh sách phiếu =====

    private void LoadReceipts(int? selectId = null)
    {
        var fromDate = FromDatePicker.SelectedDate;
        var toDate = ToDatePicker.SelectedDate;

        if (fromDate is not null && toDate is not null && fromDate.Value.Date > toDate.Value.Date)
        {
            ShowMessage(ServiceResult.Fail("\"Từ ngày\" không được sau \"Đến ngày\"."));
            return;
        }

        var receipts = _exportService.GetReceipts(SearchBox.Text, fromDate, toDate, SelectedStatus());
        ReceiptGrid.ItemsSource = receipts;
        ReceiptGrid.SelectedItem = selectId is null ? null : receipts.FirstOrDefault(r => r.Id == selectId);
        ShowSelectedReceipt();

        // Thống kê nhanh theo bộ lọc: chỉ phiếu đã xác nhận mới thật sự làm giảm tồn kho
        var confirmed = receipts.Where(r => r.IsConfirmed).ToList();
        SummaryText.Text =
            $"{receipts.Count} phiếu  ·  Nháp: {receipts.Count - confirmed.Count}  ·  Đã xác nhận: {confirmed.Count}" +
            $"  ·  Tổng tiền đã xuất: {confirmed.Sum(r => r.TotalAmount):N0}";
    }

    /// <summary>Trạng thái đang chọn ở ô lọc: null = tất cả, false = nháp, true = đã xác nhận.</summary>
    private bool? SelectedStatus() => StatusFilterBox.SelectedIndex switch
    {
        1 => false,
        2 => true,
        _ => null,
    };

    private void ClearFilterButton_Click(object sender, RoutedEventArgs e)
    {
        SearchBox.Text = string.Empty;
        FromDatePicker.SelectedDate = null;
        ToDatePicker.SelectedDate = null;
        StatusFilterBox.SelectedIndex = 0;
        MessageText.Text = string.Empty;
        Run(() => LoadReceipts());
    }

    private void ShowSelectedReceipt()
    {
        if (ReceiptGrid.SelectedItem is ExportReceiptItem receipt)
        {
            DetailTitle.Text = $"Chi tiết phiếu {receipt.Code} – {receipt.StatusText}";
            DetailGrid.ItemsSource = _exportService.GetDetails(receipt.Id);
            ConfirmButton.IsEnabled = !receipt.IsConfirmed;
            EditDraftButton.IsEnabled = !receipt.IsConfirmed;
            DeleteDraftButton.IsEnabled = !receipt.IsConfirmed;
        }
        else
        {
            DetailTitle.Text = "Chọn một phiếu để xem chi tiết";
            DetailGrid.ItemsSource = null;
            ConfirmButton.IsEnabled = false;
            EditDraftButton.IsEnabled = false;
            DeleteDraftButton.IsEnabled = false;
        }
    }

    private void ReceiptGrid_SelectionChanged(object sender, SelectionChangedEventArgs e) => Run(ShowSelectedReceipt);

    private void SearchButton_Click(object sender, RoutedEventArgs e) => Run(() => LoadReceipts());

    private void SearchBox_KeyDown(object sender, KeyEventArgs e)
    {
        if (e.Key == Key.Enter)
        {
            Run(() => LoadReceipts());
        }
    }

    private void ReloadButton_Click(object sender, RoutedEventArgs e)
    {
        // Tải lại dữ liệu mới nhất, giữ nguyên bộ lọc đang chọn
        Run(() =>
        {
            MessageText.Text = string.Empty;
            LoadReceipts();
            CustomerBox.ItemsSource = _exportService.GetCustomers();
        });
    }

    private void ConfirmButton_Click(object sender, RoutedEventArgs e)
    {
        if (ReceiptGrid.SelectedItem is not ExportReceiptItem receipt)
        {
            return;
        }

        var confirm = MessageBox.Show(
            $"Xác nhận phiếu {receipt.Code}?\nTồn kho sẽ bị trừ đi và phiếu không sửa / xóa được nữa.",
            "Xác nhận xuất kho",
            MessageBoxButton.YesNo,
            MessageBoxImage.Question);

        if (confirm != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _exportService.ConfirmExport(receipt.Id);
            ShowMessage(result);
            LoadReceipts(receipt.Id);

            // Phiếu vừa xác nhận thì khóa, nên thoát chế độ sửa nếu đang sửa đúng phiếu này
            if (result.Success && _editing?.Id == receipt.Id)
            {
                ResetDraft();
            }
        });
    }

    private void DeleteDraftButton_Click(object sender, RoutedEventArgs e)
    {
        if (ReceiptGrid.SelectedItem is not ExportReceiptItem receipt)
        {
            return;
        }

        var confirm = MessageBox.Show(
            $"Xóa phiếu nháp {receipt.Code}?",
            "Xác nhận",
            MessageBoxButton.YesNo,
            MessageBoxImage.Question);

        if (confirm != MessageBoxResult.Yes)
        {
            return;
        }

        Run(() =>
        {
            var result = _exportService.DeleteDraft(receipt.Id);
            ShowMessage(result);
            LoadReceipts();

            if (result.Success && _editing?.Id == receipt.Id)
            {
                ResetDraft();
            }
        });
    }

    private void EditDraftButton_Click(object sender, RoutedEventArgs e)
    {
        if (ReceiptGrid.SelectedItem is not ExportReceiptItem receipt || receipt.IsConfirmed)
        {
            return;
        }

        Run(() =>
        {
            // Nạp phiếu nháp lên khung bên phải để sửa
            var lines = _exportService.GetDetails(receipt.Id);

            _editing = receipt;
            DraftTitle.Text = $"Sửa phiếu nháp {receipt.Code}";
            SaveDraftButton.Content = "LƯU THAY ĐỔI";
            CustomerBox.SelectedValue = receipt.CustomerId;
            ExportDate.SelectedDate = receipt.CreatedAt.Date;
            NoteBox.Text = receipt.Note ?? string.Empty;

            _draftLines.Clear();
            foreach (var line in lines)
            {
                _draftLines.Add(line);
            }

            UpdateTotal();
            MessageText.Text = string.Empty;
        });
    }

    // ===== Lập phiếu mới / sửa phiếu nháp =====

    private void ResetDraft()
    {
        _editing = null;
        DraftTitle.Text = "Lập phiếu xuất mới";
        SaveDraftButton.Content = "LƯU NHÁP";

        _draftLines.Clear();
        CustomerBox.SelectedIndex = -1;
        ExportDate.SelectedDate = DateTime.Today;
        ExportDate.DisplayDateEnd = DateTime.Today;   // không cho chọn ngày trong tương lai
        NoteBox.Text = string.Empty;
        UpdateTotal();
    }

    private void UpdateTotal() => TotalText.Text = $"Tổng tiền: {_draftLines.Sum(l => l.Amount):N0}";

    private void PickButton_Click(object sender, RoutedEventArgs e)
    {
        Run(() =>
        {
            // Cửa sổ chọn hàng dùng chung của phân hệ Danh mục (Thuận)
            var picker = new ProductPickerWindow(PickerMode.Export) { Owner = Window.GetWindow(this) };
            if (picker.ShowDialog() != true || picker.Result is not { } picked)
            {
                return;
            }

            var line = new ExportLineItem(
                picked.Product.Id, picked.Product.Code, picked.Product.Name, picked.Product.UnitName,
                picked.Quantity, picked.UnitPrice);

            if (_draftLines.Any(l => l.ProductId == line.ProductId))
            {
                ShowMessage(ServiceResult.Fail($"Mặt hàng {line.ProductCode} đã có trong phiếu. Xóa dòng cũ nếu muốn chọn lại."));
                return;
            }

            _draftLines.Add(line);
            UpdateTotal();
            MessageText.Text = string.Empty;
        });
    }

    private void RemoveLineButton_Click(object sender, RoutedEventArgs e)
    {
        if (LineGrid.SelectedItem is ExportLineItem line)
        {
            _draftLines.Remove(line);
            UpdateTotal();
        }
    }

    private void SaveDraftButton_Click(object sender, RoutedEventArgs e)
    {
        Run(() =>
        {
            var editingId = _editing?.Id;

            var result = editingId is null
                ? _exportService.SaveDraft(
                    CustomerBox.SelectedValue as int?, ExportDate.SelectedDate, NoteBox.Text, _draftLines.ToList())
                : _exportService.UpdateDraft(
                    editingId.Value, CustomerBox.SelectedValue as int?, ExportDate.SelectedDate, NoteBox.Text, _draftLines.ToList());

            ShowMessage(result);
            if (result.Success)
            {
                LoadReceipts(editingId);
                ResetDraft();
            }
        });
    }

    private void NewDraftButton_Click(object sender, RoutedEventArgs e)
    {
        ResetDraft();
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
