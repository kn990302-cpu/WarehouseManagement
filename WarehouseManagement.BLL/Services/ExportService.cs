using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Cao Xuân Thành

/// <summary>Một dòng trong danh sách phiếu xuất.</summary>
public sealed record ExportReceiptItem(
    int Id, string Code, DateTime CreatedAt, int CustomerId, string CustomerName, string CreatedByName,
    decimal TotalAmount, bool IsConfirmed, string? Note)
{
    public string StatusText => IsConfirmed ? "Đã xác nhận" : "Nháp";
}

/// <summary>Một dòng hàng trong phiếu xuất (dùng cho cả phiếu đang lập và phiếu đã lưu).</summary>
public sealed record ExportLineItem(
    int ProductId, string ProductCode, string ProductName, string UnitName, int Quantity, decimal UnitPrice)
{
    public decimal Amount => Quantity * UnitPrice;
}

/// <summary>Một lựa chọn trong ô chọn khách hàng.</summary>
public sealed record CustomerOption(int Id, string Code, string Name)
{
    public string Display => $"{Code} – {Name}";
}

/// <summary>
/// Nghiệp vụ xuất kho, 2 bước:
/// 1. SaveDraft: lưu phiếu nháp (chưa trừ tồn kho).
/// 2. ConfirmExport: xác nhận phiếu, kiểm tra đủ tồn rồi trừ tồn kho trong 1 transaction.
/// Phiếu nháp còn sửa (UpdateDraft) hoặc xóa (DeleteDraft) được; phiếu đã xác nhận thì khóa.
/// Cần quyền AppModule.Export.
/// </summary>
public class ExportService
{
    private const string CodePrefix = "PX";
    private const int MaxNoteLength = 500;

    // ===== Đọc dữ liệu cho màn hình =====

