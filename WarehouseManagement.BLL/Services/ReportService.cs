using ClosedXML.Excel;
using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Trần Thái Anh

/// <summary>Số liệu ô thống kê ở màn hình Tổng quan.</summary>
public sealed record DashboardSummary(
    int ActiveProductCount, int TotalStock, int LowStockCount,
    int ImportCountThisMonth, decimal ImportAmountThisMonth,
    int ExportCountThisMonth, int OpenStocktakeCount);

/// <summary>Mặt hàng có tồn ≤ định mức tối thiểu.</summary>
public sealed record LowStockItem(string Code, string Name, string UnitName, int Quantity, int MinQuantity)
{
    public int Missing => Math.Max(0, MinQuantity - Quantity);
}

/// <summary>Một dòng báo cáo nhập – xuất – tồn theo kỳ.</summary>
public sealed record StockReportRow(
    string Code, string Name, string UnitName,
    int Opening, int Imported, int Exported, int Adjusted, int Closing);

/// <summary>
/// Tổng quan (quyền AppModule.Dashboard) và báo cáo nhập – xuất – tồn (quyền AppModule.Reports).
/// Quy tắc số liệu:
/// - Nhập: chỉ phiếu nhập ĐÃ XÁC NHẬN (IsConfirmed = true), tính theo ngày nhập trên phiếu.
/// - Xuất: phiếu xuất (phần của Thành). Khi Thành bổ sung trạng thái xác nhận cho phiếu xuất,
///   thêm điều kiện "đã xác nhận" vào hàm ExportQuery bên dưới.
/// - Điều chỉnh: chênh lệch (thực tế - hệ thống) của phiếu kiểm kê ĐÃ CHỐT, tính theo ngày chốt.
/// </summary>
public class ReportService
{
    // ===== Tổng quan =====

    public DashboardSummary GetDashboard()
    {
        RequirePermission(AppModule.Dashboard);
        using var db = DbContextProvider.Create();

        var monthStart = new DateTime(DateTime.Today.Year, DateTime.Today.Month, 1);
        var nextMonth = monthStart.AddMonths(1);

        var active = db.Products.Where(p => p.IsActive);
        var importsThisMonth = db.ImportReceipts
            .Where(r => r.IsConfirmed && r.CreatedAt >= monthStart && r.CreatedAt < nextMonth);

        return new DashboardSummary(
            ActiveProductCount: active.Count(),
            TotalStock: active.Sum(p => (int?)p.Quantity) ?? 0,
            LowStockCount: active.Count(p => p.Quantity <= p.MinQuantity),
            ImportCountThisMonth: importsThisMonth.Count(),
            ImportAmountThisMonth: importsThisMonth.Sum(r => (decimal?)r.TotalAmount) ?? 0,
            ExportCountThisMonth: ExportQuery(db).Count(r => r.CreatedAt >= monthStart && r.CreatedAt < nextMonth),
            OpenStocktakeCount: db.Stocktakes.Count(s => !s.IsClosed));
    }

    /// <summary>Hàng đang kinh doanh có tồn ≤ định mức tối thiểu, thiếu nhiều xếp trước.</summary>
    public List<LowStockItem> GetLowStock()
    {
        RequirePermission(AppModule.Dashboard);
        using var db = DbContextProvider.Create();

        return db.Products.AsNoTracking()
            .Where(p => p.IsActive && p.Quantity <= p.MinQuantity)
            .OrderBy(p => p.Quantity - p.MinQuantity)
            .ThenBy(p => p.Code)
            .Select(p => new LowStockItem(p.Code, p.Name, p.Unit.Name, p.Quantity, p.MinQuantity))
            .ToList();
    }

    // ===== Báo cáo nhập – xuất – tồn =====

    /// <summary>
    /// Báo cáo theo kỳ [fromDate, toDate] (tính trọn 2 ngày đầu, cuối).
    /// Tồn cuối kỳ = tồn hiện tại - (nhập + điều chỉnh sau kỳ) + xuất sau kỳ.
    /// Tồn đầu kỳ  = tồn cuối kỳ - nhập trong kỳ + xuất trong kỳ - điều chỉnh trong kỳ.
    /// </summary>
    public List<StockReportRow> GetStockReport(DateTime fromDate, DateTime toDate, string? keyword = null)
    {
        RequirePermission(AppModule.Reports);
        if (fromDate.Date > toDate.Date)
        {
            throw new ArgumentException("\"Từ ngày\" không được sau \"Đến ngày\".");
        }

        var from = fromDate.Date;
        var toExclusive = toDate.Date.AddDays(1);

        using var db = DbContextProvider.Create();

        var products = db.Products.AsNoTracking();
        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var k = keyword.Trim();
            products = products.Where(p => p.Code.Contains(k) || p.Name.Contains(k));
        }

