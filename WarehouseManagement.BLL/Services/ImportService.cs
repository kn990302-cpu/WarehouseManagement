using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Vương Quốc Đức

/// <summary>Một dòng trong danh sách phiếu nhập.</summary>
public sealed record ImportReceiptItem(
    int Id, string Code, DateTime CreatedAt, int SupplierId, string SupplierName, string CreatedByName,
    decimal TotalAmount, bool IsConfirmed, string? Note)
{
    public string StatusText => IsConfirmed ? "Đã xác nhận" : "Nháp";
}

/// <summary>Một dòng hàng trong phiếu nhập (dùng cho cả phiếu đang lập và phiếu đã lưu).</summary>
public sealed record ImportLineItem(
    int ProductId, string ProductCode, string ProductName, string UnitName, int Quantity, decimal UnitPrice)
{
    public decimal Amount => Quantity * UnitPrice;
}

/// <summary>Một mặt hàng trong cửa sổ chọn hàng.</summary>
public sealed record ProductPickItem(int Id, string Code, string Name, string UnitName, int Stock, decimal ImportPrice)
{
    public string Display => $"{Code} – {Name}   (tồn {Stock} {UnitName})";
}

/// <summary>Một lựa chọn trong ô chọn nhà cung cấp.</summary>
public sealed record SupplierOption(int Id, string Code, string Name)
{
    public string Display => $"{Code} – {Name}";
}

/// <summary>
/// Nghiệp vụ nhập kho, 2 bước:
/// 1. SaveDraft: lưu phiếu nháp (chưa ảnh hưởng tồn kho).
/// 2. ConfirmImport: xác nhận phiếu, cộng tồn kho trong 1 transaction.
/// Phiếu nháp còn sửa (UpdateDraft) hoặc xóa (DeleteDraft) được; phiếu đã xác nhận thì khóa.
/// Cần quyền AppModule.Import.
/// </summary>
public class ImportService
{
    private const string CodePrefix = "PN";
    private const int MaxNoteLength = 500;

    // ===== Đọc dữ liệu cho màn hình =====

