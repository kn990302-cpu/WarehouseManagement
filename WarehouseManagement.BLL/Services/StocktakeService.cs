using System.ComponentModel;
using System.Runtime.CompilerServices;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Trần Thái Anh

/// <summary>Một dòng trong danh sách phiếu kiểm kê.</summary>
public sealed record StocktakeItem(
    int Id, string Code, DateTime CreatedAt, string CreatedByName,
    bool IsClosed, DateTime? ClosedAt, string? Note, int LineCount, int DifferenceCount)
{
    public string StatusText => IsClosed ? "Đã chốt" : "Nháp";
}

/// <summary>
/// Một dòng hàng trên phiếu kiểm kê. Người dùng sửa trực tiếp "Thực tế" và "Lý do" trên bảng,
/// cột "Chênh lệch" tự tính lại (vì vậy class này báo thay đổi qua INotifyPropertyChanged).
/// </summary>
public sealed class StocktakeLine : INotifyPropertyChanged
{
    private int _actualQuantity;
    private string? _reason;

    public int ProductId { get; init; }
    public string ProductCode { get; init; } = string.Empty;
    public string ProductName { get; init; } = string.Empty;
    public string UnitName { get; init; } = string.Empty;

    /// <summary>Tồn theo hệ thống tại lúc lập phiếu. Không cho sửa.</summary>
    public int SystemQuantity { get; init; }

    public int ActualQuantity
    {
        get => _actualQuantity;
        set
        {
            if (_actualQuantity == value) return;
            _actualQuantity = value;
            OnPropertyChanged();
            OnPropertyChanged(nameof(Difference));
        }
    }

    public string? Reason
    {
        get => _reason;
        set
        {
            if (_reason == value) return;
            _reason = value;
            OnPropertyChanged();
        }
    }

    /// <summary>Chênh lệch = Thực tế - Hệ thống (âm là thiếu, dương là thừa).</summary>
    public int Difference => ActualQuantity - SystemQuantity;

    public event PropertyChangedEventHandler? PropertyChanged;

    private void OnPropertyChanged([CallerMemberName] string? name = null) =>
        PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(name));
}

/// <summary>
/// Nghiệp vụ kiểm kê, 2 bước:
/// 1. Lập phiếu: hệ thống chụp lại số tồn hiện tại (SystemQuantity), người dùng nhập số đếm thực tế → lưu nháp.
/// 2. Chốt phiếu: đặt tồn kho = số đếm thực tế, trong 1 transaction. Phiếu đã chốt thì khóa.
/// Cần quyền AppModule.Stocktake.
/// </summary>
public class StocktakeService
{
    private const string CodePrefix = "KK";
    private const int MaxNoteLength = 500;
    private const int MaxReasonLength = 300;

    // ===== Đọc dữ liệu =====

    /// <param name="isClosed">true = đã chốt, false = nháp, null = tất cả.</param>
    public List<StocktakeItem> GetAll(bool? isClosed = null)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var query = db.Stocktakes.AsNoTracking();
        if (isClosed is not null)
        {
            query = query.Where(s => s.IsClosed == isClosed.Value);
        }

