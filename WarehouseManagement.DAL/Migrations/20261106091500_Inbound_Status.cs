using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WarehouseManagement.DAL.Migrations
{
    // Người phụ trách: Vương Quốc Đức
    /// <summary>Thêm trạng thái "đã xác nhận" cho phiếu nhập (phiếu nháp → phiếu đã cộng tồn kho).</summary>
    public partial class Inbound_Status : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsConfirmed",
                table: "ImportReceipts",
                type: "bit",
                nullable: false,
                defaultValue: false);

            // Trước migration này chưa có khái niệm "phiếu nháp": phiếu nào đã có trong database
            // (dữ liệu mẫu tạo bằng script) đều đã được cộng tồn kho, nên đánh dấu là đã xác nhận
            // để không bị xác nhận và cộng tồn thêm lần nữa.
            migrationBuilder.Sql("UPDATE [ImportReceipts] SET [IsConfirmed] = 1;");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "IsConfirmed",
                table: "ImportReceipts");
        }
    }
}
