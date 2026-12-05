using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Võ Văn Thuận

public class CategoryService
{
    // Lấy danh sách danh mục
    public List<Category> GetAll()
    {
        RequirePermission();

        using var db = DbContextProvider.Create();

        return db.Categories
            .AsNoTracking()
            .OrderBy(c => c.Name)
            .ToList();
    }

    // Lấy danh mục theo ID
    public Category? GetById(int id)
    {
        RequirePermission();

        if (id <= 0)
            return null;

        using var db = DbContextProvider.Create();

        return db.Categories
            .AsNoTracking()
            .FirstOrDefault(c => c.Id == id);
    }

    // Thêm danh mục
    public ServiceResult Create(string? code, string? name, string? description)
    {
        RequirePermission();

        code = code?.Trim();
        name = name?.Trim();
        description = description?.Trim();

        if (string.IsNullOrWhiteSpace(code))
            return ServiceResult.Fail("Vui lòng nhập mã danh mục.");

        if (code.Length > 40)
            return ServiceResult.Fail("Mã danh mục tối đa 40 ký tự.");

        if (string.IsNullOrWhiteSpace(name))
            return ServiceResult.Fail("Vui lòng nhập tên danh mục.");

        if (name.Length > 200)
            return ServiceResult.Fail("Tên danh mục tối đa 200 ký tự.");

        if (description?.Length > 1000)
            return ServiceResult.Fail("Mô tả tối đa 1000 ký tự.");

        using var db = DbContextProvider.Create();

        if (db.Categories.Any(c => c.Code == code))
            return ServiceResult.Fail("Mã danh mục đã tồn tại.");

        try
        {
            db.Categories.Add(new Category
            {
                Code = code,
                Name = name,
                Description = string.IsNullOrWhiteSpace(description)
                    ? null
                    : description
            });

            db.SaveChanges();

            return ServiceResult.Ok("Thêm danh mục thành công.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể thêm danh mục. Vui lòng kiểm tra dữ liệu.");
        }
    }

    // Cập nhật danh mục
    public ServiceResult Update(int id, string? code, string? name, string? description)
    {
        RequirePermission();

        if (id <= 0)
            return ServiceResult.Fail("ID danh mục không hợp lệ.");

        code = code?.Trim();
        name = name?.Trim();
        description = description?.Trim();

        if (string.IsNullOrWhiteSpace(code) || code.Length > 40)
            return ServiceResult.Fail("Mã danh mục phải từ 1 đến 40 ký tự.");

        if (string.IsNullOrWhiteSpace(name) || name.Length > 200)
            return ServiceResult.Fail("Tên danh mục phải từ 1 đến 200 ký tự.");

        if (description?.Length > 1000)
            return ServiceResult.Fail("Mô tả tối đa 1000 ký tự.");

        using var db = DbContextProvider.Create();

        var category = db.Categories.FirstOrDefault(c => c.Id == id);

        if (category is null)
            return ServiceResult.Fail("Không tìm thấy danh mục.");

        if (db.Categories.Any(c => c.Code == code && c.Id != id))
            return ServiceResult.Fail("Mã danh mục đã tồn tại.");

        category.Code = code;
        category.Name = name;
        category.Description = string.IsNullOrWhiteSpace(description)
            ? null
            : description;

        try
        {
            db.SaveChanges();
            return ServiceResult.Ok("Cập nhật danh mục thành công.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể cập nhật danh mục.");
        }
    }

    // Xóa danh mục
    public ServiceResult Delete(int id)
    {
        RequirePermission();

        if (id <= 0)
            return ServiceResult.Fail("ID danh mục không hợp lệ.");

        using var db = DbContextProvider.Create();

        var category = db.Categories.FirstOrDefault(c => c.Id == id);

        if (category is null)
            return ServiceResult.Fail("Không tìm thấy danh mục.");

        if (db.Products.Any(p => p.CategoryId == id))
            return ServiceResult.Fail(
                "Không thể xóa danh mục đang được sản phẩm sử dụng.");

        try
        {
            db.Categories.Remove(category);
            db.SaveChanges();

            return ServiceResult.Ok("Xóa danh mục thành công.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể xóa danh mục.");
        }
    }

    // ===== Kiểm tra quyền (mọi hàm đều gọi trước khi làm) =====

    private static void RequirePermission()
    {
        var current = UserSession.RequireUser();
        if (!Permissions.CanAccess(current.RoleCode, AppModule.Products))
        {
            throw new UnauthorizedAccessException("Bạn không có quyền quản lý hàng hóa.");
        }
    }
}
