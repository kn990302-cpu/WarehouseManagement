/* =====================================================================
   TẠO DATABASE CHO DỰ ÁN QUẢN LÝ KHO (WarehouseManagementDb)

   Cách dùng trong SSMS:
     1. Kết nối tới server (Windows Authentication, tích Trust Server Certificate):
          (localdb)\MSSQLLocalDB   – nếu máy KHÔNG có appsettings.Local.json
          .\SQLEXPRESS             – nếu máy có appsettings.Local.json trỏ tới SQL Express
     2. File > Open > File... mở file này (hoặc kéo thả vào SSMS)
     3. Bấm Execute (F5)

   Kết quả:
     - 13 bảng giống hệt migration InitialCreate (20261103084028)
     - Cột IsConfirmed của phiếu nhập (migration Inbound_Status, 20261106091500 – Đức)
     - Ràng buộc giá không âm, độ dài cột danh mục (migration UpdateProductCatalog, SyncCatalogColumnLengths – Thuận)
     - Cột IsClosed, ClosedAt của phiếu kiểm kê (migration Stocktake_Status, 20261205060000 – Thái Anh)
     - Cột IsConfirmed của phiếu xuất (migration Outbound_Status, 20261205071500 – Thành)
     - 3 vai trò: Quản trị viên, Quản lý, Thủ kho
     - Tài khoản admin / admin123
     - Một ít dữ liệu mẫu để xem thử (đặt @ThemDuLieuMau = 0 ở PHẦN 4 nếu không muốn)
     - Ghi vào __EFMigrationsHistory nên app chạy sau đó KHÔNG tạo lại bảng

   Chạy lại nhiều lần không sao: phần nào đã có thì tự bỏ qua.
   ===================================================================== */

SET NOCOUNT ON;
SET XACT_ABORT ON;   -- gặp lỗi là hủy toàn bộ transaction, không để database dở dang
GO

/* ---------- PHẦN 1: TẠO DATABASE ---------- */
IF DB_ID(N'WarehouseManagementDb') IS NULL
BEGIN
    CREATE DATABASE [WarehouseManagementDb];
    PRINT N'Đã tạo database WarehouseManagementDb.';
END
ELSE
    PRINT N'Database WarehouseManagementDb đã có sẵn.';
GO

USE [WarehouseManagementDb];
GO

/* ---------- PHẦN 2: BẢNG LỊCH SỬ MIGRATION CỦA EF CORE ---------- */
IF OBJECT_ID(N'[dbo].[__EFMigrationsHistory]') IS NULL
BEGIN
    CREATE TABLE [dbo].[__EFMigrationsHistory] (
        [MigrationId] nvarchar(150) NOT NULL,
        [ProductVersion] nvarchar(32) NOT NULL,
        CONSTRAINT [PK___EFMigrationsHistory] PRIMARY KEY ([MigrationId])
    );
END
GO

/* Nếu migration InitialCreate đã chạy rồi (app đã tạo bảng) thì bỏ qua PHẦN 3 */
IF EXISTS (SELECT 1 FROM [dbo].[__EFMigrationsHistory] WHERE [MigrationId] = N'20261103084028_InitialCreate')
BEGIN
    PRINT N'Các bảng đã có sẵn (migration InitialCreate đã chạy) – bỏ qua bước tạo bảng.';
    SET NOEXEC ON;
END
GO

/* ---------- PHẦN 3: TẠO 13 BẢNG (theo migration InitialCreate) ---------- */
BEGIN TRANSACTION;
GO

CREATE TABLE [Categories] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Code] nvarchar(20) NOT NULL,
    [Name] nvarchar(100) NOT NULL,
    [Description] nvarchar(500) NULL,
    CONSTRAINT [PK_Categories] PRIMARY KEY ([Id])
);

CREATE TABLE [Customers] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Code] nvarchar(20) NOT NULL,
    [Name] nvarchar(200) NOT NULL,
    [Phone] nvarchar(20) NULL,
    [Email] nvarchar(100) NULL,
    [Address] nvarchar(300) NULL,
    CONSTRAINT [PK_Customers] PRIMARY KEY ([Id])
);

