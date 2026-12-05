using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Võ Văn Thuận

public class UnitService
{
    // Lấy danh sách đơn vị tính
    public List<Unit> GetAll()
    {
        RequirePermission();

        using var db = DbContextProvider.Create();

        return db.Units
            .AsNoTracking()
            .OrderBy(u => u.Name)
            .ToList();
    }

    // Lấy đơn vị tính theo ID
    public Unit? GetById(int id)
    {
        RequirePermission();

        if (id <= 0)
            return null;

        using var db = DbContextProvider.Create();

        return db.Units
            .AsNoTracking()
            .FirstOrDefault(u => u.Id == id);
    }

    // Thêm đơn vị tính
    public ServiceResult Create(string? name)
    {
        RequirePermission();

        name = name?.Trim();

        if (string.IsNullOrWhiteSpace(name))
            return ServiceResult.Fail("Vui lòng nhập tên đơn vị tính.");

        if (name.Length > 100)
            return ServiceResult.Fail("Tên đơn vị tính tối đa 100 ký tự.");

        using var db = DbContextProvider.Create();

        if (db.Units.Any(u => u.Name == name))
            return ServiceResult.Fail("Đơn vị tính đã tồn tại.");

        try
        {
            db.Units.Add(new Unit
            {
                Name = name
            });

            db.SaveChanges();

            return ServiceResult.Ok("Thêm đơn vị tính thành công.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể thêm đơn vị tính.");
        }
    }

    // Cập nhật đơn vị tính
    public ServiceResult Update(int id, string? name)
    {
        RequirePermission();

        if (id <= 0)
            return ServiceResult.Fail("ID đơn vị tính không hợp lệ.");

        name = name?.Trim();

        if (string.IsNullOrWhiteSpace(name) || name.Length > 100)
            return ServiceResult.Fail("Tên đơn vị tính phải từ 1 đến 100 ký tự.");

        using var db = DbContextProvider.Create();

        var unit = db.Units.FirstOrDefault(u => u.Id == id);

        if (unit is null)
            return ServiceResult.Fail("Không tìm thấy đơn vị tính.");

        if (db.Units.Any(u => u.Name == name && u.Id != id))
            return ServiceResult.Fail("Đơn vị tính đã tồn tại.");

        unit.Name = name;

        try
        {
            db.SaveChanges();
            return ServiceResult.Ok("Cập nhật đơn vị tính thành công.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể cập nhật đơn vị tính.");
        }
    }

    // Xóa đơn vị tính
    public ServiceResult Delete(int id)
    {
        RequirePermission();

        if (id <= 0)
            return ServiceResult.Fail("ID đơn vị tính không hợp lệ.");

        using var db = DbContextProvider.Create();

        var unit = db.Units.FirstOrDefault(u => u.Id == id);

        if (unit is null)
            return ServiceResult.Fail("Không tìm thấy đơn vị tính.");

        if (db.Products.Any(p => p.UnitId == id))
            return ServiceResult.Fail(
                "Không thể xóa đơn vị tính đang được sản phẩm sử dụng.");

        try
        {
            db.Units.Remove(unit);
            db.SaveChanges();

            return ServiceResult.Ok("Xóa đơn vị tính thành công.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không thể xóa đơn vị tính.");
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
