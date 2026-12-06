/* =====================================================================
   PHẦN 5/5 – BÁO CÁO VÀ KIỂM KÊ
   Người phụ trách: Trần Thái Anh
   Bảng: Stocktakes, StocktakeDetails
   Code C# tương ứng: DAL/Entities/Stocktake.cs · DAL/Configurations/StocktakeConfigurations.cs (Dashboard, báo cáo chỉ ĐỌC dữ liệu, không có bảng riêng)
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

IF OBJECT_ID(N'dbo.Stocktakes', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Stocktakes] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(20) NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [CreatedById] int NOT NULL,
        [Note] nvarchar(500) NULL,
        CONSTRAINT [PK_Stocktakes] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Stocktakes_Users_CreatedById] FOREIGN KEY ([CreatedById]) REFERENCES [dbo].[Users] ([Id]) ON DELETE NO ACTION
    );
    PRINT N'Đã tạo bảng Stocktakes.';
END
ELSE
    PRINT N'Bảng Stocktakes đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Stocktakes_Code' AND [object_id] = OBJECT_ID(N'dbo.Stocktakes'))
    CREATE UNIQUE INDEX [IX_Stocktakes_Code] ON [dbo].[Stocktakes] ([Code]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Stocktakes_CreatedById' AND [object_id] = OBJECT_ID(N'dbo.Stocktakes'))
    CREATE INDEX [IX_Stocktakes_CreatedById] ON [dbo].[Stocktakes] ([CreatedById]);
GO

IF OBJECT_ID(N'dbo.StocktakeDetails', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[StocktakeDetails] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [StocktakeId] int NOT NULL,
        [ProductId] int NOT NULL,
        [SystemQuantity] int NOT NULL,
        [ActualQuantity] int NOT NULL,
        [Reason] nvarchar(300) NULL,
        CONSTRAINT [PK_StocktakeDetails] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_StocktakeDetails_Products_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [dbo].[Products] ([Id]) ON DELETE NO ACTION,
        CONSTRAINT [FK_StocktakeDetails_Stocktakes_StocktakeId] FOREIGN KEY ([StocktakeId]) REFERENCES [dbo].[Stocktakes] ([Id]) ON DELETE CASCADE
    );
    PRINT N'Đã tạo bảng StocktakeDetails.';
END
ELSE
    PRINT N'Bảng StocktakeDetails đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_StocktakeDetails_ProductId' AND [object_id] = OBJECT_ID(N'dbo.StocktakeDetails'))
    CREATE INDEX [IX_StocktakeDetails_ProductId] ON [dbo].[StocktakeDetails] ([ProductId]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_StocktakeDetails_StocktakeId' AND [object_id] = OBJECT_ID(N'dbo.StocktakeDetails'))
    CREATE INDEX [IX_StocktakeDetails_StocktakeId] ON [dbo].[StocktakeDetails] ([StocktakeId]);
GO

/* Dữ liệu mẫu: phiếu kiểm kê KK0001 – ghi số hệ thống, số thực tế, lý do chênh lệch,
   rồi chốt: cập nhật tồn = số thực tế trong cùng transaction (Chú ý 8) */
DECLARE @admin int = (SELECT TOP 1 [Id] FROM [dbo].[Users] WHERE [RoleId] = 1 ORDER BY [Id]),
        @kk int;
DECLARE @KiemKe TABLE ([Code] nvarchar(30) PRIMARY KEY, [LechThucTe] int NOT NULL, [LyDo] nvarchar(300) NULL);
INSERT INTO @KiemKe VALUES (N'SP001', 0, NULL), (N'SP003', -1, N'Hư hỏng 1 ram do ẩm');

IF EXISTS (SELECT 1 FROM [dbo].[Stocktakes] WHERE [Code] = N'KK0001')
    PRINT N'Phiếu kiểm kê KK0001 đã có sẵn.';
ELSE IF @admin IS NULL
    PRINT N'Bỏ qua phiếu kiểm kê mẫu: chưa có tài khoản admin (file 1).';
ELSE IF EXISTS (SELECT 1 FROM @KiemKe k LEFT JOIN [dbo].[Products] p ON p.[Code] = k.[Code]
                WHERE p.[Id] IS NULL OR p.[Quantity] + k.[LechThucTe] < 0)
    PRINT N'Bỏ qua phiếu kiểm kê mẫu: chưa có hàng trong kho (chạy file 3 của Đức trước).';
ELSE
BEGIN
    BEGIN TRANSACTION;

    INSERT INTO [dbo].[Stocktakes] ([Code], [CreatedAt], [CreatedById], [Note])
    VALUES (N'KK0001', SYSDATETIME(), @admin, N'Phiếu kiểm kê mẫu tạo bằng script');
    SET @kk = SCOPE_IDENTITY();

    INSERT INTO [dbo].[StocktakeDetails] ([StocktakeId], [ProductId], [SystemQuantity], [ActualQuantity], [Reason])
    SELECT @kk, p.[Id], p.[Quantity], p.[Quantity] + k.[LechThucTe], k.[LyDo]
    FROM @KiemKe k JOIN [dbo].[Products] p ON p.[Code] = k.[Code];

    UPDATE p SET p.[Quantity] = d.[ActualQuantity]
    FROM [dbo].[Products] p JOIN [dbo].[StocktakeDetails] d ON d.[ProductId] = p.[Id]
    WHERE d.[StocktakeId] = @kk;

    COMMIT;
    PRINT N'Đã tạo phiếu kiểm kê KK0001 và cập nhật tồn theo số thực tế.';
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
IF OBJECT_ID(N'dbo.Stocktakes', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.StocktakeDetails', N'U') IS NOT NULL
    EXEC (N'SELECT N''Stocktakes'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Stocktakes]
UNION ALL SELECT N''StocktakeDetails'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[StocktakeDetails];');
GO

/* Xem nhanh tồn kho sau cả quy trình nhập → xuất → kiểm kê (dữ liệu báo cáo của Thái Anh) */
IF OBJECT_ID(N'dbo.Products', N'U') IS NOT NULL
    EXEC (N'SELECT p.[Code] AS [Mã], p.[Name] AS [Tên hàng], p.[Quantity] AS [Tồn], p.[MinQuantity] AS [Tồn tối thiểu],
                 CASE WHEN p.[Quantity] < p.[MinQuantity] THEN N''Sắp hết hàng'' ELSE N'''' END AS [Cảnh báo]
          FROM [dbo].[Products] p ORDER BY p.[Code];');
GO