CREATE TABLE [Roles] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Code] nvarchar(20) NOT NULL,
    [Name] nvarchar(100) NOT NULL,
    CONSTRAINT [PK_Roles] PRIMARY KEY ([Id])
);

CREATE TABLE [Suppliers] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Code] nvarchar(20) NOT NULL,
    [Name] nvarchar(200) NOT NULL,
    [Phone] nvarchar(20) NULL,
    [Email] nvarchar(100) NULL,
    [Address] nvarchar(300) NULL,
    CONSTRAINT [PK_Suppliers] PRIMARY KEY ([Id])
);

CREATE TABLE [Units] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Name] nvarchar(50) NOT NULL,
    CONSTRAINT [PK_Units] PRIMARY KEY ([Id])
);

CREATE TABLE [Users] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Username] nvarchar(50) NOT NULL,
    [PasswordHash] nvarchar(100) NOT NULL,
    [FullName] nvarchar(100) NOT NULL,
    [IsActive] bit NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [LastLoginAt] datetime2 NULL,
    [RoleId] int NOT NULL,
    CONSTRAINT [PK_Users] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Users_Roles_RoleId] FOREIGN KEY ([RoleId]) REFERENCES [Roles] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [Products] (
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
    CONSTRAINT [FK_Products_Categories_CategoryId] FOREIGN KEY ([CategoryId]) REFERENCES [Categories] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_Products_Units_UnitId] FOREIGN KEY ([UnitId]) REFERENCES [Units] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [ExportReceipts] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Code] nvarchar(20) NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CustomerId] int NOT NULL,
    [CreatedById] int NOT NULL,
    [TotalAmount] decimal(18,2) NOT NULL,
    [Note] nvarchar(500) NULL,
    CONSTRAINT [PK_ExportReceipts] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_ExportReceipts_Customers_CustomerId] FOREIGN KEY ([CustomerId]) REFERENCES [Customers] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_ExportReceipts_Users_CreatedById] FOREIGN KEY ([CreatedById]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [ImportReceipts] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Code] nvarchar(20) NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [SupplierId] int NOT NULL,
    [CreatedById] int NOT NULL,
    [TotalAmount] decimal(18,2) NOT NULL,
    [Note] nvarchar(500) NULL,
    CONSTRAINT [PK_ImportReceipts] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_ImportReceipts_Suppliers_SupplierId] FOREIGN KEY ([SupplierId]) REFERENCES [Suppliers] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_ImportReceipts_Users_CreatedById] FOREIGN KEY ([CreatedById]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [Stocktakes] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [Code] nvarchar(20) NOT NULL,
    [CreatedAt] datetime2 NOT NULL,
    [CreatedById] int NOT NULL,
    [Note] nvarchar(500) NULL,
    CONSTRAINT [PK_Stocktakes] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_Stocktakes_Users_CreatedById] FOREIGN KEY ([CreatedById]) REFERENCES [Users] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [ExportReceiptDetails] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [ExportReceiptId] int NOT NULL,
    [ProductId] int NOT NULL,
    [Quantity] int NOT NULL,
    [UnitPrice] decimal(18,2) NOT NULL,
    CONSTRAINT [PK_ExportReceiptDetails] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_ExportReceiptDetails_Quantity_Positive] CHECK ([Quantity] > 0),
    CONSTRAINT [FK_ExportReceiptDetails_ExportReceipts_ExportReceiptId] FOREIGN KEY ([ExportReceiptId]) REFERENCES [ExportReceipts] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_ExportReceiptDetails_Products_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [Products] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [ImportReceiptDetails] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [ImportReceiptId] int NOT NULL,
    [ProductId] int NOT NULL,
    [Quantity] int NOT NULL,
    [UnitPrice] decimal(18,2) NOT NULL,
    CONSTRAINT [PK_ImportReceiptDetails] PRIMARY KEY ([Id]),
    CONSTRAINT [CK_ImportReceiptDetails_Quantity_Positive] CHECK ([Quantity] > 0),
    CONSTRAINT [FK_ImportReceiptDetails_ImportReceipts_ImportReceiptId] FOREIGN KEY ([ImportReceiptId]) REFERENCES [ImportReceipts] ([Id]) ON DELETE CASCADE,
    CONSTRAINT [FK_ImportReceiptDetails_Products_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [Products] ([Id]) ON DELETE NO ACTION
);

