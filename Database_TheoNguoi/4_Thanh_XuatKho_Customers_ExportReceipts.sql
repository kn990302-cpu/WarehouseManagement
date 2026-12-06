/* =====================================================================
   PHẦN 4/5 – XUẤT KHO
   Người phụ trách: Cao Xuân Thành
   Bảng: Customers, ExportReceipts, ExportReceiptDetails
   Code C# tương ứng: DAL/Entities/Customer.cs, ExportReceipt.cs · DAL/Configurations/OutboundConfigurations.cs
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

IF OBJECT_ID(N'dbo.Customers', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Customers] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(20) NOT NULL,
        [Name] nvarchar(200) NOT NULL,
        [Phone] nvarchar(20) NULL,
        [Email] nvarchar(100) NULL,
        [Address] nvarchar(300) NULL,
        CONSTRAINT [PK_Customers] PRIMARY KEY ([Id])
    );
    PRINT N'Đã tạo bảng Customers.';
END
ELSE
    PRINT N'Bảng Customers đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Customers_Code' AND [object_id] = OBJECT_ID(N'dbo.Customers'))
    CREATE UNIQUE INDEX [IX_Customers_Code] ON [dbo].[Customers] ([Code]);
GO

IF OBJECT_ID(N'dbo.ExportReceipts', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[ExportReceipts] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(20) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CustomerId] int NOT NULL,
        [CreatedById] int NOT NULL,
        [TotalAmount] decimal(18,2) NOT NULL,
        [Note] nvarchar(500) NULL,
        CONSTRAINT [PK_ExportReceipts] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_ExportReceipts_Customers_CustomerId] FOREIGN KEY ([CustomerId]) REFERENCES [dbo].[Customers] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_ExportReceipts_Users_CreatedById] FOREIGN KEY ([CreatedById]) REFERENCES [dbo].[Users] ([Id]) ON DELETE NO ACTION
    );
    PRINT N'Đã tạo bảng ExportReceipts.';
END
ELSE
    PRINT N'Bảng ExportReceipts đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ExportReceipts_Code' AND [object_id] = OBJECT_ID(N'dbo.ExportReceipts'))
    CREATE UNIQUE INDEX [IX_ExportReceipts_Code] ON [dbo].[ExportReceipts] ([Code]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ExportReceipts_CreatedById' AND [object_id] = OBJECT_ID(N'dbo.ExportReceipts'))
    CREATE INDEX [IX_ExportReceipts_CreatedById] ON [dbo].[ExportReceipts] ([CreatedById]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ExportReceipts_CustomerId' AND [object_id] = OBJECT_ID(N'dbo.ExportReceipts'))
    CREATE INDEX [IX_ExportReceipts_CustomerId] ON [dbo].[ExportReceipts] ([CustomerId]);
GO

IF OBJECT_ID(N'dbo.ExportReceiptDetails', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[ExportReceiptDetails] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [ExportReceiptId] int NOT NULL,
        [ProductId] int NOT NULL,
        [Quantity] int NOT NULL,
        [UnitPrice] decimal(18,2) NOT NULL,
        CONSTRAINT [PK_ExportReceiptDetails] PRIMARY KEY ([Id]),
        CONSTRAINT [CK_ExportReceiptDetails_Quantity_Positive] CHECK ([Quantity] > 0),
        CONSTRAINT [FK_ExportReceiptDetails_ExportReceipts_ExportReceiptId] FOREIGN KEY ([ExportReceiptId]) REFERENCES [dbo].[ExportReceipts] ([Id]) ON DELETE CASCADE,
        CONSTRAINT [FK_ExportReceiptDetails_Products_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [dbo].[Products] ([Id]) ON DELETE NO ACTION
    );
    PRINT N'Đã tạo bảng ExportReceiptDetails.';
END
ELSE
    PRINT N'Bảng ExportReceiptDetails đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ExportReceiptDetails_ExportReceiptId' AND [object_id] = OBJECT_ID(N'dbo.ExportReceiptDetails'))
    CREATE INDEX [IX_ExportReceiptDetails_ExportReceiptId] ON [dbo].[ExportReceiptDetails] ([ExportReceiptId]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_ExportReceiptDetails_ProductId' AND [object_id] = OBJECT_ID(N'dbo.ExportReceiptDetails'))
    CREATE INDEX [IX_ExportReceiptDetails_ProductId] ON [dbo].[ExportReceiptDetails] ([ProductId]);
GO

/* Dữ liệu mẫu: khách hàng */
INSERT INTO [dbo].[Customers] ([Code], [Name], [Phone], [Email], [Address])
SELECT v.[Code], v.[Name], v.[Phone], v.[Email], v.[Address]
FROM (VALUES
    (N'KH01', N'Khách hàng mẫu 1', N'0910000001', N'kh1@example.com', N'Thủ Đức, TP. Hồ Chí Minh'),
    (N'KH02', N'Khách hàng mẫu 2', N'0910000002', NULL,               N'Biên Hòa, Đồng Nai')
) AS v([Code], [Name], [Phone], [Email], [Address])
WHERE NOT EXISTS (SELECT 1 FROM [dbo].[Customers] c WHERE c.[Code] = v.[Code]);
GO

