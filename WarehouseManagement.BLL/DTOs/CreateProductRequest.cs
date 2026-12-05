namespace WarehouseManagement.BLL.DTOs;

// Người phụ trách: Võ Văn Thuận

/// <summary>
/// Dữ liệu đầu vào khi tạo sản phẩm.
/// Không cho phép UI tự truyền số lượng tồn kho.
/// </summary>
public sealed record CreateProductRequest(
    string Code,
    string Name,
    int CategoryId,
    int UnitId,
    decimal ImportPrice,
    decimal ExportPrice,
    int MinQuantity
);
