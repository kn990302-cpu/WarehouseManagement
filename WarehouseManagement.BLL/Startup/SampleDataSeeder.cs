using WarehouseManagement.DAL.Context;
using WarehouseManagement.DAL.Entities;

namespace WarehouseManagement.BLL.Startup;

// Người phụ trách: Nguyễn Bình Khang

/// <summary>
/// Thêm dữ liệu mẫu (loại hàng, đơn vị tính, sản phẩm, nhà cung cấp, khách hàng) khi database CÒN TRỐNG,
/// để máy nào chạy app lần đầu cũng có sẵn dữ liệu để thử các chức năng.
///
/// - Chỉ chạy khi chưa có loại hàng, đơn vị tính và sản phẩm nào → không bao giờ đè lên dữ liệu thật.
/// - Tồn kho ban đầu của mọi sản phẩm = 0 (đúng quy tắc: tồn chỉ tăng qua phiếu nhập đã xác nhận).
///   Muốn có tồn để thử Xuất kho / Kiểm kê thì lập và xác nhận một phiếu nhập trước.
/// - Mã và tên trùng với dữ liệu mẫu trong file TaoDatabase_WarehouseManagement.sql.
/// - Muốn tắt: đặt DatabaseInitializer.SeedSampleData = false.
/// </summary>
public static class SampleDataSeeder
{
    public static void SeedIfEmpty(AppDbContext db)
    {
        if (db.Categories.Any() || db.Units.Any() || db.Products.Any())
        {
            return;
        }

        // ===== Loại hàng =====
        var categories = new Dictionary<string, Category>
        {
            ["DM01"] = new() { Code = "DM01", Name = "Thiết bị điện tử", Description = "Chuột, bàn phím, tai nghe, phụ kiện máy tính" },
            ["DM02"] = new() { Code = "DM02", Name = "Văn phòng phẩm", Description = "Giấy, bút, sổ" },
            ["DM03"] = new() { Code = "DM03", Name = "Thực phẩm khô", Description = "Mì gói, đồ hộp, nước uống" },
            ["DM04"] = new() { Code = "DM04", Name = "Đồ gia dụng", Description = "Dụng cụ nhà bếp, vệ sinh" },
        };

        // ===== Đơn vị tính =====
        var units = new Dictionary<string, Unit>
        {
            ["Cái"] = new() { Name = "Cái" },
            ["Hộp"] = new() { Name = "Hộp" },
            ["Thùng"] = new() { Name = "Thùng" },
            ["Ram"] = new() { Name = "Ram" },
            ["Chai"] = new() { Name = "Chai" },
            ["Gói"] = new() { Name = "Gói" },
        };

        // ===== Sản phẩm: mã, tên, loại hàng, đơn vị, giá nhập, giá xuất, tồn tối thiểu =====
        var products = new (string Code, string Name, string Category, string Unit, decimal ImportPrice, decimal ExportPrice, int MinQuantity)[]
        {
            ("SP001", "Chuột không dây", "DM01", "Cái", 150_000, 200_000, 5),
            ("SP002", "Bàn phím cơ", "DM01", "Cái", 450_000, 590_000, 3),
            ("SP003", "Giấy A4 70gsm", "DM02", "Ram", 65_000, 80_000, 10),
            ("SP004", "Bút bi xanh", "DM02", "Hộp", 40_000, 55_000, 10),
            ("SP005", "Mì gói (thùng 30 gói)", "DM03", "Thùng", 110_000, 135_000, 5),
            ("SP006", "Tai nghe có dây", "DM01", "Cái", 120_000, 165_000, 5),
            ("SP007", "Ổ cắm điện 6 lỗ", "DM01", "Cái", 95_000, 130_000, 5),
            ("SP008", "Sổ tay A5 200 trang", "DM02", "Cái", 25_000, 35_000, 20),
            ("SP009", "Nước suối 500ml (thùng 24 chai)", "DM03", "Thùng", 85_000, 105_000, 10),
            ("SP010", "Dầu ăn 1 lít", "DM03", "Chai", 48_000, 60_000, 12),
            ("SP011", "Nồi inox 24cm", "DM04", "Cái", 180_000, 245_000, 2),
            ("SP012", "Khăn giấy rút", "DM04", "Gói", 18_000, 25_000, 30),
        };

        db.Categories.AddRange(categories.Values);
        db.Units.AddRange(units.Values);

        foreach (var p in products)
        {
            db.Products.Add(new Product
            {
                Code = p.Code,
                Name = p.Name,
                Category = categories[p.Category],
                Unit = units[p.Unit],
                ImportPrice = p.ImportPrice,
                ExportPrice = p.ExportPrice,
                MinQuantity = p.MinQuantity,
                Quantity = 0,
                IsActive = true,
            });
        }

        // ===== Nhà cung cấp, khách hàng (chỉ thêm khi bảng còn trống) =====
        if (!db.Suppliers.Any())
        {
            db.Suppliers.AddRange(
                new Supplier { Code = "NCC01", Name = "Nhà cung cấp mẫu A", Phone = "0900000001", Email = "ncc.a@example.com", Address = "Quận 1, TP. Hồ Chí Minh" },
                new Supplier { Code = "NCC02", Name = "Nhà cung cấp mẫu B", Phone = "0900000002", Email = "ncc.b@example.com", Address = "Cầu Giấy, Hà Nội" });
        }

        if (!db.Customers.Any())
        {
            db.Customers.AddRange(
                new Customer { Code = "KH01", Name = "Khách hàng mẫu 1", Phone = "0910000001", Email = "kh1@example.com", Address = "Thủ Đức, TP. Hồ Chí Minh" },
                new Customer { Code = "KH02", Name = "Khách hàng mẫu 2", Phone = "0910000002", Address = "Biên Hòa, Đồng Nai" });
        }

        // Một lần SaveChanges: thêm tất cả hoặc không thêm gì (EF tự bọc transaction)
        db.SaveChanges();
    }
}
