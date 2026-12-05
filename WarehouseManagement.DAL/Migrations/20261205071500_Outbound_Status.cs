using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WarehouseManagement.DAL.Migrations
{
    // Người phụ trách: Cao Xuân Thành
    /// <summary>Thêm trạng thái "đã xác nhận" cho phiếu xuất (phiếu nháp → phiếu đã trừ tồn kho).</summary>
    public partial class Outbound_Status : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsConfirmed",
                table: "ExportReceipts",
                type: "bit",
                nullable: false,
                defaultValue: false);

            // Giống phần Nhập kho: phiếu xuất nào có sẵn trước migration này (tạo bằng script)
            // được coi là đã xuất xong, đánh dấu đã xác nhận để không bị trừ tồn thêm lần nữa.
            migrationBuilder.Sql("UPDATE [ExportReceipts] SET [IsConfirmed] = 1;");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "IsConfirmed",
                table: "ExportReceipts");
        }
    }
}
