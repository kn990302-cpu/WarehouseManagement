namespace WarehouseManagement.BLL.DTOs;

// Người phụ trách: Võ Văn Thuận

/// <summary>
/// Dữ liệu đầu vào khi cập nhật sản phẩm.
/// Không cho phép thay đổi số lượng tồn kho trực tiếp.
/// </summary>
public sealed record UpdateProductRequest(
    string Code,
    string Name,
    int CategoryId,
    int UnitId,
    decimal ImportPrice,
    decimal ExportPrice,
    int MinQuantity,
    byte[] RowVersion
);