CREATE TABLE [StocktakeDetails] (
    [Id] int NOT NULL IDENTITY(1, 1),
    [StocktakeId] int NOT NULL,
    [ProductId] int NOT NULL,
    [SystemQuantity] int NOT NULL,
    [ActualQuantity] int NOT NULL,
    [Reason] nvarchar(300) NULL,
    CONSTRAINT [PK_StocktakeDetails] PRIMARY KEY ([Id]),
    CONSTRAINT [FK_StocktakeDetails_Products_ProductId] FOREIGN KEY ([ProductId]) REFERENCES [Products] ([Id]) ON DELETE NO ACTION,
    CONSTRAINT [FK_StocktakeDetails_Stocktakes_StocktakeId] FOREIGN KEY ([StocktakeId]) REFERENCES [Stocktakes] ([Id]) ON DELETE CASCADE
);
GO

/* 3 vai trò (HasData trong SystemConfigurations.cs) */
SET IDENTITY_INSERT [Roles] ON;
INSERT INTO [Roles] ([Id], [Code], [Name]) VALUES
    (1, N'ADMIN',   N'Quản trị viên'),
    (2, N'MANAGER', N'Quản lý'),
    (3, N'KEEPER',  N'Thủ kho');
SET IDENTITY_INSERT [Roles] OFF;
GO

CREATE UNIQUE INDEX [IX_Categories_Code] ON [Categories] ([Code]);
CREATE UNIQUE INDEX [IX_Customers_Code] ON [Customers] ([Code]);
CREATE INDEX [IX_ExportReceiptDetails_ExportReceiptId] ON [ExportReceiptDetails] ([ExportReceiptId]);
CREATE INDEX [IX_ExportReceiptDetails_ProductId] ON [ExportReceiptDetails] ([ProductId]);
CREATE UNIQUE INDEX [IX_ExportReceipts_Code] ON [ExportReceipts] ([Code]);
CREATE INDEX [IX_ExportReceipts_CreatedById] ON [ExportReceipts] ([CreatedById]);
CREATE INDEX [IX_ExportReceipts_CustomerId] ON [ExportReceipts] ([CustomerId]);
CREATE INDEX [IX_ImportReceiptDetails_ImportReceiptId] ON [ImportReceiptDetails] ([ImportReceiptId]);
CREATE INDEX [IX_ImportReceiptDetails_ProductId] ON [ImportReceiptDetails] ([ProductId]);
CREATE UNIQUE INDEX [IX_ImportReceipts_Code] ON [ImportReceipts] ([Code]);
CREATE INDEX [IX_ImportReceipts_CreatedById] ON [ImportReceipts] ([CreatedById]);
CREATE INDEX [IX_ImportReceipts_SupplierId] ON [ImportReceipts] ([SupplierId]);
CREATE INDEX [IX_Products_CategoryId] ON [Products] ([CategoryId]);
CREATE UNIQUE INDEX [IX_Products_Code] ON [Products] ([Code]);
CREATE INDEX [IX_Products_UnitId] ON [Products] ([UnitId]);
CREATE UNIQUE INDEX [IX_Roles_Code] ON [Roles] ([Code]);
CREATE INDEX [IX_StocktakeDetails_ProductId] ON [StocktakeDetails] ([ProductId]);
CREATE INDEX [IX_StocktakeDetails_StocktakeId] ON [StocktakeDetails] ([StocktakeId]);
CREATE UNIQUE INDEX [IX_Stocktakes_Code] ON [Stocktakes] ([Code]);
CREATE INDEX [IX_Stocktakes_CreatedById] ON [Stocktakes] ([CreatedById]);
CREATE UNIQUE INDEX [IX_Suppliers_Code] ON [Suppliers] ([Code]);
CREATE UNIQUE INDEX [IX_Units_Name] ON [Units] ([Name]);
CREATE INDEX [IX_Users_RoleId] ON [Users] ([RoleId]);
CREATE UNIQUE INDEX [IX_Users_Username] ON [Users] ([Username]);
GO

