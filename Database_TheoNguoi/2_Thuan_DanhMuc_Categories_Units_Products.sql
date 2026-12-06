/* =====================================================================
   PHẦN 2/5 – DANH MỤC HÀNG HÓA
   Người phụ trách: Võ Văn Thuận
   Bảng: Categories, Units, Products
   Code C# tương ứng: DAL/Entities/Category.cs, Unit.cs, Product.cs · DAL/Configurations/CatalogConfigurations.cs
   Không cần file nào chạy trước.

   Cách chạy: kết nối (localdb)\MSSQLLocalDB (Windows Authentication) → mở file → Execute (F5).
   Chạy lại nhiều lần không sao: bảng / dữ liệu nào đã có thì tự bỏ qua.

   LƯU Ý: file này để tạo nhanh và xem database. Muốn THÊM / SỬA CỘT thì sửa entity C#
   rồi Add-Migration (Chú ý 5), không sửa bảng bằng SQL tay – nếu không app và database sẽ lệch nhau.
   ===================================================================== */

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF DB_ID(N'WarehouseManagementDb') IS NULL
BEGIN
    CREATE DATABASE [WarehouseManagementDb];
    PRINT N'Đã tạo database WarehouseManagementDb.';
END
GO

USE [WarehouseManagementDb];
GO

IF OBJECT_ID(N'[dbo].[__EFMigrationsHistory]') IS NULL
    CREATE TABLE [dbo].[__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
GO

IF OBJECT_ID(N'dbo.Categories', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Categories] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(20) NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        [Description] nvarchar(500) NULL,
        CONSTRAINT [PK_Categories] PRIMARY KEY ([Id])
    );
    PRINT N'Đã tạo bảng Categories.';
END
ELSE
    PRINT N'Bảng Categories đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Categories_Code' AND [object_id] = OBJECT_ID(N'dbo.Categories'))
    CREATE UNIQUE INDEX [IX_Categories_Code] ON [dbo].[Categories] ([Code]);
GO

IF OBJECT_ID(N'dbo.Units', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Units] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Name] nvarchar(50) NOT NULL,
        CONSTRAINT [PK_Units] PRIMARY KEY ([Id])
    );
    PRINT N'Đã tạo bảng Units.';
END
ELSE
    PRINT N'Bảng Units đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Units_Name' AND [object_id] = OBJECT_ID(N'dbo.Units'))
    CREATE UNIQUE INDEX [IX_Units_Name] ON [dbo].[Units] ([Name]);
GO

IF OBJECT_ID(N'dbo.Products', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Products] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(30) NOT NULL,
        [Name] nvarchar(200) NOT NULL,
        [CategoryId] int NOT NULL,
        [UnitId] int NOT NULL,
        [Quantity] int NOT NULL,
        [MinQuantity] int NOT NULL,
        [ImportPrice] decimal(18,2) NOT NULL,
        [ExportPrice] decimal(18,2) NOT NULL,
        [IsActive] bit NOT NULL,
        [RowVersion] rowversion NOT NULL,
        CONSTRAINT [PK_Products] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_Products_MinQuantity_NonNegative] CHECK ([MinQuantity] >= 0),
        CONSTRAINT [CK_Products_Quantity_NonNegative] CHECK ([Quantity] >= 0),
        CONSTRAINT [FK_Products_Categories_CategoryId] FOREIGN KEY ([CategoryId]) REFERENCES [dbo].[Categories] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_Products_Units_UnitId] FOREIGN KEY ([UnitId]) REFERENCES [dbo].[Units] ([Id]) ON DELETE NO ACTION
    );
    PRINT N'Đã tạo bảng Products.';
END
ELSE
    PRINT N'Bảng Products đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Products_CategoryId' AND [object_id] = OBJECT_ID(N'dbo.Products'))
    CREATE INDEX [IX_Products_CategoryId] ON [dbo].[Products] ([CategoryId]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Products_Code' AND [object_id] = OBJECT_ID(N'dbo.Products'))
    CREATE UNIQUE INDEX [IX_Products_Code] ON [dbo].[Products] ([Code]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Products_UnitId' AND [object_id] = OBJECT_ID(N'dbo.Products'))
    CREATE INDEX [IX_Products_UnitId] ON [dbo].[Products] ([UnitId]);
GO

/* Dữ liệu mẫu: loại hàng, đơn vị tính, sản phẩm (tồn = 0; tồn chỉ tăng qua phiếu nhập của Đức) */
INSERT INTO [dbo].[Categories] ([Code], [Name], [Description])
SELECT v.[Code], v.[Name], v.[Description]
FROM (VALUES
    (N'DM01', N'Thiết bị điện tử', N'Chuột, bàn phím, tai nghe'),
    (N'DM02', N'Văn phòng phẩm',   N'Giấy, bút, sổ'),
    (N'DM03', N'Thực phẩm khô',    N'Mì gói, đồ hộp')
) AS v([Code], [Name], [Description])
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[Categories] c WHERE c.[Code] = v.[Code]);

INSERT INTO [dbo].[Units] ([Name])
SELECT v.[Name]
FROM (VALUES (N'Cái'), (N'Hộp'), (N'Thùng'), (N'Ram')) AS v([Name])
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[Units] u WHERE u.[Name] = v.[Name]);

