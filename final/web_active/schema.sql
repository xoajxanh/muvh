-- SQL Server Schema Migration Script for MUVH Admin Web
-- Database: MUVH_AdminDB

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'User')
BEGIN
    CREATE TABLE [dbo].[User] (
        [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
        [username] NVARCHAR(100) NOT NULL UNIQUE,
        [passwordHash] NVARCHAR(255) NOT NULL,
        [displayName] NVARCHAR(255) NOT NULL,
        [role] NVARCHAR(50) NOT NULL DEFAULT 'SALE',
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        [updatedAt] DATETIME2 NOT NULL DEFAULT GETDATE()
    );
END;

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'VipPackage')
BEGIN
    CREATE TABLE [dbo].[VipPackage] (
        [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
        [name] NVARCHAR(255) NOT NULL,
        [durationDays] FLOAT NOT NULL,
        [fovMin] INT NOT NULL DEFAULT 20,
        [fovMax] INT NOT NULL DEFAULT 90,
        [bossRefreshMin] INT NOT NULL DEFAULT 1,
        [bossRefreshMax] INT NOT NULL DEFAULT 60,
        [maxMoveSpeed] FLOAT NOT NULL DEFAULT 2.5,
        [maxAttackSpeed] FLOAT NOT NULL DEFAULT 2.5,
        [maxMonsterRange] INT NOT NULL DEFAULT 50,
        [maxPickupCount] INT NOT NULL DEFAULT 100,
        [activeTabBasic] BIT NOT NULL DEFAULT 1,
        [activeTabAdvanced] BIT NOT NULL DEFAULT 1,
        [activeTabAutofarm] BIT NOT NULL DEFAULT 1,
        [price] FLOAT NOT NULL DEFAULT 0,
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE()
    );
END;

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Token')
BEGIN
    CREATE TABLE [dbo].[Token] (
        [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
        [tokenKey] NVARCHAR(100) NOT NULL UNIQUE,
        [deviceSnMd5] NVARCHAR(100) NOT NULL,
        [characterUid] NVARCHAR(100) NOT NULL,
        [packageId] NVARCHAR(100) NULL,
        [durationDays] FLOAT NOT NULL,
        [expireAt] DATETIME2 NOT NULL,
        [fovMin] INT NOT NULL DEFAULT 20,
        [fovMax] INT NOT NULL DEFAULT 90,
        [bossRefreshMin] INT NOT NULL DEFAULT 1,
        [bossRefreshMax] INT NOT NULL DEFAULT 60,
        [maxMoveSpeed] FLOAT NOT NULL DEFAULT 2.5,
        [maxAttackSpeed] FLOAT NOT NULL DEFAULT 2.5,
        [maxMonsterRange] INT NOT NULL DEFAULT 50,
        [maxPickupCount] INT NOT NULL DEFAULT 100,
        [activeTabBasic] BIT NOT NULL DEFAULT 1,
        [activeTabAdvanced] BIT NOT NULL DEFAULT 1,
        [activeTabAutofarm] BIT NOT NULL DEFAULT 1,
        [characterReincarnation] INT NOT NULL DEFAULT 8,
        [characterReincarnationSecondary] INT NOT NULL DEFAULT 7,
        [adminTelegrams] NVARCHAR(MAX) NOT NULL DEFAULT '["@admin1", "@admin2"]',
        [price] FLOAT NOT NULL DEFAULT 0,
        [isCustom] BIT NOT NULL DEFAULT 0,
        [customerName] NVARCHAR(255) NULL,
        [isTest] BIT NOT NULL DEFAULT 0,
        [encryptedToken] NVARCHAR(MAX) NOT NULL,
        [createdById] NVARCHAR(100) NOT NULL,
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        [updatedAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        CONSTRAINT [FK_Token_User] FOREIGN KEY ([createdById]) REFERENCES [dbo].[User]([id]),
        CONSTRAINT [FK_Token_VipPackage] FOREIGN KEY ([packageId]) REFERENCES [dbo].[VipPackage]([id])
    );

    CREATE INDEX [IX_Token_Device_UID] ON [dbo].[Token] ([deviceSnMd5], [characterUid]);
END;

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'TokenNote')
BEGIN
    CREATE TABLE [dbo].[TokenNote] (
        [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
        [tokenId] NVARCHAR(100) NOT NULL,
        [createdById] NVARCHAR(100) NOT NULL,
        [action] NVARCHAR(50) NOT NULL,
        [detail] NVARCHAR(MAX) NOT NULL,
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        CONSTRAINT [FK_TokenNote_Token] FOREIGN KEY ([tokenId]) REFERENCES [dbo].[Token]([id]),
        CONSTRAINT [FK_TokenNote_User] FOREIGN KEY ([createdById]) REFERENCES [dbo].[User]([id])
    );
END;

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'MessageTemplate')
BEGIN
    CREATE TABLE [dbo].[MessageTemplate] (
        [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
        [title] NVARCHAR(255) NOT NULL,
        [shortcut] NVARCHAR(50) NULL,
        [category] NVARCHAR(100) NOT NULL DEFAULT 'BÁO GIÁ',
        [content] NVARCHAR(MAX) NOT NULL,
        [imageUrl] NVARCHAR(MAX) NULL,
        [isGlobal] BIT NOT NULL DEFAULT 1,
        [sortOrder] INT NOT NULL DEFAULT 0,
        [createdById] NVARCHAR(100) NOT NULL,
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        [updatedAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        CONSTRAINT [FK_MessageTemplate_User] FOREIGN KEY ([createdById]) REFERENCES [dbo].[User]([id])
    );
END;

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Notification')
BEGIN
    CREATE TABLE [dbo].[Notification] (
        [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
        [content] NVARCHAR(MAX) NOT NULL,
        [startAt] DATETIME2 NOT NULL,
        [endAt] DATETIME2 NOT NULL,
        [isActive] BIT NOT NULL DEFAULT 1,
        [createdById] NVARCHAR(100) NULL,
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        [updatedAt] DATETIME2 NOT NULL DEFAULT GETDATE()
    );
    CREATE INDEX [IX_Notification_Active_Time] ON [dbo].[Notification] ([isActive], [startAt], [endAt]);
END;

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'periodStartAt')
BEGIN
    ALTER TABLE [dbo].[Token] ADD [periodStartAt] DATETIME2 NULL;
END;

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'TokenPayment')
BEGIN
    CREATE TABLE [dbo].[TokenPayment] (
        [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
        [tokenId] NVARCHAR(100) NOT NULL,
        [type] NVARCHAR(20) NOT NULL,
        [amount] FLOAT NOT NULL DEFAULT 0,
        [days] FLOAT NOT NULL DEFAULT 0,
        [startAt] DATETIME2 NOT NULL,
        [endAt] DATETIME2 NOT NULL,
        [paidAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        [createdById] NVARCHAR(100) NULL,
        [note] NVARCHAR(MAX) NULL,
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE(),
        CONSTRAINT [FK_TokenPayment_Token] FOREIGN KEY ([tokenId]) REFERENCES [dbo].[Token]([id])
    );
    CREATE INDEX [IX_TokenPayment_Token] ON [dbo].[TokenPayment] ([tokenId]);
    CREATE INDEX [IX_TokenPayment_PaidAt] ON [dbo].[TokenPayment] ([paidAt]);
    -- Đổ dữ liệu cũ: mỗi token hiện có = 1 dòng CREATE tại ngày tạo (doanh thu quá khứ giữ nguyên)
    INSERT INTO [dbo].[TokenPayment] ([id],[tokenId],[type],[amount],[days],[startAt],[endAt],[paidAt],[createdById],[note])
    SELECT LOWER(NEWID()), t.[id], 'CREATE', t.[price], t.[durationDays], t.[createdAt], t.[expireAt], t.[createdAt], t.[createdById], N'Dữ liệu cũ (trước khi có sổ thanh toán)'
    FROM [dbo].[Token] t;
END;

-- Khóa tài khoản nhân viên
IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[User]') AND name = 'isLocked')
BEGIN
  ALTER TABLE [dbo].[User] ADD [isLocked] BIT NOT NULL DEFAULT 0;
END;
GO
