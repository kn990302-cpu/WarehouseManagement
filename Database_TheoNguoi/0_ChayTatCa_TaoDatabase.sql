/* =====================================================================
   CHẠY TẤT CẢ – tạo đủ database WarehouseManagementDb (13 bảng) một lần.
   Nội dung = ghép 5 file theo thứ tự: 1 Khang → 2 Thuận → 3 Đức → 4 Thành → 5 Thái Anh.
   ===================================================================== */

/* #################### 1_Khang_HeThong_Roles_Users.sql #################### */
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


/* #################### 2_Thuan_DanhMuc_Categories_Units_Products.sql #################### */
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


/* #################### 3_Duc_NhapKho_Suppliers_ImportReceipts.sql #################### */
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


/* #################### 4_Thanh_XuatKho_Customers_ExportReceipts.sql #################### */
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


/* #################### 5_ThaiAnh_KiemKe_Stocktakes.sql #################### */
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