INSERT INTO [dbo].[Products] ([Code], [Name], [CategoryId], [UnitId], [Quantity], [MinQuantity], [ImportPrice], [ExportPrice], [IsActive])
SELECT v.[Code], v.[Name], c.[Id], u.[Id], 0, v.[MinQ], v.[GiaNhap], v.[GiaXuat], 1
FROM (VALUES
    (N'SP001', N'Chuột không dây',       N'DM01', N'Cái',   5,  150000, 200000),
    (N'SP002', N'Bàn phím cơ',           N'DM01', N'Cái',   3,  450000, 590000),
    (N'SP003', N'Giấy A4 70gsm',         N'DM02', N'Ram',   10,  65000,  80000),
    (N'SP004', N'Bút bi xanh',           N'DM02', N'Hộp',   10,  40000,  55000),
    (N'SP005', N'Mì gói (thùng 30 gói)', N'DM03', N'Thùng', 5,  110000, 135000)
) AS v([Code], [Name], [MaDanhMuc], [DonVi], [MinQ], [GiaNhap], [GiaXuat])
JOIN [dbo].[Categories] c ON c.[Code] = v.[MaDanhMuc]
JOIN [dbo].[Units] u ON u.[Name] = v.[DonVi]
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[Products] p WHERE p.[Code] = v.[Code]);

PRINT N'Đã kiểm tra / thêm dữ liệu mẫu danh mục hàng hóa.';
GO

SET NOEXEC OFF;
GO

