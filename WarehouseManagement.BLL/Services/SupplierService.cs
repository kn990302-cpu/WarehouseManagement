using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Vương Quốc Đức

/// <summary>Một dòng trong danh sách nhà cung cấp.</summary>
public sealed record SupplierItem(int Id, string Code, string Name, string? Phone, string? Email, string? Address);

/// <summary>Thêm / sửa / xóa / tìm nhà cung cấp. Cần quyền AppModule.Suppliers.</summary>
public class SupplierService
{
    private static readonly Regex PhonePattern = new(@"^[0-9+\-\s().]{8,20}$");
    private static readonly Regex EmailPattern = new(@"^[^@\s]+@[^@\s]+\.[^@\s]+$");

    public List<SupplierItem> GetAll(string? keyword = null)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var query = db.Suppliers.AsNoTracking();

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var k = keyword.Trim();
            query = query.Where(s => s.Code.Contains(k) || s.Name.Contains(k) || (s.Phone != null && s.Phone.Contains(k)));
        }

        return query
            .OrderBy(s => s.Code)
            .Select(s => new SupplierItem(s.Id, s.Code, s.Name, s.Phone, s.Email, s.Address))
            .ToList();
    }

    public ServiceResult Create(string code, string name, string? phone, string? email, string? address)
    {
        RequirePermission();
        var input = Normalize(code, name, phone, email, address);
        if (Validate(input) is { } error)
        {
            return ServiceResult.Fail(error);
        }

        using var db = DbContextProvider.Create();

        if (db.Suppliers.Any(s => s.Code == input.Code))
        {
            return ServiceResult.Fail($"Mã nhà cung cấp '{input.Code}' đã tồn tại.");
        }

        db.Suppliers.Add(new Supplier
        {
            Code = input.Code,
            Name = input.Name,
            Phone = input.Phone,
            Email = input.Email,
            Address = input.Address,
        });

        return SaveChanges(db, $"Đã thêm nhà cung cấp {input.Code}.", input.Code);
    }

    public ServiceResult Update(int id, string code, string name, string? phone, string? email, string? address)
    {
        RequirePermission();
        var input = Normalize(code, name, phone, email, address);
        if (Validate(input) is { } error)
        {
            return ServiceResult.Fail(error);
        }

        using var db = DbContextProvider.Create();

        var supplier = db.Suppliers.FirstOrDefault(s => s.Id == id);
        if (supplier is null)
        {
            return ServiceResult.Fail("Nhà cung cấp không còn tồn tại. Hãy bấm Làm mới.");
        }

        if (db.Suppliers.Any(s => s.Code == input.Code && s.Id != id))
        {
            return ServiceResult.Fail($"Mã nhà cung cấp '{input.Code}' đã tồn tại.");
        }

        supplier.Code = input.Code;
        supplier.Name = input.Name;
        supplier.Phone = input.Phone;
        supplier.Email = input.Email;
        supplier.Address = input.Address;

        return SaveChanges(db, $"Đã cập nhật nhà cung cấp {input.Code}.", input.Code);
    }

    public ServiceResult Delete(int id)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var supplier = db.Suppliers.FirstOrDefault(s => s.Id == id);
        if (supplier is null)
        {
            return ServiceResult.Fail("Nhà cung cấp không còn tồn tại. Hãy bấm Làm mới.");
        }

        // Giữ lịch sử: nhà cung cấp đã có phiếu nhập thì không được xóa
        if (db.ImportReceipts.Any(r => r.SupplierId == id))
        {
            return ServiceResult.Fail($"Không xóa được: nhà cung cấp {supplier.Code} đã có phiếu nhập.");
        }

        db.Suppliers.Remove(supplier);
        return SaveChanges(db, $"Đã xóa nhà cung cấp {supplier.Code}.", supplier.Code);
    }

    // ===== Hàm phụ =====

    private sealed record SupplierInput(string Code, string Name, string? Phone, string? Email, string? Address);

    /// <summary>Bỏ khoảng trắng thừa; ô để trống thì lưu NULL.</summary>
    private static SupplierInput Normalize(string code, string name, string? phone, string? email, string? address)
    {
        static string? Clean(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();
        return new SupplierInput(
            (code ?? string.Empty).Trim().ToUpperInvariant(),
            (name ?? string.Empty).Trim(),
            Clean(phone),
            Clean(email),
            Clean(address));
    }

    private static string? Validate(SupplierInput s)
    {
        if (s.Code.Length == 0) return "Vui lòng nhập mã nhà cung cấp.";
        if (s.Code.Length > 20) return "Mã nhà cung cấp tối đa 20 ký tự.";
        if (s.Code.Any(char.IsWhiteSpace)) return "Mã nhà cung cấp không được chứa khoảng trắng.";
        if (s.Name.Length == 0) return "Vui lòng nhập tên nhà cung cấp.";
        if (s.Name.Length > 200) return "Tên nhà cung cấp tối đa 200 ký tự.";
        if (s.Phone is not null && !PhonePattern.IsMatch(s.Phone)) return "Số điện thoại không hợp lệ (8–20 ký tự, chỉ gồm số và + - ( ) .).";
        if (s.Email is not null && (s.Email.Length > 100 || !EmailPattern.IsMatch(s.Email))) return "Email không hợp lệ.";
        if (s.Address is not null && s.Address.Length > 300) return "Địa chỉ tối đa 300 ký tự.";
        return null;
    }

    /// <summary>Lưu và đổi lỗi của SQL Server thành thông báo dễ hiểu.</summary>
    private static ServiceResult SaveChanges(AppDbContext db, string successMessage, string code)
    {
        try
        {
            db.SaveChanges();
            return ServiceResult.Ok(successMessage);
        }
        catch (DbUpdateException ex) when (ex.InnerException is SqlException { Number: 2601 or 2627 })
        {
            // Hai người cùng thêm một mã trong cùng lúc: chỉ mục UNIQUE của database chặn lại
            return ServiceResult.Fail($"Mã nhà cung cấp '{code}' đã tồn tại.");
        }
        catch (DbUpdateException ex) when (ex.InnerException is SqlException { Number: 547 })
        {
            // Vi phạm khóa ngoại: có phiếu nhập vừa được tạo cho nhà cung cấp này
            return ServiceResult.Fail("Không xóa được: nhà cung cấp đang được dùng trong phiếu nhập.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không lưu được dữ liệu. Vui lòng thử lại.");
        }
    }

    private static void RequirePermission()
    {
        var current = UserSession.RequireUser();
        if (!Permissions.CanAccess(current.RoleCode, AppModule.Suppliers))
        {
            throw new UnauthorizedAccessException("Bạn không có quyền quản lý nhà cung cấp.");
        }
    }
}
