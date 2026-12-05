using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WarehouseManagement.DAL.Migrations
{
    // Người phụ trách: Trần Thái Anh
    /// <summary>Thêm trạng thái "đã chốt" và thời điểm chốt cho phiếu kiểm kê.</summary>
    public partial class Stocktake_Status : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<DateTime>(
                name: "ClosedAt",
                table: "Stocktakes",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<bool>(
                name: "IsClosed",
                table: "Stocktakes",
                type: "bit",
                nullable: false,
                defaultValue: false);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "ClosedAt",
                table: "Stocktakes");

            migrationBuilder.DropColumn(
                name: "IsClosed",
                table: "Stocktakes");
        }
    }
}