/* Khi đủ 13 bảng thì ghi lịch sử migration, để app chạy sau đó không tạo lại bảng */
DECLARE @SoBang int = CASE WHEN OBJECT_ID(N'dbo.Roles', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.Users', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.Categories', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.Units', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.Products', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.Suppliers', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.ImportReceipts', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.ImportReceiptDetails', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.Customers', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.ExportReceipts', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.ExportReceiptDetails', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.Stocktakes', N'U') IS NOT NULL THEN 1 ELSE 0 END + CASE WHEN OBJECT_ID(N'dbo.StocktakeDetails', N'U') IS NOT NULL THEN 1 ELSE 0 END;
IF @SoBang = 13
BEGIN
    IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261103084028_InitialCreate')
    BEGIN
        INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261103084028_InitialCreate', N'10.0.0');
        PRINT N'Đã đủ 13 bảng – đã ghi lịch sử migration InitialCreate.';
    END
END
ELSE
    PRINT N'Database mới có ' + CAST(@SoBang AS nvarchar(2)) + N'/13 bảng – chạy tiếp file của các thành viên còn lại.';
GO

/* ---------- Migration Inbound_Status (Đức): cột IsConfirmed của phiếu nhập ---------- */
IF OBJECT_ID(N'dbo.ImportReceipts', N'U') IS NOT NULL
   AND EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261103084028_InitialCreate')
BEGIN
    IF COL_LENGTH(N'dbo.ImportReceipts', N'IsConfirmed') IS NULL
    BEGIN
        ALTER TABLE [dbo].[ImportReceipts] ADD [IsConfirmed] bit NOT NULL DEFAULT CAST(0 AS bit);
        -- Phiếu có từ trước (chỉ có thể là dữ liệu mẫu, đã cộng tồn kho) coi như đã xác nhận
        EXEC (N'UPDATE [dbo].[ImportReceipts] SET [IsConfirmed] = 1;');
        PRINT N'Đã thêm cột IsConfirmed cho bảng ImportReceipts.';
    END

    IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261106091500_Inbound_Status')
        INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261106091500_Inbound_Status', N'10.0.0');

    -- Phiếu nhập mẫu của script đã cộng tồn kho nên phải ở trạng thái "đã xác nhận"
    EXEC (N'UPDATE [dbo].[ImportReceipts] SET [IsConfirmed] = 1 WHERE [Note] = N''Phiếu nhập mẫu tạo bằng script'' AND [IsConfirmed] = 0;');
END
GO

/* ---------- Migration UpdateProductCatalog (Thuận): giá nhập, giá xuất không âm ---------- */
IF OBJECT_ID(N'dbo.Products', N'U') IS NOT NULL
   AND EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261103084028_InitialCreate')
BEGIN
    IF OBJECT_ID(N'dbo.CK_Products_ImportPrice_NonNegative', N'C') IS NULL
        ALTER TABLE [dbo].[Products] ADD CONSTRAINT [CK_Products_ImportPrice_NonNegative] CHECK ([ImportPrice] >= 0);

    IF OBJECT_ID(N'dbo.CK_Products_ExportPrice_NonNegative', N'C') IS NULL
        ALTER TABLE [dbo].[Products] ADD CONSTRAINT [CK_Products_ExportPrice_NonNegative] CHECK ([ExportPrice] >= 0);

    IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261113064714_UpdateProductCatalog')
        INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261113064714_UpdateProductCatalog', N'10.0.0');
END
GO

/* ---------- Migration SyncCatalogColumnLengths (Thuận): tăng độ dài cột Categories, Units ---------- */
IF OBJECT_ID(N'dbo.Categories', N'U') IS NOT NULL
   AND EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261103084028_InitialCreate')
   AND NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261205050555_SyncCatalogColumnLengths')
BEGIN
    -- Cột có chỉ mục UNIQUE phải bỏ chỉ mục trước khi đổi độ dài, rồi tạo lại
    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Units_Name' AND object_id = OBJECT_ID(N'dbo.Units'))
        DROP INDEX [IX_Units_Name] ON [dbo].[Units];
    ALTER TABLE [dbo].[Units] ALTER COLUMN [Name] nvarchar(100) NOT NULL;
    CREATE UNIQUE INDEX [IX_Units_Name] ON [dbo].[Units] ([Name]);

    ALTER TABLE [dbo].[Categories] ALTER COLUMN [Name] nvarchar(200) NOT NULL;
    ALTER TABLE [dbo].[Categories] ALTER COLUMN [Description] nvarchar(1000) NULL;

    IF EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Categories_Code' AND object_id = OBJECT_ID(N'dbo.Categories'))
        DROP INDEX [IX_Categories_Code] ON [dbo].[Categories];
    ALTER TABLE [dbo].[Categories] ALTER COLUMN [Code] nvarchar(40) NOT NULL;
    CREATE UNIQUE INDEX [IX_Categories_Code] ON [dbo].[Categories] ([Code]);

    INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261205050555_SyncCatalogColumnLengths', N'10.0.0');
    PRINT N'Đã đổi độ dài cột Categories, Units theo migration của Thuận.';
END
GO

/* ---------- Migration Stocktake_Status (Thái Anh): trạng thái chốt của phiếu kiểm kê ---------- */
IF OBJECT_ID(N'dbo.Stocktakes', N'U') IS NOT NULL
   AND EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261106091500_Inbound_Status')
BEGIN
    IF COL_LENGTH(N'dbo.Stocktakes', N'ClosedAt') IS NULL
        ALTER TABLE [dbo].[Stocktakes] ADD [ClosedAt] datetime2 NULL;

    IF COL_LENGTH(N'dbo.Stocktakes', N'IsClosed') IS NULL
    BEGIN
        ALTER TABLE [dbo].[Stocktakes] ADD [IsClosed] bit NOT NULL DEFAULT CAST(0 AS bit);
        PRINT N'Đã thêm cột IsClosed, ClosedAt cho bảng Stocktakes.';
    END

    IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261205060000_Stocktake_Status')
        INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261205060000_Stocktake_Status', N'10.0.0');
END
GO

/* ---------- Migration Outbound_Status (Thành): trạng thái xác nhận của phiếu xuất ---------- */
IF OBJECT_ID(N'dbo.ExportReceipts', N'U') IS NOT NULL
   AND EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261205060000_Stocktake_Status')
BEGIN
    IF COL_LENGTH(N'dbo.ExportReceipts', N'IsConfirmed') IS NULL
    BEGIN
        ALTER TABLE [dbo].[ExportReceipts] ADD [IsConfirmed] bit NOT NULL DEFAULT CAST(0 AS bit);
        -- Phiếu có từ trước (chỉ có thể là dữ liệu mẫu, đã trừ tồn kho) coi như đã xác nhận
        EXEC (N'UPDATE [dbo].[ExportReceipts] SET [IsConfirmed] = 1;');
        PRINT N'Đã thêm cột IsConfirmed cho bảng ExportReceipts.';
    END

    IF NOT EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261205071500_Outbound_Status')
        INSERT INTO [dbo].[__EFMigrationsHistory] ([MigrationId], [ProductVersion]) VALUES (N'20261205071500_Outbound_Status', N'10.0.0');

    -- Phiếu xuất mẫu của script đã trừ tồn kho nên phải ở trạng thái "đã xác nhận"
    EXEC (N'UPDATE [dbo].[ExportReceipts] SET [IsConfirmed] = 1 WHERE [Note] = N''Phiếu xuất mẫu tạo bằng script'' AND [IsConfirmed] = 0;');
END
GO


/* Kiểm tra nhanh bảng của phần này */
IF OBJECT_ID(N'dbo.Categories', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.Units', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.Products', N'U') IS NOT NULL
    EXEC (N'SELECT N''Categories'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Categories]
UNION ALL SELECT N''Units'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Units]
UNION ALL SELECT N''Products'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Products];');
GO