    /// <summary>
    /// Danh sách phiếu nhập, có lọc.
    /// </summary>
    /// <param name="keyword">Tìm trong số phiếu hoặc tên nhà cung cấp.</param>
    /// <param name="fromDate">Từ ngày (tính cả ngày này). null = không giới hạn.</param>
    /// <param name="toDate">Đến ngày (tính cả ngày này). null = không giới hạn.</param>
    /// <param name="isConfirmed">true = đã xác nhận, false = nháp, null = tất cả.</param>
    public List<ImportReceiptItem> GetReceipts(
        string? keyword = null, DateTime? fromDate = null, DateTime? toDate = null, bool? isConfirmed = null)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var query = db.ImportReceipts.AsNoTracking();

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var k = keyword.Trim();
            query = query.Where(r => r.Code.Contains(k) || r.Supplier.Name.Contains(k));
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
            .Select(r => new ImportReceiptItem(
                r.Id, r.Code, r.CreatedAt, r.SupplierId, r.Supplier.Name, r.CreatedBy.FullName,
                r.TotalAmount, r.IsConfirmed, r.Note))
            .ToList();
    }

    public List<ImportLineItem> GetDetails(int receiptId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        return db.ImportReceiptDetails.AsNoTracking()
            .Where(d => d.ImportReceiptId == receiptId)
            .OrderBy(d => d.Id)
            .Select(d => new ImportLineItem(
                d.ProductId, d.Product.Code, d.Product.Name, d.Product.Unit.Name, d.Quantity, d.UnitPrice))
            .ToList();
    }

    public List<SupplierOption> GetSuppliers()
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        return db.Suppliers.AsNoTracking()
            .OrderBy(s => s.Code)
            .Select(s => new SupplierOption(s.Id, s.Code, s.Name))
            .ToList();
    }

    /// <summary>Hàng đang kinh doanh, dùng cho cửa sổ chọn hàng.</summary>
    public List<ProductPickItem> GetActiveProducts(string? keyword = null)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var query = db.Products.AsNoTracking().Where(p => p.IsActive);

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var k = keyword.Trim();
            query = query.Where(p => p.Code.Contains(k) || p.Name.Contains(k));
        }

        return query
            .OrderBy(p => p.Code)
            .Select(p => new ProductPickItem(p.Id, p.Code, p.Name, p.Unit.Name, p.Quantity, p.ImportPrice))
            .ToList();
    }

    // ===== Bước 1: lưu phiếu nháp =====

    public ServiceResult SaveDraft(int? supplierId, DateTime? importDate, string? note, IReadOnlyCollection<ImportLineItem> lines)
    {
        var current = RequirePermission();
        note = string.IsNullOrWhiteSpace(note) ? null : note.Trim();

        if (ValidateDraft(supplierId, importDate, note, lines) is { } inputError)
        {
            return ServiceResult.Fail(inputError);
        }

        // Ngày hôm nay thì lấy cả giờ hiện tại, ngày cũ thì lấy 0 giờ
        var createdAt = importDate!.Value.Date == DateTime.Today ? DateTime.Now : importDate.Value.Date;

        // Thử tối đa 3 lần phòng trường hợp 2 người lưu cùng lúc và sinh trùng số phiếu
        for (var attempt = 1; attempt <= 3; attempt++)
        {
            using var db = DbContextProvider.Create();

            if (CheckReferences(db, supplierId!.Value, lines) is { } refError)
            {
                return ServiceResult.Fail(refError);
            }

            var receipt = new ImportReceipt
            {
                Code = NextCode(db),
                SupplierId = supplierId.Value,
                CreatedAt = createdAt,
                CreatedById = current.Id,
                Note = note,
                IsConfirmed = false,
                TotalAmount = lines.Sum(l => l.Amount),
                Details = lines.Select(l => new ImportReceiptDetail
                {
                    ProductId = l.ProductId,
                    Quantity = l.Quantity,
                    UnitPrice = l.UnitPrice,
                }).ToList(),
            };
            db.ImportReceipts.Add(receipt);

            try
            {
                db.SaveChanges();   // phiếu + chi tiết lưu trong cùng 1 lệnh SaveChanges (EF tự bọc transaction)
                return ServiceResult.Ok($"Đã lưu phiếu nháp {receipt.Code}. Chọn phiếu và bấm Xác nhận để cộng tồn kho.");
            }
            catch (DbUpdateException ex) when (IsDuplicateKey(ex) && attempt < 3)
            {
                // Số phiếu vừa bị người khác dùng: thử lại với số mới
            }
            catch (DbUpdateException)
            {
                return ServiceResult.Fail("Không lưu được phiếu nhập. Vui lòng thử lại.");
            }
        }

        return ServiceResult.Fail("Không sinh được số phiếu mới. Vui lòng thử lại.");
    }

    // ===== Sửa phiếu nháp (chỉ phiếu chưa xác nhận) =====

    public ServiceResult UpdateDraft(int receiptId, int? supplierId, DateTime? importDate, string? note, IReadOnlyCollection<ImportLineItem> lines)
    {
        RequirePermission();
        note = string.IsNullOrWhiteSpace(note) ? null : note.Trim();

        if (ValidateDraft(supplierId, importDate, note, lines) is { } inputError)
        {
            return ServiceResult.Fail(inputError);
        }

        using var db = DbContextProvider.Create();
        using var transaction = db.Database.BeginTransaction();

        try
        {
            var original = db.ImportReceipts.AsNoTracking()
                .Where(r => r.Id == receiptId)
                .Select(r => new { r.Code, r.CreatedAt, r.IsConfirmed })
                .FirstOrDefault();

            if (original is null)
            {
                return ServiceResult.Fail("Phiếu không còn tồn tại. Hãy bấm Làm mới.");
            }

            var newSupplierId = supplierId!.Value;
            if (CheckReferences(db, newSupplierId, lines) is { } refError)
            {
                return ServiceResult.Fail(refError);
            }

            // Giữ nguyên giờ lập phiếu nếu không đổi ngày
            var createdAt = importDate!.Value.Date == original.CreatedAt.Date
                ? original.CreatedAt
                : importDate.Value.Date == DateTime.Today ? DateTime.Now : importDate.Value.Date;
            var total = lines.Sum(l => l.Amount);

            // Cập nhật phần đầu phiếu, kèm điều kiện "chưa xác nhận".
            // Lệnh UPDATE này khóa dòng phiếu đến khi Commit, nên nếu người khác bấm Xác nhận cùng lúc
            // thì họ phải chờ, và sẽ xác nhận theo nội dung mới (không bao giờ lệch tồn kho).
            var changed = db.ImportReceipts
                .Where(r => r.Id == receiptId && !r.IsConfirmed)
                .ExecuteUpdate(s => s
                    .SetProperty(r => r.SupplierId, newSupplierId)
                    .SetProperty(r => r.CreatedAt, createdAt)
                    .SetProperty(r => r.Note, note)
                    .SetProperty(r => r.TotalAmount, total));

            if (changed != 1)
            {
                return ServiceResult.Fail($"Phiếu {original.Code} đã được xác nhận, không sửa được nữa.");
            }

            // Thay toàn bộ dòng hàng cũ bằng dòng hàng mới
            db.ImportReceiptDetails.Where(d => d.ImportReceiptId == receiptId).ExecuteDelete();
            db.ImportReceiptDetails.AddRange(lines.Select(l => new ImportReceiptDetail
            {
                ImportReceiptId = receiptId,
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

    // ===== Bước 2: xác nhận phiếu, cộng tồn kho =====

    public ServiceResult ConfirmImport(int receiptId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();
        using var transaction = db.Database.BeginTransaction();

        try
        {
            // Đánh dấu đã xác nhận ngay trong database. Điều kiện !IsConfirmed đảm bảo
            // 2 người bấm Xác nhận cùng lúc thì chỉ 1 người thành công (không cộng tồn 2 lần).
            var changed = db.ImportReceipts
                .Where(r => r.Id == receiptId && !r.IsConfirmed)
                .ExecuteUpdate(s => s.SetProperty(r => r.IsConfirmed, true));

            if (changed != 1)
            {
                return ServiceResult.Fail("Phiếu không tồn tại hoặc đã được xác nhận trước đó.");
            }

            var receipt = db.ImportReceipts
                .Include(r => r.Details)
                .ThenInclude(d => d.Product)
                .Single(r => r.Id == receiptId);

            if (receipt.Details.Count == 0)
            {
                return ServiceResult.Fail("Phiếu chưa có mặt hàng nào.");
            }

            foreach (var line in receipt.Details)
            {
                if (!line.Product.IsActive)
                {
                    return ServiceResult.Fail($"Mặt hàng {line.Product.Code} đã ngừng kinh doanh, không nhập được.");
                }

                line.Product.Quantity = checked(line.Product.Quantity + line.Quantity);
            }

            db.SaveChanges();
            transaction.Commit();
            return ServiceResult.Ok($"Đã xác nhận phiếu {receipt.Code} và cộng tồn kho cho {receipt.Details.Count} mặt hàng.");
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
            return ServiceResult.Fail("Không xác nhận được phiếu nhập. Dữ liệu chưa bị thay đổi.");
        }
    }

    // ===== Xóa phiếu nháp =====

    public ServiceResult DeleteDraft(int receiptId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var receipt = db.ImportReceipts.FirstOrDefault(r => r.Id == receiptId);
        if (receipt is null)
        {
            return ServiceResult.Fail("Phiếu không còn tồn tại. Hãy bấm Làm mới.");
        }

        if (receipt.IsConfirmed)
        {
            return ServiceResult.Fail("Phiếu đã xác nhận nhập kho, không được xóa.");
        }

        db.ImportReceipts.Remove(receipt);   // chi tiết phiếu tự xóa theo (ON DELETE CASCADE)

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
    private static string? ValidateDraft(int? supplierId, DateTime? importDate, string? note, IReadOnlyCollection<ImportLineItem> lines)
    {
        if (supplierId is null) return "Vui lòng chọn nhà cung cấp.";
        if (importDate is null) return "Vui lòng chọn ngày nhập.";
        if (importDate.Value.Date > DateTime.Today) return "Ngày nhập không được sau ngày hôm nay.";
        if (note is not null && note.Length > MaxNoteLength) return $"Ghi chú tối đa {MaxNoteLength} ký tự.";
        if (lines.Count == 0) return "Phiếu nhập phải có ít nhất 1 mặt hàng.";
        if (lines.Any(l => l.Quantity <= 0)) return "Số lượng mỗi mặt hàng phải lớn hơn 0.";
        if (lines.Any(l => l.UnitPrice < 0)) return "Đơn giá không được âm.";
        if (lines.Select(l => l.ProductId).Distinct().Count() != lines.Count) return "Một mặt hàng chỉ được có 1 dòng trong phiếu.";
        return null;
    }

    /// <summary>Kiểm tra nhà cung cấp và mặt hàng còn tồn tại / còn kinh doanh trong database.</summary>
    private static string? CheckReferences(AppDbContext db, int supplierId, IReadOnlyCollection<ImportLineItem> lines)
    {
        if (!db.Suppliers.Any(s => s.Id == supplierId))
        {
            return "Nhà cung cấp không còn tồn tại. Hãy bấm Làm mới.";
        }

        var productIds = lines.Select(l => l.ProductId).ToList();
        var activeCount = db.Products.Count(p => productIds.Contains(p.Id) && p.IsActive);
        return activeCount == productIds.Count
            ? null
            : "Có mặt hàng đã bị xóa hoặc ngừng kinh doanh. Hãy chọn lại hàng.";
    }

    /// <summary>Sinh số phiếu tiếp theo: PN0001, PN0002, ...</summary>
    private static string NextCode(AppDbContext db)
    {
        var codes = db.ImportReceipts.AsNoTracking()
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
        if (!Permissions.CanAccess(current.RoleCode, AppModule.Import))
        {
            throw new UnauthorizedAccessException("Bạn không có quyền nhập kho.");
        }

        return current;
    }
}