        var productList = products
            .OrderBy(p => p.Code)
            .Select(p => new { p.Id, p.Code, p.Name, UnitName = p.Unit.Name, p.Quantity, p.IsActive })
            .ToList();

        var importIn = ImportByProduct(db, from, toExclusive);
        var importAfter = ImportByProduct(db, toExclusive, null);
        var exportIn = ExportByProduct(db, from, toExclusive);
        var exportAfter = ExportByProduct(db, toExclusive, null);
        var adjustIn = AdjustByProduct(db, from, toExclusive);
        var adjustAfter = AdjustByProduct(db, toExclusive, null);

        var rows = new List<StockReportRow>();
        foreach (var p in productList)
        {
            var imported = importIn.GetValueOrDefault(p.Id);
            var exported = exportIn.GetValueOrDefault(p.Id);
            var adjusted = adjustIn.GetValueOrDefault(p.Id);

            var closing = p.Quantity - importAfter.GetValueOrDefault(p.Id) + exportAfter.GetValueOrDefault(p.Id) - adjustAfter.GetValueOrDefault(p.Id);
            var opening = closing - imported + exported - adjusted;

            // Hàng ngừng kinh doanh chỉ hiện khi còn tồn hoặc có phát sinh trong kỳ
            if (!p.IsActive && opening == 0 && closing == 0 && imported == 0 && exported == 0 && adjusted == 0)
            {
                continue;
            }

            rows.Add(new StockReportRow(p.Code, p.Name, p.UnitName, opening, imported, exported, adjusted, closing));
        }

