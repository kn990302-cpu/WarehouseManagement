using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using WarehouseManagement.BLL.Auth;
using WarehouseManagement.BLL.Common;
using WarehouseManagement.BLL.Security;
using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Services;

// Người phụ trách: Cao Xuân Thành

/// <summary>Một dòng trong danh sách khách hàng.</summary>
public sealed record CustomerItem(int Id, string Code, string Name, string? Phone, string? Email, string? Address);

/// <summary>Thêm / sửa / xóa / tìm khách hàng. Cần quyền AppModule.Customers.</summary>
public class CustomerService
{
    private static readonly Regex PhonePattern = new(@"^[0-9+\-\s().]{8,20}$");
    private static readonly Regex EmailPattern = new(@"^[^@\s]+@[^@\s]+\.[^@\s]+$");

    public List<CustomerItem> GetAll(string? keyword = null)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var query = db.Customers.AsNoTracking();

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var k = keyword.Trim();
            query = query.Where(s => s.Code.Contains(k) || s.Name.Contains(k) || (s.Phone != null && s.Phone.Contains(k)));
        }

        return query
            .OrderBy(s => s.Code)
            .Select(s => new CustomerItem(s.Id, s.Code, s.Name, s.Phone, s.Email, s.Address))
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

        if (db.Customers.Any(s => s.Code == input.Code))
        {
            return ServiceResult.Fail($"Mã khách hàng '{input.Code}' đã tồn tại.");
        }

        db.Customers.Add(new Customer
        {
            Code = input.Code,
            Name = input.Name,
            Phone = input.Phone,
            Email = input.Email,
            Address = input.Address,
        });

        return SaveChanges(db, $"Đã thêm khách hàng {input.Code}.", input.Code);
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

        var customer = db.Customers.FirstOrDefault(s => s.Id == id);
        if (customer is null)
        {
            return ServiceResult.Fail("Khách hàng không còn tồn tại. Hãy bấm Làm mới.");
        }

        if (db.Customers.Any(s => s.Code == input.Code && s.Id != id))
        {
            return ServiceResult.Fail($"Mã khách hàng '{input.Code}' đã tồn tại.");
        }

        customer.Code = input.Code;
        customer.Name = input.Name;
        customer.Phone = input.Phone;
        customer.Email = input.Email;
        customer.Address = input.Address;

        return SaveChanges(db, $"Đã cập nhật khách hàng {input.Code}.", input.Code);
    }

    public ServiceResult Delete(int id)
    {
        RequirePermission();
        using var db = DbContextProvider.Create();

        var customer = db.Customers.FirstOrDefault(s => s.Id == id);
        if (customer is null)
        {
            return ServiceResult.Fail("Khách hàng không còn tồn tại. Hãy bấm Làm mới.");
        }

        // Giữ lịch sử: khách hàng đã có phiếu xuất thì không được xóa
        if (db.ExportReceipts.Any(r => r.CustomerId == id))
        {
            return ServiceResult.Fail($"Không xóa được: khách hàng {customer.Code} đã có phiếu xuất.");
        }

        db.Customers.Remove(customer);
        return SaveChanges(db, $"Đã xóa khách hàng {customer.Code}.", customer.Code);
    }

    // ===== Hàm phụ =====

    private sealed record CustomerInput(string Code, string Name, string? Phone, string? Email, string? Address);

    /// <summary>Bỏ khoảng trắng thừa; ô để trống thì lưu NULL.</summary>
    private static CustomerInput Normalize(string code, string name, string? phone, string? email, string? address)
    {
        static string? Clean(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();
        return new CustomerInput(
            (code ?? string.Empty).Trim().ToUpperInvariant(),
            (name ?? string.Empty).Trim(),
            Clean(phone),
            Clean(email),
            Clean(address));
    }

    private static string? Validate(CustomerInput s)
    {
        if (s.Code.Length == 0) return "Vui lòng nhập mã khách hàng.";
        if (s.Code.Length > 20) return "Mã khách hàng tối đa 20 ký tự.";
        if (s.Code.Any(char.IsWhiteSpace)) return "Mã khách hàng không được chứa khoảng trắng.";
        if (s.Name.Length == 0) return "Vui lòng nhập tên khách hàng.";
        if (s.Name.Length > 200) return "Tên khách hàng tối đa 200 ký tự.";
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
            return ServiceResult.Fail($"Mã khách hàng '{code}' đã tồn tại.");
        }
        catch (DbUpdateException ex) when (ex.InnerException is SqlException { Number: 547 })
        {
            // Vi phạm khóa ngoại: có phiếu xuất vừa được tạo cho khách hàng này
            return ServiceResult.Fail("Không xóa được: khách hàng đang được dùng trong phiếu xuất.");
        }
        catch (DbUpdateException)
        {
            return ServiceResult.Fail("Không lưu được dữ liệu. Vui lòng thử lại.");
        }
    }

    private static void RequirePermission()
    {
        var current = UserSession.RequireUser();
        if (!Permissions.CanAccess(current.RoleCode, AppModule.Customers))
        {
            throw new UnauthorizedAccessException("Bạn không có quyền quản lý khách hàng.");
        }
    }
}