/* Đánh dấu migration đã chạy để app không tạo lại bảng */
INSERT INTO [__EFMigrationsHistory] ([MigrationId], [ProductVersion])
VALUES (N'20261103084028_InitialCreate', N'10.0.0');
GO

COMMIT;
PRINT N'Đã tạo 13 bảng, 3 vai trò và ghi lịch sử migration.';
GO

SET NOEXEC OFF;
GO

/* ---------- PHẦN 4: TÀI KHOẢN ADMIN + DỮ LIỆU MẪU ---------- */
DECLARE @ThemDuLieuMau bit = 1;   -- đổi thành 0 nếu chỉ muốn database trống (chỉ có admin)

SET XACT_ABORT ON;
BEGIN TRANSACTION;

/* Tài khoản admin / admin123 (mật khẩu đã băm BCrypt, cùng kiểu PasswordHasher.cs dùng) */
IF NOT EXISTS (SELECT 1 FROM [Users])
BEGIN
    INSERT INTO [Users] ([Username], [PasswordHash], [FullName], [IsActive], [CreatedAt], [RoleId])
    VALUES (N'admin', N'$2a$11$jjUKjhSL46WACOuLjgrFkuwuP9s3LlQr2zcNTEawvkC1EHxTTLuEi', N'Quản trị viên', 1, SYSDATETIME(), 1);
    PRINT N'Đã tạo tài khoản admin / admin123.';
END

/* Dữ liệu mẫu: chỉ thêm khi bảng Danh mục còn trống, để không đè lên dữ liệu thật */
IF @ThemDuLieuMau = 1 AND NOT EXISTS (SELECT 1 FROM [Categories])
BEGIN
    INSERT INTO [Categories] ([Code], [Name], [Description]) VALUES
        (N'DM01', N'Thiết bị điện tử', N'Chuột, bàn phím, tai nghe'),
        (N'DM02', N'Văn phòng phẩm',   N'Giấy, bút, sổ'),
        (N'DM03', N'Thực phẩm khô',    N'Mì gói, đồ hộp');

    INSERT INTO [Units] ([Name]) VALUES (N'Cái'), (N'Hộp'), (N'Thùng'), (N'Ram');

    INSERT INTO [Suppliers] ([Code], [Name], [Phone], [Email], [Address]) VALUES
        (N'NCC01', N'Nhà cung cấp mẫu A', N'0900000001', N'ncc.a@example.com', N'Quận 1, TP. Hồ Chí Minh'),
        (N'NCC02', N'Nhà cung cấp mẫu B', N'0900000002', N'ncc.b@example.com', N'Cầu Giấy, Hà Nội');

    INSERT INTO [Customers] ([Code], [Name], [Phone], [Email], [Address]) VALUES
        (N'KH01', N'Khách hàng mẫu 1', N'0910000001', N'kh1@example.com', N'Thủ Đức, TP. Hồ Chí Minh'),
        (N'KH02', N'Khách hàng mẫu 2', N'0910000002', NULL,                N'Biên Hòa, Đồng Nai');

    DECLARE @dmDT int = (SELECT [Id] FROM [Categories] WHERE [Code] = N'DM01'),
            @dmVP int = (SELECT [Id] FROM [Categories] WHERE [Code] = N'DM02'),
            @dmTP int = (SELECT [Id] FROM [Categories] WHERE [Code] = N'DM03'),
            @dvCai int   = (SELECT [Id] FROM [Units] WHERE [Name] = N'Cái'),
            @dvHop int   = (SELECT [Id] FROM [Units] WHERE [Name] = N'Hộp'),
            @dvThung int = (SELECT [Id] FROM [Units] WHERE [Name] = N'Thùng'),
            @dvRam int   = (SELECT [Id] FROM [Units] WHERE [Name] = N'Ram');

    /* Tồn kho ban đầu = 0; số tồn chỉ tăng qua phiếu nhập bên dưới (đúng quy tắc của dự án) */
    INSERT INTO [Products] ([Code], [Name], [CategoryId], [UnitId], [Quantity], [MinQuantity], [ImportPrice], [ExportPrice], [IsActive]) VALUES
        (N'SP001', N'Chuột không dây',     @dmDT, @dvCai,   0, 5,  150000, 200000, 1),
        (N'SP002', N'Bàn phím cơ',         @dmDT, @dvCai,   0, 3,  450000, 590000, 1),
        (N'SP003', N'Giấy A4 70gsm',       @dmVP, @dvRam,   0, 10,  65000,  80000, 1),
        (N'SP004', N'Bút bi xanh',         @dmVP, @dvHop,   0, 10,  40000,  55000, 1),
        (N'SP005', N'Mì gói (thùng 30 gói)', @dmTP, @dvThung, 0, 5,  110000, 135000, 1);

    /* Một phiếu nhập mẫu và cập nhật tồn kho tương ứng */
    DECLARE @admin int = (SELECT TOP 1 [Id] FROM [Users] WHERE [RoleId] = 1 ORDER BY [Id]),
            @ncc int   = (SELECT [Id] FROM [Suppliers] WHERE [Code] = N'NCC01'),
            @pn int;

    INSERT INTO [ImportReceipts] ([Code], [CreatedAt], [SupplierId], [CreatedById], [TotalAmount], [Note])
    VALUES (N'PN0001', SYSDATETIME(), @ncc, @admin, 0, N'Phiếu nhập mẫu tạo bằng script');
    SET @pn = SCOPE_IDENTITY();

    INSERT INTO [ImportReceiptDetails] ([ImportReceiptId], [ProductId], [Quantity], [UnitPrice])
    SELECT @pn, p.[Id], v.[Qty], p.[ImportPrice]
    FROM (VALUES (N'SP001', 20), (N'SP002', 2), (N'SP003', 15), (N'SP004', 30)) AS v([Code], [Qty])
    JOIN [Products] p ON p.[Code] = v.[Code];

    UPDATE [ImportReceipts]
    SET [TotalAmount] = (SELECT SUM([Quantity] * [UnitPrice]) FROM [ImportReceiptDetails] WHERE [ImportReceiptId] = @pn)
    WHERE [Id] = @pn;

    UPDATE p SET p.[Quantity] = p.[Quantity] + d.[Quantity]
    FROM [Products] p JOIN [ImportReceiptDetails] d ON d.[ProductId] = p.[Id]
    WHERE d.[ImportReceiptId] = @pn;

    PRINT N'Đã thêm dữ liệu mẫu: 3 danh mục, 4 đơn vị, 5 sản phẩm, 2 nhà cung cấp, 2 khách hàng, 1 phiếu nhập.';