        return rows;
    }

    /// <summary>Xuất báo cáo ra file Excel (.xlsx) bằng thư viện ClosedXML.</summary>
    public ServiceResult ExportStockReportToExcel(IReadOnlyCollection<StockReportRow> rows, DateTime fromDate, DateTime toDate, string filePath)
    {
        var current = RequirePermission(AppModule.Reports);
        if (rows.Count == 0)
        {
            return ServiceResult.Fail("Chưa có dữ liệu để xuất. Hãy bấm Xem báo cáo trước.");
        }

        try
        {
            using var workbook = new XLWorkbook();
            var ws = workbook.Worksheets.Add("NhapXuatTon");

            ws.Cell(1, 1).Value = "BÁO CÁO NHẬP – XUẤT – TỒN";
            ws.Cell(1, 1).Style.Font.Bold = true;
            ws.Cell(1, 1).Style.Font.FontSize = 14;
            ws.Cell(2, 1).Value = $"Từ ngày {fromDate:dd/MM/yyyy} đến ngày {toDate:dd/MM/yyyy}";
            ws.Cell(3, 1).Value = $"Người lập: {current.FullName} – lúc {DateTime.Now:dd/MM/yyyy HH:mm}";

            string[] headers = ["STT", "Mã hàng", "Tên hàng", "ĐVT", "Tồn đầu kỳ", "Nhập trong kỳ", "Xuất trong kỳ", "Điều chỉnh kiểm kê", "Tồn cuối kỳ"];
            const int headerRow = 5;
            for (var c = 0; c < headers.Length; c++)
            {
                ws.Cell(headerRow, c + 1).Value = headers[c];
            }

            var header = ws.Range(headerRow, 1, headerRow, headers.Length);
            header.Style.Font.Bold = true;
            header.Style.Fill.BackgroundColor = XLColor.LightGray;

            var r = headerRow + 1;
            var stt = 1;
            foreach (var row in rows)
            {
                ws.Cell(r, 1).Value = (double)stt++;
                ws.Cell(r, 2).Value = row.Code;
                ws.Cell(r, 3).Value = row.Name;
                ws.Cell(r, 4).Value = row.UnitName;
                ws.Cell(r, 5).Value = (double)row.Opening;
                ws.Cell(r, 6).Value = (double)row.Imported;
                ws.Cell(r, 7).Value = (double)row.Exported;
                ws.Cell(r, 8).Value = (double)row.Adjusted;
                ws.Cell(r, 9).Value = (double)row.Closing;
                r++;
            }

            ws.Cell(r, 3).Value = "Tổng cộng";
            ws.Cell(r, 3).Style.Font.Bold = true;
            for (var c = 5; c <= 9; c++)
            {
                ws.Cell(r, c).FormulaA1 = $"SUM({ws.Cell(headerRow + 1, c).Address}:{ws.Cell(r - 1, c).Address})";
                ws.Cell(r, c).Style.Font.Bold = true;
            }

            ws.Range(headerRow, 1, r, headers.Length).Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
            ws.Range(headerRow, 1, r, headers.Length).Style.Border.InsideBorder = XLBorderStyleValues.Thin;
            ws.Columns().AdjustToContents();

            workbook.SaveAs(filePath);
            return ServiceResult.Ok($"Đã xuất báo cáo ra file {Path.GetFileName(filePath)}.");
        }
        catch (IOException)
        {
            return ServiceResult.Fail("Không ghi được file. Nếu file đang mở trong Excel, hãy đóng lại rồi thử lại.");
        }
        catch (UnauthorizedAccessException)
        {
            return ServiceResult.Fail("Không có quyền ghi vào thư mục đã chọn. Hãy chọn thư mục khác.");
        }
    }

    // ===== Hàm phụ: tổng số lượng theo mặt hàng trong khoảng [start, endExclusive) =====

    private static Dictionary<int, int> ImportByProduct(AppDbContext db, DateTime start, DateTime? endExclusive) =>
        db.ImportReceiptDetails.AsNoTracking()
            .Where(d => d.ImportReceipt.IsConfirmed
                        && d.ImportReceipt.CreatedAt >= start
                        && (endExclusive == null || d.ImportReceipt.CreatedAt < endExclusive))
            .GroupBy(d => d.ProductId)
            .Select(g => new { ProductId = g.Key, Quantity = g.Sum(d => d.Quantity) })
            .ToDictionary(x => x.ProductId, x => x.Quantity);

    private static Dictionary<int, int> ExportByProduct(AppDbContext db, DateTime start, DateTime? endExclusive)
    {
        var receiptIds = ExportQuery(db)
            .Where(r => r.CreatedAt >= start && (endExclusive == null || r.CreatedAt < endExclusive))
            .Select(r => r.Id);

        return db.ExportReceiptDetails.AsNoTracking()
            .Where(d => receiptIds.Contains(d.ExportReceiptId))
            .GroupBy(d => d.ProductId)
            .Select(g => new { ProductId = g.Key, Quantity = g.Sum(d => d.Quantity) })
            .ToDictionary(x => x.ProductId, x => x.Quantity);
    }

    private static Dictionary<int, int> AdjustByProduct(AppDbContext db, DateTime start, DateTime? endExclusive) =>
        db.StocktakeDetails.AsNoTracking()
            .Where(d => d.Stocktake.IsClosed
                        && d.Stocktake.ClosedAt >= start
                        && (endExclusive == null || d.Stocktake.ClosedAt < endExclusive))
            .GroupBy(d => d.ProductId)
            .Select(g => new { ProductId = g.Key, Quantity = g.Sum(d => d.ActualQuantity - d.SystemQuantity) })
            .ToDictionary(x => x.ProductId, x => x.Quantity);

    /// <summary>
    /// Phiếu xuất được tính vào báo cáo. Hiện phiếu xuất chưa có trạng thái xác nhận (phần của Thành chưa ghép),
    /// nên tạm tính tất cả. Khi Thành thêm cột IsConfirmed: đổi thành db.ExportReceipts.Where(r => r.IsConfirmed).
    /// </summary>
    private static IQueryable<ExportReceipt> ExportQuery(AppDbContext db) =>
        db.ExportReceipts.AsNoTracking();

    private static SessionUser RequirePermission(AppModule module)
    {
        var current = UserSession.RequireUser();
        if (!Permissions.CanAccess(current.RoleCode, module))
        {
            throw new UnauthorizedAccessException(module == AppModule.Reports
                ? "Bạn không có quyền xem báo cáo."
                : "Bạn không có quyền xem tổng quan.");
        }

        return current;
    }
}
