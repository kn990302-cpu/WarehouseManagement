using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.DTOs;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Võ Văn Thuận

/// <summary>
/// Một mặt hàng trong cửa sổ chọn hàng dùng chung (Nhập kho, Xuất kho).
/// </summary>
public sealed record ProductPickItem(
    int Id, string Code, string Name, string UnitName, int Stock, decimal ImportPrice, decimal ExportPrice)
{
    public string Display => $"{Code} – {Name}   (tồn {Stock} {UnitName})";
}

public class ProductService
{
    // ==========================================
    // 1. LẤY DANH SÁCH SẢN PHẨM
    // ==========================================
    public List<Product> GetAll()
    {
        RequirePermission(AppModule.Products);
        using var db = DbContextProvider.Create();

        return db.Products
            .AsNoTracking()
            .Include(p => p.Category)
            .Include(p => p.Unit)
            .OrderBy(p => p.Name)
            .ToList();
    }

    // ==========================================
    // 2. LẤY SẢN PHẨM THEO ID
    // ==========================================
    public Product? GetById(int id)
    {
        RequirePermission(AppModule.Products);

        if (id <= 0)
            return null;

        using var db = DbContextProvider.Create();

        return db.Products
            .AsNoTracking()
            .Include(p => p.Category)
            .Include(p => p.Unit)
            .FirstOrDefault(p => p.Id == id);
    }

    // ==========================================
    // 3. DANH SÁCH CHO CỬA SỔ CHỌN HÀNG (dùng chung cho Nhập kho, Xuất kho)
    // ==========================================
    /// <summary>Hàng đang kinh doanh, kèm tồn hiện tại và giá nhập / giá xuất để gợi ý đơn giá.</summary>
    public List<ProductPickItem> GetActiveForPicker()
    {
        // Người lập phiếu nhập hoặc phiếu xuất đều cần chọn hàng
        RequirePermission(AppModule.Products, AppModule.Import, AppModule.Export);
        using var db = DbContextProvider.Create();

        return db.Products
            .AsNoTracking()
            .Where(p => p.IsActive)
            .OrderBy(p => p.Code)
            .Select(p => new ProductPickItem(p.Id, p.Code, p.Name, p.Unit.Name, p.Quantity, p.ImportPrice, p.ExportPrice))
            .ToList();
    }

    // ==========================================
    // 4. THÊM SẢN PHẨM
    // ==========================================
    public ServiceResult Create(CreateProductRequest request)
    {
        RequirePermission(AppModule.Products);

        if (request is null)
            return ServiceResult.Fail("Dữ liệu không hợp lệ.");

        string code = (request.Code ?? string.Empty).Trim();
        string name = (request.Name ?? string.Empty).Trim();

        if (Validate(code, name, request.CategoryId, request.UnitId,
                request.ImportPrice, request.ExportPrice, request.MinQuantity) is { } error)
        {
            return ServiceResult.Fail(error);
        }

        using var db = DbContextProvider.Create();

        // Kiểm tra mã sản phẩm trùng
        if (db.Products.Any(p => p.Code == code))
            return ServiceResult.Fail($"Mã sản phẩm '{code}' đã tồn tại.");

        if (CheckReferences(db, request.CategoryId, request.UnitId) is { } refError)
            return ServiceResult.Fail(refError);

        var product = new Product
        {
            Code = code,
            Name = name,
            CategoryId = request.CategoryId,
            UnitId = request.UnitId,

            // Tồn kho ban đầu luôn bằng 0. Tồn chỉ thay đổi qua nhập kho, xuất kho, kiểm kê.
            Quantity = 0,

            MinQuantity = request.MinQuantity,
            ImportPrice = request.ImportPrice,
            ExportPrice = request.ExportPrice,
            IsActive = true
        };

        try
        {
            db.Products.Add(product);
            db.SaveChanges();

            return ServiceResult.Ok($"Đã thêm sản phẩm '{product.Name}' thành công.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail(
                "Không thể thêm sản phẩm. Vui lòng kiểm tra mã sản phẩm và dữ liệu liên quan.");
        }
    }

