/* =====================================================================
   PHẦN 3/5 – NHẬP KHO
   Người phụ trách: Vương Quốc Đức
   Bảng: Suppliers, ImportReceipts, ImportReceiptDetails
   Code C# tương ứng: DAL/Entities/Supplier.cs, ImportReceipt.cs · DAL/Configurations/InboundConfigurations.cs
   Cần chạy trước: Khang (file 1), Thuận (file 2).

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

/* Kiểm tra bảng của người khác mà phần này phụ thuộc (khóa ngoại) */
IF OBJECT_ID(N'dbo.Products', N'U') IS NULL OR OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    RAISERROR(N'Chưa có bảng Products, Users. Hãy chạy file của Khang (file 1) và Thuận (file 2) trước, rồi chạy lại file này.', 16, 1);
    SET NOEXEC ON;
END
GO

IF OBJECT_ID(N'dbo.Suppliers', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Suppliers] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(20) NOT NULL,
        [Name] nvarchar(200) NOT NULL,
        [Phone] nvarchar(20) NULL,
        [Email] nvarchar(100) NULL,
        [Address] nvarchar(300) NULL,
        CONSTRAINT [PK_Suppliers] PRIMARY KEY ([Id])
    );
    PRINT N'Đã tạo bảng Suppliers.';
END
ELSE
    PRINT N'Bảng Suppliers đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Suppliers_Code' AND [object_id] = OBJECT_ID(N'dbo.Suppliers'))
    CREATE UNIQUE INDEX [IX_Suppliers_Code] ON [dbo].[Suppliers] ([Code]);
GO

IF OBJECT_ID(N'dbo.ImportReceipts', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[ImportReceipts] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(20) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [SupplierId] int NOT NULL,
        [CreatedById] int NOT NULL,
        [TotalAmount] decimal(18,2) NOT NULL,
        [Note] nvarchar(500) NULL,
        CONSTRAINT [PK_ImportReceipts] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ImportReceipts_Suppliers_SupplierId] FOREIGN KEY ([SupplierId]) REFERENCES [dbo].[Suppliers] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ImportReceipts_Users_CreatedById] FOREIGN KEY ([CreatedById]) REFERENCES [dbo].[Users] ([Id]) ON DELETE NO ACTION
    );
    PRINT N'Đã tạo bảng ImportReceipts.';
END
ELSE
    PRINT N'Bảng ImportReceipts đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ImportReceipts_Code' AND [object_id] = OBJECT_ID(N'dbo.ImportReceipts'))
    CREATE UNIQUE INDEX [IX_ImportReceipts_Code] ON [dbo].[ImportReceipts] ([Code]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ImportReceipts_CreatedById' AND [object_id] = OBJECT_ID(N'dbo.ImportReceipts'))
    CREATE INDEX [IX_ImportReceipts_CreatedById] ON [dbo].[ImportReceipts] ([CreatedById]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ImportReceipts_SupplierId' AND [object_id] = OBJECT_ID(N'dbo.ImportReceipts'))
    CREATE INDEX [IX_ImportReceipts_SupplierId] ON [dbo].[ImportReceipts] ([SupplierId]);
GO

IF OBJECT_ID(N'dbo.ImportReceiptDetails', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[ImportReceiptDetails] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [ImportReceiptId] int NOT NULL,
        [ProductId] int NOT NULL,
        [Quantity] int NOT NULL,
        [UnitPrice] decimal(18,2) NOT NULL,
        CONSTRAINT [PK_ImportReceiptDetails] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_ImportReceiptDetails_Quantity_Positive] CHECK ([Quantity] > 0),
        CONSTRAINT [FK_ImportReceiptDetails_ImportReceipts_ImportReceiptId] FOREIGN KEY ([ImportReceiptId]) REFERENCES [dbo].[ImportReceipts] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_ImportReceiptDetails_Products_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [dbo].[Products] ([Id]) ON DELETE NO ACTION
    );
    PRINT N'Đã tạo bảng ImportReceiptDetails.';
END
ELSE
    PRINT N'Bảng ImportReceiptDetails đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ImportReceiptDetails_ImportReceiptId' AND [object_id] = OBJECT_ID(N'dbo.ImportReceiptDetails'))
    CREATE INDEX [IX_ImportReceiptDetails_ImportReceiptId] ON [dbo].[ImportReceiptDetails] ([ImportReceiptId]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ImportReceiptDetails_ProductId' AND [object_id] = OBJECT_ID(N'dbo.ImportReceiptDetails'))
    CREATE INDEX [IX_ImportReceiptDetails_ProductId] ON [dbo].[ImportReceiptDetails] ([ProductId]);
GO

/* Dữ liệu mẫu: nhà cung cấp */
INSERT INTO [dbo].[Suppliers] ([Code], [Name], [Phone], [Email], [Address])
SELECT v.[Code], v.[Name], v.[Phone], v.[Email], v.[Address]
FROM (VALUES
    (N'NCC01', N'Nhà cung cấp mẫu A', N'0900000001', N'ncc.a@example.com', N'Quận 1, TP. Hồ Chí Minh'),
    (N'NCC02', N'Nhà cung cấp mẫu B', N'0900000002', N'ncc.b@example.com', N'Cầu Giấy, Hà Nội')
) AS v([Code], [Name], [Phone], [Email], [Address])
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[Suppliers] s WHERE s.[Code] = v.[Code]);
GO