/* Dữ liệu mẫu: phiếu xuất PX0001 – chỉ tạo khi đủ tồn (Chú ý 2), trừ tồn trong cùng transaction (Chú ý 1) */
DECLARE @admin int = (SELECT TOP 1 [Id] FROM [dbo].[Users] WHERE [RoleId] = 1 ORDER BY [Id]),
        @kh int    = (SELECT [Id] FROM [dbo].[Customers] WHERE [Code] = N'KH01'),
        @px int;
DECLARE @Xuat TABLE ([Code] nvarchar(30) PRIMARY KEY, [SoLuong] int NOT NULL);
INSERT INTO @Xuat VALUES (N'SP001', 5), (N'SP004', 10);

IF EXISTS (SELECT 1 FROM [dbo].[ExportReceipts] WHERE [Code] = N'PX0001')
    PRINT N'Phiếu xuất PX0001 đã có sẵn.';
ELSE IF @admin IS NULL OR @kh IS NULL
    PRINT N'Bỏ qua phiếu xuất mẫu: chưa có tài khoản admin (file 1) hoặc khách hàng KH01.';
ELSE IF EXISTS (SELECT 1 FROM @Xuat x LEFT JOIN [dbo].[Products] p ON p.[Code] = x.[Code]
                WHERE p.[Id] IS NULL OR p.[Quantity] < x.[SoLuong])
    PRINT N'Bỏ qua phiếu xuất mẫu: chưa đủ tồn kho (chạy file 3 của Đức trước để có phiếu nhập).';
ELSE
BEGIN
    BEGIN TRANSACTION;

    INSERT INTO [dbo].[ExportReceipts] ([Code], [CreatedAt], [CustomerId], [CreatedById], [TotalAmount], [Note])
    VALUES (N'PX0001', SYSDATETIME(), @kh, @admin, 0, N'Phiếu xuất mẫu tạo bằng script');
    SET @px = SCOPE_IDENTITY();

    INSERT INTO [dbo].[ExportReceiptDetails] ([ExportReceiptId], [ProductId], [Quantity], [UnitPrice])
    SELECT @px, p.[Id], x.[SoLuong], p.[ExportPrice]
    FROM @Xuat x JOIN [dbo].[Products] p ON p.[Code] = x.[Code];

    UPDATE [dbo].[ExportReceipts]
    SET [TotalAmount] = (SELECT SUM([Quantity] * [UnitPrice]) FROM [dbo].[ExportReceiptDetails] WHERE [ExportReceiptId] = @px)
    WHERE [Id] = @px;

    UPDATE p SET p.[Quantity] = p.[Quantity] - d.[Quantity]
    FROM [dbo].[Products] p JOIN [dbo].[ExportReceiptDetails] d ON d.[ProductId] = p.[Id]
    WHERE d.[ExportReceiptId] = @px;

    COMMIT;
    PRINT N'Đã tạo phiếu xuất PX0001 và trừ tồn kho.';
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
IF OBJECT_ID(N'dbo.Customers', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.ExportReceipts', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.ExportReceiptDetails', N'U') IS NOT NULL
    EXEC (N'SELECT N''Customers'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Customers]
UNION ALL SELECT N''ExportReceipts'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[ExportReceipts]
UNION ALL SELECT N''ExportReceiptDetails'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[ExportReceiptDetails];');
GO
