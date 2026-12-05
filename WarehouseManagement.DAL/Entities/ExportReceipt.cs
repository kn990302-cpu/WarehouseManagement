namespace WarehouseManagement.DAL.Entities;

// Người phụ trách: Cao Xuân Thành
public class ExportReceipt
{
    public int Id { get; set; }

    /// <summary>Số phiếu, ví dụ PX0001. Không được trùng.</summary>
    public string Code { get; set; } = string.Empty;

    public DateTime CreatedAt { get; set; } = DateTime.Now;

    public int CustomerId { get; set; }
    public Customer Customer { get; set; } = null!;

    /// <summary>Người lập phiếu.</summary>
    public int CreatedById { get; set; }
    public User CreatedBy { get; set; } = null!;

    /// <summary>
    /// false = phiếu nháp (chưa trừ tồn kho, còn sửa / xóa được).
    /// true  = đã xác nhận, đã trừ khỏi Product.Quantity, không sửa / xóa được nữa.
    /// </summary>
    public bool IsConfirmed { get; set; }

    public decimal TotalAmount { get; set; }
    public string? Note { get; set; }

    public ICollection<ExportReceiptDetail> Details { get; set; } = new List<ExportReceiptDetail>();
}

public class ExportReceiptDetail
{
    public int Id { get; set; }

    public int ExportReceiptId { get; set; }
    public ExportReceipt ExportReceipt { get; set; } = null!;

    public int ProductId { get; set; }
    public Product Product { get; set; } = null!;

    public int Quantity { get; set; }
    public decimal UnitPrice { get; set; }
}