/* Dữ liệu mẫu: phiếu nhập PN0001 – lưu phiếu, chi tiết và cộng tồn kho trong CÙNG một transaction (Chú ý 1) */
DECLARE @admin int = (SELECT TOP 1 [Id] FROM [dbo].[Users] WHERE [RoleId] = 1 ORDER BY [Id]),
        @ncc int   = (SELECT [Id] FROM [dbo].[Suppliers] WHERE [Code] = N'NCC01'),
        @pn int;

IF EXISTS (SELECT 1 FROM [dbo].[ImportReceipts] WHERE [Code] = N'PN0001')
    PRINT N'Phiếu nhập PN0001 đã có sẵn.';
ELSE IF @admin IS NULL OR @ncc IS NULL
    PRINT N'Bỏ qua phiếu nhập mẫu: chưa có tài khoản admin (file 1) hoặc nhà cung cấp NCC01.';
ELSE IF (SELECT COUNT(*) FROM [dbo].[Products] WHERE [Code] IN (N'SP001', N'SP002', N'SP003', N'SP004')) < 4
    PRINT N'Bỏ qua phiếu nhập mẫu: chưa có sản phẩm mẫu SP001–SP004 (file 2 của Thuận).';
ELSE
BEGIN
    BEGIN TRANSACTION;

    INSERT INTO [dbo].[ImportReceipts] ([Code], [CreatedAt], [SupplierId], [CreatedById], [TotalAmount], [Note])
    VALUES (N'PN0001', SYSDATETIME(), @ncc, @admin, 0, N'Phiếu nhập mẫu tạo bằng script');
    SET @pn = SCOPE_IDENTITY();

    INSERT INTO [dbo].[ImportReceiptDetails] ([ImportReceiptId], [ProductId], [Quantity], [UnitPrice])
    SELECT @pn, p.[Id], v.[SoLuong], p.[ImportPrice]
    FROM (VALUES (N'SP001', 20), (N'SP002', 2), (N'SP003', 15), (N'SP004', 30)) AS v([Code], [SoLuong])
    JOIN [dbo].[Products] p ON p.[Code] = v.[Code];

    UPDATE [dbo].[ImportReceipts]
    SET [TotalAmount] = (SELECT SUM([Quantity] * [UnitPrice]) FROM [dbo].[ImportReceiptDetails] WHERE [ImportReceiptId] = @pn)
    WHERE [Id] = @pn;

    UPDATE p SET p.[Quantity] = p.[Quantity] + d.[Quantity]
    FROM [dbo].[Products] p JOIN [dbo].[ImportReceiptDetails] d ON d.[ProductId] = p.[Id]
    WHERE d.[ImportReceiptId] = @pn;

    COMMIT;
    PRINT N'Đã tạo phiếu nhập PN0001 và cộng tồn kho.';
END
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
IF OBJECT_ID(N'dbo.Suppliers', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.ImportReceipts', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.ImportReceiptDetails', N'U') IS NOT NULL
    EXEC (N'SELECT N''Suppliers'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Suppliers]
UNION ALL SELECT N''ImportReceipts'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[ImportReceipts]
UNION ALL SELECT N''ImportReceiptDetails'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[ImportReceiptDetails];');
GO
