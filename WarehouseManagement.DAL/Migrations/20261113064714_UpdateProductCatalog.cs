using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace WarehouseManagement.DAL.Migrations
{
    /// <inheritdoc />
    public partial class UpdateProductCatalog : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddCheckConstraint(
                name: "CK_Products_ExportPrice_NonNegative",
                table: "Products",
                sql: "[ExportPrice] >= 0");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Products_ImportPrice_NonNegative",
                table: "Products",
                sql: "[ImportPrice] >= 0");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_Products_ExportPrice_NonNegative",
                table: "Products");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Products_ImportPrice_NonNegative",
                table: "Products");
        }
    }
}
