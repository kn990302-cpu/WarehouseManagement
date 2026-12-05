namespace WarehouseManagement.DAL.Entities;

// Người phụ trách: Trần Thái Anh
public class Stocktake
{
    public int Id { get; set; }

    /// <summary>Số phiếu, ví dụ KK0001. Không được trùng.</summary>
    public string Code { get; set; } = string.Empty;

    public DateTime CreatedAt { get; set; } = DateTime.Now;

    public int CreatedById { get; set; }
    public User CreatedBy { get; set; } = null!;

    /// <summary>
    /// false = phiếu nháp (chưa ảnh hưởng tồn kho, còn sửa / xóa được).
    /// true  = đã chốt: tồn kho đã được điều chỉnh theo số đếm thực tế, phiếu bị khóa.
    /// </summary>
    public bool IsClosed { get; set; }

    /// <summary>Thời điểm chốt phiếu (dùng cho báo cáo nhập – xuất – tồn theo kỳ).</summary>
    public DateTime? ClosedAt { get; set; }

    public string? Note { get; set; }

    public ICollection<StocktakeDetail> Details { get; set; } = new List<StocktakeDetail>();
}

public class StocktakeDetail
{
    public int Id { get; set; }

    public int StocktakeId { get; set; }
    public Stocktake Stocktake { get; set; } = null!;

    public int ProductId { get; set; }
    public Product Product { get; set; } = null!;

    /// <summary>Số lượng theo hệ thống tại thời điểm lập phiếu kiểm kê.</summary>
    public int SystemQuantity { get; set; }

    /// <summary>Số lượng đếm thực tế.</summary>
    public int ActualQuantity { get; set; }

    /// <summary>Chênh lệch = Thực tế - Hệ thống.</summary>
    public int Difference => ActualQuantity - SystemQuantity;

    public string? Reason { get; set; }
}