END

COMMIT;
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

/* ---------- PHẦN 5: KIỂM TRA NHANH ---------- */
SELECT N'Roles' AS [Bảng], COUNT(*) AS [Số dòng] FROM [Roles]
UNION ALL SELECT N'Users', COUNT(*) FROM [Users]
UNION ALL SELECT N'Categories', COUNT(*) FROM [Categories]
UNION ALL SELECT N'Units', COUNT(*) FROM [Units]
UNION ALL SELECT N'Products', COUNT(*) FROM [Products]
UNION ALL SELECT N'Suppliers', COUNT(*) FROM [Suppliers]
UNION ALL SELECT N'Customers', COUNT(*) FROM [Customers]
UNION ALL SELECT N'ImportReceipts', COUNT(*) FROM [ImportReceipts]
UNION ALL SELECT N'ImportReceiptDetails', COUNT(*) FROM [ImportReceiptDetails]
UNION ALL SELECT N'ExportReceipts', COUNT(*) FROM [ExportReceipts]
UNION ALL SELECT N'ExportReceiptDetails', COUNT(*) FROM [ExportReceiptDetails]
UNION ALL SELECT N'Stocktakes', COUNT(*) FROM [Stocktakes]
UNION ALL SELECT N'StocktakeDetails', COUNT(*) FROM [StocktakeDetails];

SELECT p.[Code], p.[Name], c.[Name] AS [Danh mục], u.[Name] AS [Đơn vị], p.[Quantity] AS [Tồn], p.[MinQuantity] AS [Tồn tối thiểu]
FROM [Products] p
JOIN [Categories] c ON c.[Id] = p.[CategoryId]
JOIN [Units] u ON u.[Id] = p.[UnitId]
ORDER BY p.[Code];
GO
