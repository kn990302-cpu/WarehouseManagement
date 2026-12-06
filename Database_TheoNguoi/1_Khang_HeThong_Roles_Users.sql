/* =====================================================================
   PHẦN 1/5 – HỆ THỐNG VÀ NGƯỜI DÙNG
   Người phụ trách: Nguyễn Bình Khang
   Bảng: Roles, Users
   Code C# tương ứng: DAL/Entities/Role.cs, User.cs · DAL/Configurations/SystemConfigurations.cs · BLL/Startup/DatabaseInitializer.cs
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

IF OBJECT_ID(N'dbo.Roles', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Roles] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Code] nvarchar(20) NOT NULL,
        [Name] nvarchar(100) NOT NULL,
        CONSTRAINT [PK_Roles] PRIMARY KEY ([Id])
    );
    PRINT N'Đã tạo bảng Roles.';
END
ELSE
    PRINT N'Bảng Roles đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Roles_Code' AND [object_id] = OBJECT_ID(N'dbo.Roles'))
    CREATE UNIQUE INDEX [IX_Roles_Code] ON [dbo].[Roles] ([Code]);
GO

IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[Users] (
        [Id] int NOT NULL IDENTITY(1, 1),
        [Username] nvarchar(50) NOT NULL,
        [PasswordHash] nvarchar(100) NOT NULL,
        [FullName] nvarchar(100) NOT NULL,
        [IsActive] bit NOT NULL,
        [CreatedAt] datetime2 NOT NULL,
        [LastLoginAt] datetime2 NULL,
        [RoleId] int NOT NULL,
        CONSTRAINT [PK_Users] PRIMARY KEY ([Id]),
        CONSTRAINT [FK_Users_Roles_RoleId] FOREIGN KEY ([RoleId]) REFERENCES [dbo].[Roles] ([Id]) ON DELETE NO ACTION
    );
    PRINT N'Đã tạo bảng Users.';
END
ELSE
    PRINT N'Bảng Users đã có sẵn.';
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Users_RoleId' AND [object_id] = OBJECT_ID(N'dbo.Users'))
    CREATE INDEX [IX_Users_RoleId] ON [dbo].[Users] ([RoleId]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE [name] = N'IX_Users_Username' AND [object_id] = OBJECT_ID(N'dbo.Users'))
    CREATE UNIQUE INDEX [IX_Users_Username] ON [dbo].[Users] ([Username]);
GO

/* Dữ liệu: 3 vai trò (HasData trong SystemConfigurations.cs) */
IF NOT EXISTS (SELECT 1 FROM [dbo].[Roles])
BEGIN
    SET IDENTITY_INSERT [dbo].[Roles] ON;
    INSERT INTO [dbo].[Roles] ([Id], [Code], [Name]) VALUES
        (1, N'ADMIN',   N'Quản trị viên'),
        (2, N'MANAGER', N'Quản lý'),
        (3, N'KEEPER',  N'Thủ kho');
    SET IDENTITY_INSERT [dbo].[Roles] OFF;
    PRINT N'Đã thêm 3 vai trò.';
END
GO

/* Dữ liệu: tài khoản admin / admin123 (BCrypt, giống PasswordHasher.cs) */
IF NOT EXISTS (SELECT 1 FROM [dbo].[Users])
BEGIN
    INSERT INTO [dbo].[Users] ([Username], [PasswordHash], [FullName], [IsActive], [CreatedAt], [RoleId])
    VALUES (N'admin', N'$2a$11$jjUKjhSL46WACOuLjgrFkuwuP9s3LlQr2zcNTEawvkC1EHxTTLuEi', N'Quản trị viên', 1, SYSDATETIME(), 1);
    PRINT N'Đã tạo tài khoản admin / admin123.';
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
IF OBJECT_ID(N'dbo.Roles', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.Users', N'U') IS NOT NULL
    EXEC (N'SELECT N''Roles'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Roles]
UNION ALL SELECT N''Users'' AS [Bảng], COUNT(*) AS [Số dòng] FROM [dbo].[Users];');
GO