        return query
            .OrderByDescending(s => s.Id)
            .Select(s => new StocktakeItem(
                s.Id, s.Code, s.CreatedAt, s.CreatedBy.FullName, s.IsClosed, s.ClosedAt, s.Note,
                s.Details.Count(),
                s.Details.Count(d => d.ActualQuantity != d.SystemQuantity)))
            .ToList();
    }

    /// <summary>Các dòng của một phiếu đã lưu.</summary>
    public List<StocktakeLine> GetLines(int stocktakeId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        return db.StocktakeDetails.AsNoTracking()
            .Where(d => d.StocktakeId == stocktakeId)
            .OrderBy(d => d.Product.Code)
            .Select(d => new StocktakeLine
            {
                ProductId = d.ProductId,
                ProductCode = d.Product.Code,
                ProductName = d.Product.Name,
                UnitName = d.Product.Unit.Name,
                SystemQuantity = d.SystemQuantity,
                ActualQuantity = d.ActualQuantity,
                Reason = d.Reason,
            })
            .ToList();
    }

    /// <summary>
    /// Danh sách kiểm kê mới: mọi mặt hàng đang kinh doanh, chụp lại tồn hiện tại.
    /// Số thực tế mặc định bằng số hệ thống, người dùng chỉ sửa những dòng đếm ra khác.
    /// </summary>
    public List<StocktakeLine> CreateNewSheet()
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        return db.Products.AsNoTracking()
            .Where(p => p.IsActive)
            .OrderBy(p => p.Code)
            .Select(p => new StocktakeLine
            {
                ProductId = p.Id,
                ProductCode = p.Code,
                ProductName = p.Name,
                UnitName = p.Unit.Name,
                SystemQuantity = p.Quantity,
                ActualQuantity = p.Quantity,
            })
            .ToList();
    }

    // ===== Lưu nháp / sửa nháp / xóa nháp =====

    public ServiceResult SaveDraft(string? note, IReadOnlyCollection<StocktakeLine> lines)
    {
        var current = RequirePermission();
        note = Clean(note);

        if (Validate(note, lines) is { } error)
        {
            return ServiceResult.Fail(error);
        }

        // Thử tối đa 3 lần phòng trường hợp 2 người lưu cùng lúc và sinh trùng số phiếu
        for (var attempt = 1; attempt <= 3; attempt++)
        {
            using var db = DbContextProvider.Create();

            var stocktake = new Stocktake
            {
                Code = NextCode(db),
                CreatedAt = DateTime.Now,
                CreatedById = current.Id,
                Note = note,
                IsClosed = false,
                Details = lines.Select(ToDetail).ToList(),
            };
            db.Stocktakes.Add(stocktake);

            try
            {
                db.SaveChanges();
                var diff = lines.Count(l => l.Difference != 0);
                return ServiceResult.Ok($"Đã lưu phiếu kiểm kê nháp {stocktake.Code} ({lines.Count} mặt hàng, {diff} dòng chênh lệch). Bấm Chốt phiếu để điều chỉnh tồn kho.");
            }
            catch (DbUpdateException ex) when (IsDuplicateKey(ex) && attempt < 3)
            {
                // Số phiếu vừa bị người khác dùng: thử lại với số mới
            }
            catch (DbUpdateException)
            {
                return ServiceResult.Fail("Không lưu được phiếu kiểm kê. Vui lòng thử lại.");
            }
        }

        return ServiceResult.Fail("Không sinh được số phiếu mới. Vui lòng thử lại.");
    }

    /// <summary>Sửa số thực tế / lý do / ghi chú của phiếu nháp. Số tồn hệ thống giữ nguyên như lúc lập phiếu.</summary>
    public ServiceResult UpdateDraft(int stocktakeId, string? note, IReadOnlyCollection<StocktakeLine> lines)
    {
        RequirePermission();
        note = Clean(note);

        if (Validate(note, lines) is { } error)
        {
            return ServiceResult.Fail(error);
        }

        using var db = DbContextProvider.Create();
        using var transaction = db.Database.BeginTransaction();

        try
        {
            var code = db.Stocktakes.Where(s => s.Id == stocktakeId).Select(s => s.Code).FirstOrDefault();
            if (code is null)
            {
                return ServiceResult.Fail("Phiếu không còn tồn tại. Hãy bấm Làm mới.");
            }

            // Điều kiện !IsClosed: nếu phiếu vừa bị người khác chốt thì không sửa nữa.
            // Lệnh UPDATE cũng khóa dòng phiếu đến khi Commit, người khác muốn chốt phải chờ.
            var changed = db.Stocktakes
                .Where(s => s.Id == stocktakeId && !s.IsClosed)
                .ExecuteUpdate(s => s.SetProperty(x => x.Note, note));

            if (changed != 1)
            {
                return ServiceResult.Fail($"Phiếu {code} đã được chốt, không sửa được nữa.");
            }

            var details = db.StocktakeDetails.Where(d => d.StocktakeId == stocktakeId).ToList();
            var byProduct = lines.ToDictionary(l => l.ProductId);

            foreach (var detail in details)
            {
                if (byProduct.TryGetValue(detail.ProductId, out var line))
                {
                    detail.ActualQuantity = line.ActualQuantity;
                    detail.Reason = Clean(line.Reason);
                }
            }

            db.SaveChanges();
            transaction.Commit();
            return ServiceResult.Ok($"Đã cập nhật phiếu kiểm kê nháp {code}.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không lưu được thay đổi. Phiếu giữ nguyên như cũ.");
        }
    }

    public ServiceResult DeleteDraft(int stocktakeId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var stocktake = db.Stocktakes.FirstOrDefault(s => s.Id == stocktakeId);
        if (stocktake is null)
        {
            return ServiceResult.Fail("Phiếu không còn tồn tại. Hãy bấm Làm mới.");
        }

        if (stocktake.IsClosed)
        {
            return ServiceResult.Fail("Phiếu đã chốt, không được xóa.");
        }

        db.Stocktakes.Remove(stocktake);   // chi tiết tự xóa theo (ON DELETE CASCADE)

        try
        {
            db.SaveChanges();
            return ServiceResult.Ok($"Đã xóa phiếu kiểm kê nháp {stocktake.Code}.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không xóa được phiếu. Vui lòng thử lại.");
        }
    }

    // ===== Chốt phiếu: điều chỉnh tồn kho =====

    public ServiceResult Close(int stocktakeId)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();
        using var transaction = db.Database.BeginTransaction();

        try
        {
            // Chỉ chốt được phiếu còn nháp; 2 người bấm Chốt cùng lúc thì chỉ 1 người thành công.
            var changed = db.Stocktakes
                .Where(s => s.Id == stocktakeId && !s.IsClosed)
                .ExecuteUpdate(s => s
                    .SetProperty(x => x.IsClosed, true)
                    .SetProperty(x => x.ClosedAt, DateTime.Now));

            if (changed != 1)
            {
                return ServiceResult.Fail("Phiếu không tồn tại hoặc đã được chốt trước đó.");
            }

            var stocktake = db.Stocktakes
                .Include(s => s.Details)
                .ThenInclude(d => d.Product)
                .Single(s => s.Id == stocktakeId);

            if (stocktake.Details.Count == 0)
            {
                return ServiceResult.Fail("Phiếu kiểm kê không có mặt hàng nào.");
            }

            // Nếu sau lúc lập phiếu có nhập / xuất làm tồn thay đổi, số đếm không còn đúng nữa → không cho chốt.
            var changedProducts = stocktake.Details
                .Where(d => d.Product.Quantity != d.SystemQuantity)
                .Select(d => d.Product.Code)
                .ToList();

            if (changedProducts.Count > 0)
            {
                return ServiceResult.Fail(
                    $"Tồn kho của {string.Join(", ", changedProducts)} đã thay đổi sau khi lập phiếu (do nhập / xuất). " +
                    "Hãy xóa phiếu này và lập phiếu kiểm kê mới.");
            }

            var adjusted = 0;
            foreach (var detail in stocktake.Details.Where(d => d.Difference != 0))
            {
                detail.Product.Quantity = detail.ActualQuantity;
                adjusted++;
            }

            db.SaveChanges();
            transaction.Commit();
            return ServiceResult.Ok($"Đã chốt phiếu {stocktake.Code}: điều chỉnh tồn kho {adjusted} mặt hàng.");
        }
        // Mọi trường hợp return Fail / lỗi ở trên đều chưa Commit:
        // transaction bị hủy khi thoát hàm nên tồn kho và trạng thái phiếu giữ nguyên.
        catch (DbUpdateConcurrencyException)
        {
            return ServiceResult.Fail("Tồn kho vừa được người khác thay đổi. Vui lòng lập phiếu kiểm kê mới.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không chốt được phiếu. Dữ liệu chưa bị thay đổi.");
        }
    }

    // ===== Hàm phụ =====

    private static string? Validate(string? note, IReadOnlyCollection<StocktakeLine> lines)
    {
        if (note is not null && note.Length > MaxNoteLength) return $"Ghi chú tối đa {MaxNoteLength} ký tự.";
        if (lines.Count == 0) return "Phiếu kiểm kê phải có ít nhất 1 mặt hàng.";
        if (lines.Select(l => l.ProductId).Distinct().Count() != lines.Count) return "Một mặt hàng chỉ được có 1 dòng trong phiếu.";

        var negative = lines.FirstOrDefault(l => l.ActualQuantity < 0);
        if (negative is not null) return $"Số thực tế của {negative.ProductCode} không được âm.";

        var noReason = lines.FirstOrDefault(l => l.Difference != 0 && string.IsNullOrWhiteSpace(l.Reason));
        if (noReason is not null) return $"Mặt hàng {noReason.ProductCode} có chênh lệch {noReason.Difference:+#;-#}: vui lòng ghi lý do.";

        var longReason = lines.FirstOrDefault(l => l.Reason is not null && l.Reason.Trim().Length > MaxReasonLength);
        if (longReason is not null) return $"Lý do của {longReason.ProductCode} tối đa {MaxReasonLength} ký tự.";

        return null;
    }

    private static StocktakeDetail ToDetail(StocktakeLine line) => new()
    {
        ProductId = line.ProductId,
        SystemQuantity = line.SystemQuantity,
        ActualQuantity = line.ActualQuantity,
        Reason = Clean(line.Reason),
    };

    private static string? Clean(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();

    /// <summary>Sinh số phiếu tiếp theo: KK0001, KK0002, ...</summary>
    private static string NextCode(AppDbContext db)
    {
        var codes = db.Stocktakes.AsNoTracking()
            .Where(s => s.Code.StartsWith(CodePrefix))
            .Select(s => s.Code)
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
        if (!Permissions.CanAccess(current.RoleCode, AppModule.Stocktake))
        {
            throw new UnauthorizedAccessException("Bạn không có quyền kiểm kê.");
        }

        return current;
    }
}