    // ==========================================
    // 5. CẬP NHẬT SẢN PHẨM
    // ==========================================
    public ServiceResult Update(int id, UpdateProductRequest request)
    {
        RequirePermission(AppModule.Products);

        if (request is null)
            return ServiceResult.Fail("Dữ liệu không hợp lệ.");

        if (id <= 0)
            return ServiceResult.Fail("ID sản phẩm không hợp lệ.");

        string code = (request.Code ?? string.Empty).Trim();
        string name = (request.Name ?? string.Empty).Trim();

        if (Validate(code, name, request.CategoryId, request.UnitId,
                request.ImportPrice, request.ExportPrice, request.MinQuantity) is { } error)
        {
            return ServiceResult.Fail(error);
        }

        // Kiểm tra RowVersion
        if (request.RowVersion is null || request.RowVersion.Length == 0)
            return ServiceResult.Fail("Thiếu thông tin phiên bản dữ liệu.");

        using var db = DbContextProvider.Create();

        var product = db.Products.FirstOrDefault(p => p.Id == id);

        if (product is null)
            return ServiceResult.Fail("Không tìm thấy sản phẩm.");

        // Kiểm tra mã trùng với sản phẩm khác
        if (db.Products.Any(p => p.Code == code && p.Id != id))
            return ServiceResult.Fail($"Mã sản phẩm '{code}' đã tồn tại.");

        if (CheckReferences(db, request.CategoryId, request.UnitId) is { } refError)
            return ServiceResult.Fail(refError);

        // Báo sớm nếu sản phẩm đã bị người khác sửa sau khi mở cửa sổ
        if (!product.RowVersion.SequenceEqual(request.RowVersion))
            return ServiceResult.Fail("Sản phẩm đã được người khác cập nhật. Vui lòng tải lại dữ liệu.");

        // Dùng RowVersion lúc người dùng mở cửa sổ làm giá trị gốc: nếu có người sửa
        // trong khoảng từ lúc kiểm tra ở trên đến lúc lưu, SQL Server vẫn chặn được
        // (SaveChanges ném DbUpdateConcurrencyException).
        db.Entry(product).Property(p => p.RowVersion).OriginalValue = request.RowVersion;

        // Cập nhật thông tin sản phẩm
        product.Code = code;
        product.Name = name;
        product.CategoryId = request.CategoryId;
        product.UnitId = request.UnitId;
        product.ImportPrice = request.ImportPrice;
        product.ExportPrice = request.ExportPrice;
        product.MinQuantity = request.MinQuantity;

        // Không thay đổi Quantity. RowVersion do SQL Server tự động cập nhật.

        try
        {
            db.SaveChanges();
            return ServiceResult.Ok("Cập nhật sản phẩm thành công.");
        }
        catch (DbUpdateConcurrencyException)
        {
            return ServiceResult.Fail("Dữ liệu đã thay đổi. Vui lòng tải lại sản phẩm.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể cập nhật sản phẩm. Vui lòng kiểm tra lại dữ liệu.");
        }
    }

    // ==========================================
    // 6. KÍCH HOẠT / NGỪNG KINH DOANH
    // ==========================================
    public ServiceResult SetActive(int id, bool isActive)
    {
        RequirePermission(AppModule.Products);

        if (id <= 0)
            return ServiceResult.Fail("ID sản phẩm không hợp lệ.");

        using var db = DbContextProvider.Create();

        var product = db.Products.FirstOrDefault(p => p.Id == id);

        if (product is null)
            return ServiceResult.Fail("Không tìm thấy sản phẩm.");

        if (product.IsActive == isActive)
        {
            return ServiceResult.Fail(
                isActive
                    ? "Sản phẩm đang hoạt động."
                    : "Sản phẩm đã ngừng hoạt động.");
        }

        product.IsActive = isActive;

        try
        {
            db.SaveChanges();

            return ServiceResult.Ok(
                isActive
                    ? "Đã kích hoạt sản phẩm."
                    : "Đã ngừng kinh doanh sản phẩm.");
        }
        catch (DbUpdateConcurrencyException)
        {
            return ServiceResult.Fail("Dữ liệu sản phẩm đã thay đổi. Vui lòng tải lại.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể thay đổi trạng thái sản phẩm.");
        }
    }

    // ==========================================
    // 7. HÀM PHỤ
    // ==========================================

    /// <summary>Kiểm tra dữ liệu nhập. Trả về thông báo lỗi, hoặc null nếu hợp lệ.</summary>
    private static string? Validate(
        string code, string name, int categoryId, int unitId,
        decimal importPrice, decimal exportPrice, int minQuantity)
    {
        if (string.IsNullOrWhiteSpace(code)) return "Vui lòng nhập mã sản phẩm.";
        if (code.Length > 30) return "Mã sản phẩm tối đa 30 ký tự.";
        if (string.IsNullOrWhiteSpace(name)) return "Vui lòng nhập tên sản phẩm.";
        if (name.Length > 200) return "Tên sản phẩm tối đa 200 ký tự.";
        if (categoryId <= 0) return "Vui lòng chọn danh mục.";
        if (unitId <= 0) return "Vui lòng chọn đơn vị tính.";
        if (importPrice < 0 || exportPrice < 0) return "Giá sản phẩm không được âm.";
        if (minQuantity < 0) return "Định mức tồn kho không được âm.";
        return null;
    }

    /// <summary>Kiểm tra danh mục và đơn vị tính còn tồn tại trong database.</summary>
    private static string? CheckReferences(AppDbContext db, int categoryId, int unitId)
    {
        if (!db.Categories.Any(c => c.Id == categoryId)) return "Danh mục không hợp lệ.";
        if (!db.Units.Any(u => u.Id == unitId)) return "Đơn vị tính không hợp lệ.";
        return null;
    }

    /// <summary>Người dùng phải có ít nhất một trong các quyền được liệt kê.</summary>
    private static void RequirePermission(params AppModule[] modules)
    {
        var current = UserSession.RequireUser();
        if (!modules.Any(m => Permissions.CanAccess(current.RoleCode, m)))
        {
            throw new UnauthorizedAccessException("Bạn không có quyền quản lý hàng hóa.");
        }
    }
}