    /// <summary>
    /// Danh sách phiếu xuất, có lọc.
    /// </summary>
    /// <param name="keyword">Tìm trong số phiếu hoặc tên khách hàng.</param>
    /// <param name="fromDate">Từ ngày (tính cả ngày này). null = không giới hạn.</param>
    /// <param name="toDate">Đến ngày (tính cả ngày này). null = không giới hạn.</param>
    /// <param name="isConfirmed">true = đã xác nhận, false = nháp, null = tất cả.</param>
    public List<ExportReceiptItem> GetReceipts(
        string? keyword = null, DateTime? fromDate = null, DateTime? toDate = null, bool? isConfirmed = null)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var query = db.ExportReceipts.AsNoTracking();

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var k = keyword.Trim();
            query = query.Where(r => r.Code.Contains(k) || r.Customer.Name.Contains(k));
        }

        if (fromDate is not null)
        {
            var from = fromDate.Value.Date;
            query = query.Where(r => r.CreatedAt >= from);
        }

        if (toDate is not null)
        {
            // CreatedAt có cả giờ, nên lấy "trước 0 giờ của ngày hôm sau" để tính trọn ngày toDate
            var toExclusive = toDate.Value.Date.AddDays(1);
            query = query.Where(r => r.CreatedAt < toExclusive);
        }

        if (isConfirmed is not null)
        {
            query = query.Where(r => r.IsConfirmed == isConfirmed.Value);
        }

        return query
            .OrderByDescending(r => r.Id)
            .Select(r => new ExportReceiptItem(
                r.Id, r.Code, r.CreatedAt, r.CustomerId, r.Customer.Name, r.CreatedBy.FullName,
                r.TotalAmount, r.IsConfirmed, r.Note))
            .ToList();
    }

    public List<ExportLineItem> GetDetails(int receiptId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        return db.ExportReceiptDetails.AsNoTracking()
            .Where(d => d.ExportReceiptId == receiptId)
            .OrderBy(d => d.Id)
            .Select(d => new ExportLineItem(
                d.ProductId, d.Product.Code, d.Product.Name, d.Product.Unit.Name, d.Quantity, d.UnitPrice))
            .ToList();
    }

    public List<CustomerOption> GetCustomers()
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        return db.Customers.AsNoTracking()
            .OrderBy(c => c.Code)
            .Select(c => new CustomerOption(c.Id, c.Code, c.Name))
            .ToList();
    }

    // ===== Bước 1: lưu phiếu nháp =====

    public ServiceResult SaveDraft(int? customerId, DateTime? exportDate, string? note, IReadOnlyCollection<ExportLineItem> lines)
    {
        var current = RequirePermission();
        note = string.IsNullOrWhiteSpace(note) ? null : note.Trim();

        if (ValidateDraft(customerId, exportDate, note, lines) is { } inputError)
        {
            return ServiceResult.Fail(inputError);
        }

        // Ngày hôm nay thì lấy cả giờ hiện tại, ngày cũ thì lấy 0 giờ
        var createdAt = exportDate!.Value.Date == DateTime.Today ? DateTime.Now : exportDate.Value.Date;

        // Thử tối đa 3 lần phòng trường hợp 2 người lưu cùng lúc và sinh trùng số phiếu
        for (var attempt = 1; attempt <= 3; attempt++)
        {
            using var db = DbContextProvider.Create();

            if (CheckReferences(db, customerId!.Value, lines) is { } refError)
            {
                return ServiceResult.Fail(refError);
            }

            var receipt = new ExportReceipt
            {
                Code = NextCode(db),
                CustomerId = customerId.Value,
                CreatedAt = createdAt,
                CreatedById = current.Id,
                Note = note,
                IsConfirmed = false,
                TotalAmount = lines.Sum(l => l.Amount),
                Details = lines.Select(l => new ExportReceiptDetail
                {
                    ProductId = l.ProductId,
                    Quantity = l.Quantity,
                    UnitPrice = l.UnitPrice,
                }).ToList(),
            };
            db.ExportReceipts.Add(receipt);

            try
            {
                db.SaveChanges();   // phiếu + chi tiết lưu trong cùng 1 lệnh SaveChanges (EF tự bọc transaction)
                return ServiceResult.Ok($"Đã lưu phiếu nháp {receipt.Code}. Chọn phiếu và bấm Xác nhận để trừ tồn kho.");
            }
            catch (DbUpdateException ex) when (IsDuplicateKey(ex) && attempt < 3)
            {
                // Số phiếu vừa bị người khác dùng: thử lại với số mới
            }
            catch (DbUpdateException)
            {
                return ServiceResult.Fail("Không lưu được phiếu xuất. Vui lòng thử lại.");
            }
        }

        return ServiceResult.Fail("Không sinh được số phiếu mới. Vui lòng thử lại.");
    }

    // ===== Sửa phiếu nháp (chỉ phiếu chưa xác nhận) =====

    public ServiceResult UpdateDraft(int receiptId, int? customerId, DateTime? exportDate, string? note, IReadOnlyCollection<ExportLineItem> lines)
    {
        RequirePermission();
        note = string.IsNullOrWhiteSpace(note) ? null : note.Trim();

        if (ValidateDraft(customerId, exportDate, note, lines) is { } inputError)
        {
            return ServiceResult.Fail(inputError);
        }

        using var db = DbContextProvider.Create();
        using var transaction = db.Database.BeginTransaction();

        try
        {
            var original = db.ExportReceipts.AsNoTracking()
                .Where(r => r.Id == receiptId)
                .Select(r => new { r.Code, r.CreatedAt, r.IsConfirmed })
                .FirstOrDefault();

            if (original is null)
            {
                return ServiceResult.Fail("Phiếu không còn tồn tại. Hãy bấm Làm mới.");
            }

            var newCustomerId = customerId!.Value;
            if (CheckReferences(db, newCustomerId, lines) is { } refError)
            {
                return ServiceResult.Fail(refError);
            }

            // Giữ nguyên giờ lập phiếu nếu không đổi ngày
            var createdAt = exportDate!.Value.Date == original.CreatedAt.Date
                ? original.CreatedAt
                : exportDate.Value.Date == DateTime.Today ? DateTime.Now : exportDate.Value.Date;
            var total = lines.Sum(l => l.Amount);

            // Cập nhật phần đầu phiếu, kèm điều kiện "chưa xác nhận".
            // Lệnh UPDATE này khóa dòng phiếu đến khi Commit, nên nếu người khác bấm Xác nhận cùng lúc
            // thì họ phải chờ, và sẽ xác nhận theo nội dung mới (không bao giờ lệch tồn kho).
            var changed = db.ExportReceipts
                .Where(r => r.Id == receiptId && !r.IsConfirmed)
                .ExecuteUpdate(s => s
                    .SetProperty(r => r.CustomerId, newCustomerId)
                    .SetProperty(r => r.CreatedAt, createdAt)
                    .SetProperty(r => r.Note, note)
                    .SetProperty(r => r.TotalAmount, total));

            if (changed != 1)
            {
                return ServiceResult.Fail($"Phiếu {original.Code} đã được xác nhận, không sửa được nữa.");
            }

            // Thay toàn bộ dòng hàng cũ bằng dòng hàng mới
            db.ExportReceiptDetails.Where(d => d.ExportReceiptId == receiptId).ExecuteDelete();
            db.ExportReceiptDetails.AddRange(lines.Select(l => new ExportReceiptDetail
            {
                ExportReceiptId = receiptId,
                ProductId = l.ProductId,
                Quantity = l.Quantity,
                UnitPrice = l.UnitPrice,
            }));

            db.SaveChanges();
            transaction.Commit();
            return ServiceResult.Ok($"Đã cập nhật phiếu nháp {original.Code}.");
        }
        // Chưa Commit thì transaction tự hủy khi thoát hàm: phiếu giữ nguyên như trước khi sửa.
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không lưu được thay đổi. Phiếu giữ nguyên như cũ.");
        }
    }

    // ===== Bước 2: xác nhận phiếu, trừ tồn kho =====

    public ServiceResult ConfirmExport(int receiptId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();
        using var transaction = db.Database.BeginTransaction();

        try
        {
            // Đánh dấu đã xác nhận ngay trong database. Điều kiện !IsConfirmed đảm bảo
            // 2 người bấm Xác nhận cùng lúc thì chỉ 1 người thành công (không trừ tồn 2 lần).
            var changed = db.ExportReceipts
                .Where(r => r.Id == receiptId && !r.IsConfirmed)
                .ExecuteUpdate(s => s.SetProperty(r => r.IsConfirmed, true));

            if (changed != 1)
            {
                return ServiceResult.Fail("Phiếu không tồn tại hoặc đã được xác nhận trước đó.");
            }

            var receipt = db.ExportReceipts
                .Include(r => r.Details)
                .ThenInclude(d => d.Product)
                .Single(r => r.Id == receiptId);

            if (receipt.Details.Count == 0)
            {
                return ServiceResult.Fail("Phiếu chưa có mặt hàng nào.");
            }

            foreach (var line in receipt.Details)
            {
                var product = line.Product;

                if (!product.IsActive)
                {
                    return ServiceResult.Fail($"Mặt hàng {product.Code} đã ngừng kinh doanh, không xuất được.");
                }

                // Quy tắc quan trọng nhất của xuất kho: không bao giờ để tồn kho bị âm
                if (product.Quantity < line.Quantity)
                {
                    return ServiceResult.Fail(
                        $"Không đủ hàng: {product.Code} – {product.Name} chỉ còn {product.Quantity}, phiếu cần xuất {line.Quantity}. " +
                        "Hãy sửa số lượng trong phiếu nháp hoặc nhập thêm hàng.");
                }

                product.Quantity = checked(product.Quantity - line.Quantity);
            }

            // Product có cột RowVersion: nếu tồn kho bị người khác đổi sau lúc đọc ở trên
            // thì SaveChanges ném DbUpdateConcurrencyException và không trừ gì cả.
            db.SaveChanges();
            transaction.Commit();
            return ServiceResult.Ok($"Đã xác nhận phiếu {receipt.Code} và trừ tồn kho cho {receipt.Details.Count} mặt hàng.");
        }
        // Mọi trường hợp return Fail / lỗi ở trên đều chưa Commit:
        // transaction bị hủy khi thoát hàm (using) nên tồn kho và trạng thái phiếu giữ nguyên.
        catch (DbUpdateConcurrencyException)
        {
            return ServiceResult.Fail("Tồn kho vừa được người khác thay đổi. Vui lòng bấm Làm mới rồi xác nhận lại.");
        }
        catch (OverflowException)
        {
            return ServiceResult.Fail("Số lượng tồn vượt quá giới hạn cho phép.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không xác nhận được phiếu xuất. Dữ liệu chưa bị thay đổi.");
        }
    }

    // ===== Xóa phiếu nháp =====

    public ServiceResult DeleteDraft(int receiptId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var receipt = db.ExportReceipts.FirstOrDefault(r => r.Id == receiptId);
        if (receipt is null)
        {
            return ServiceResult.Fail("Phiếu không còn tồn tại. Hãy bấm Làm mới.");
        }

        if (receipt.IsConfirmed)
        {
            return ServiceResult.Fail("Phiếu đã xác nhận xuất kho, không được xóa.");
        }

        db.ExportReceipts.Remove(receipt);   // chi tiết phiếu tự xóa theo (ON DELETE CASCADE)

        try
        {
            db.SaveChanges();
            return ServiceResult.Ok($"Đã xóa phiếu nháp {receipt.Code}.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không xóa được phiếu. Vui lòng thử lại.");
        }
    }

    // ===== Hàm phụ =====

    /// <summary>Kiểm tra dữ liệu người dùng nhập cho phiếu nháp. Trả về thông báo lỗi, hoặc null nếu hợp lệ.</summary>
    private static string? ValidateDraft(int? customerId, DateTime? exportDate, string? note, IReadOnlyCollection<ExportLineItem> lines)
    {
        if (customerId is null) return "Vui lòng chọn khách hàng.";
        if (exportDate is null) return "Vui lòng chọn ngày xuất.";
        if (exportDate.Value.Date > DateTime.Today) return "Ngày xuất không được sau ngày hôm nay.";
        if (note is not null && note.Length > MaxNoteLength) return $"Ghi chú tối đa {MaxNoteLength} ký tự.";
        if (lines.Count == 0) return "Phiếu xuất phải có ít nhất 1 mặt hàng.";
        if (lines.Any(l => l.Quantity <= 0)) return "Số lượng mỗi mặt hàng phải lớn hơn 0.";
        if (lines.Any(l => l.UnitPrice < 0)) return "Đơn giá không được âm.";
        if (lines.Select(l => l.ProductId).Distinct().Count() != lines.Count) return "Một mặt hàng chỉ được có 1 dòng trong phiếu.";
        return null;
    }

    /// <summary>
    /// Kiểm tra khách hàng và mặt hàng còn tồn tại / còn kinh doanh, và số lượng không vượt tồn hiện tại.
    /// (Lúc xác nhận vẫn kiểm tra tồn lại một lần nữa, vì tồn có thể thay đổi sau khi lưu nháp.)
    /// </summary>
    private static string? CheckReferences(AppDbContext db, int customerId, IReadOnlyCollection<ExportLineItem> lines)
    {
        if (!db.Customers.Any(c => c.Id == customerId))
        {
            return "Khách hàng không còn tồn tại. Hãy bấm Làm mới.";
        }

        var productIds = lines.Select(l => l.ProductId).ToList();
        var products = db.Products.AsNoTracking()
            .Where(p => productIds.Contains(p.Id) && p.IsActive)
            .Select(p => new { p.Id, p.Code, p.Quantity })
            .ToList();

        if (products.Count != productIds.Count)
        {
            return "Có mặt hàng đã bị xóa hoặc ngừng kinh doanh. Hãy chọn lại hàng.";
        }

        foreach (var line in lines)
        {
            var stock = products.First(p => p.Id == line.ProductId);
            if (line.Quantity > stock.Quantity)
            {
                return $"Mặt hàng {stock.Code} chỉ còn {stock.Quantity}, không xuất được {line.Quantity}.";
            }
        }

        return null;
    }

    /// <summary>Sinh số phiếu tiếp theo: PX0001, PX0002, ...</summary>
    private static string NextCode(AppDbContext db)
    {
        var codes = db.ExportReceipts.AsNoTracking()
            .Where(r => r.Code.StartsWith(CodePrefix))
            .Select(r => r.Code)
            .ToList();

        var max = 0;
        foreach (var code in codes)
        {
            if (int.TryParse(code.AsSpan(CodePrefix.Length), out var number) && number > max)
            {
                max = number;
            }
        }

        return CodePrefix + (max + 1).ToString("D4");
    }

    private static bool IsDuplicateKey(DbUpdateException ex) =>
        ex.InnerException is SqlException { Number: 2601 or 2627 };

    private static SessionUser RequirePermission()
    {
        var current = UserSession.RequireUser();
        if (!Permissions.CanAccess(current.RoleCode, AppModule.Export))
        {
            throw new UnauthorizedAccessException("Bạn không có quyền xuất kho.");
        }

        return current;
    }
}
