/* =========================================================================
   01_migrate.sql  -  CHUYỂN SANG GIAO DỊCH TOKEN (KHÔNG MIGRATE TIỀN CŨ)
   -------------------------------------------------------------------------
   CHẠY NGAY TRƯỚC KHI DEPLOY CODE MỚI. Chạy lại nhiều lần không sao (idempotent).
   An toàn khi code CŨ vẫn đang chạy: không sửa / xóa / đổi tên bảng cũ nào.

   A. Bổ sung cột / bảng mà trước đây code tự ALTER lúc chạy (nay đã gỡ khỏi code).
   B. Tạo bảng TokenTransaction + bảng mốc chuyển đổi _TokenCutover.
   C. Backup: chụp bảng Token -> Token_old (TokenPayment sẽ được đổi tên thành
      TokenPayment_old ở 03, sau khi code mới đã lên).
   D. Mỗi token CÒN HẠN được 1 giao dịch "Đầu kỳ" (OPENING) 0đ: từ bây giờ tới đúng hạn hiện tại,
      để khách đang dùng không bị văng. Tiền / doanh thu chỉ tính từ thời điểm này.
      Token đã hết hạn: không có giao dịch, gia hạn sau sẽ bắt đầu từ lúc gia hạn.

   Hạn hiện tại tính đúng như code cũ:
     token chính : forceExpired ? (periodStartAt ?? createdAt) + durationDays : expireAt
     token phụ   : hạn của token cha (code cũ luôn kéo hạn token phụ theo cha)
   Ngày giờ trong DB là UTC (Prisma) -> dùng SYSUTCDATETIME(), KHÔNG dùng GETDATE().
   ========================================================================= */
SET NOCOUNT ON;
GO

/* ---------- A. Cột / bảng cũ ---------- */
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'customerName')
  ALTER TABLE [dbo].[Token] ADD [customerName] NVARCHAR(255) NULL;
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'isTest')
  ALTER TABLE [dbo].[Token] ADD [isTest] BIT NOT NULL DEFAULT 0;
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'characterReincarnationSecondary')
  ALTER TABLE [dbo].[Token] ADD [characterReincarnationSecondary] INT NOT NULL DEFAULT 7;
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'forceExpired')
  ALTER TABLE [dbo].[Token] ADD [forceExpired] BIT NOT NULL DEFAULT 0;
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'activityAt')
  ALTER TABLE [dbo].[Token] ADD [activityAt] DATETIME2 NULL;
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'periodStartAt')
  ALTER TABLE [dbo].[Token] ADD [periodStartAt] DATETIME2 NULL;
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[User]') AND name = 'isLocked')
  ALTER TABLE [dbo].[User] ADD [isLocked] BIT NOT NULL DEFAULT 0;
IF NOT EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[User]') AND name = 'uiPrefs')
  ALTER TABLE [dbo].[User] ADD [uiPrefs] NVARCHAR(MAX) NULL;
GO

IF EXISTS (SELECT 1 FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
           WHERE c.object_id = OBJECT_ID(N'[dbo].[VipPackage]') AND c.name = 'durationDays' AND ty.name <> 'float')
  ALTER TABLE [dbo].[VipPackage] ALTER COLUMN [durationDays] FLOAT NOT NULL;
IF EXISTS (SELECT 1 FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
           WHERE c.object_id = OBJECT_ID(N'[dbo].[Token]') AND c.name = 'durationDays' AND ty.name <> 'float')
  ALTER TABLE [dbo].[Token] ALTER COLUMN [durationDays] FLOAT NOT NULL;
GO

IF OBJECT_ID(N'[dbo].[Notification]', N'U') IS NULL
BEGIN
  CREATE TABLE [dbo].[Notification] (
    [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
    [content] NVARCHAR(MAX) NOT NULL,
    [startAt] DATETIME2 NOT NULL,
    [endAt] DATETIME2 NOT NULL,
    [isActive] BIT NOT NULL DEFAULT 1,
    [createdById] NVARCHAR(100) NULL,
    [createdAt] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    [updatedAt] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
  );
  CREATE INDEX [IX_Notification_Active_Time] ON [dbo].[Notification] ([isActive], [startAt], [endAt]);
END;
GO

/* ---------- B. Bảng mới ---------- */
IF OBJECT_ID(N'[dbo].[TokenTransaction]', N'U') IS NULL
BEGIN
  CREATE TABLE [dbo].[TokenTransaction] (
    [id] NVARCHAR(100) NOT NULL PRIMARY KEY,
    [tokenId] NVARCHAR(100) NOT NULL,
    [parentTxnId] NVARCHAR(100) NULL,
    [type] NVARCHAR(20) NOT NULL,
    [startAt] DATETIME2 NOT NULL,
    [endAt] DATETIME2 NOT NULL,
    [days] FLOAT NOT NULL DEFAULT 0,
    [amount] FLOAT NOT NULL DEFAULT 0,
    [paidAt] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    [note] NVARCHAR(MAX) NULL,
    [createdById] NVARCHAR(100) NULL,
    [isDeleted] BIT NOT NULL DEFAULT 0,
    [deletedAt] DATETIME2 NULL,
    [deletedById] NVARCHAR(100) NULL,
    [updatedById] NVARCHAR(100) NULL,
    [createdAt] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    [updatedAt] DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
  );
END;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TokenTransaction_Token_Active')
  CREATE INDEX [IX_TokenTransaction_Token_Active] ON [dbo].[TokenTransaction] ([tokenId], [isDeleted], [startAt], [endAt]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TokenTransaction_PaidAt')
  CREATE INDEX [IX_TokenTransaction_PaidAt] ON [dbo].[TokenTransaction] ([paidAt]);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TokenTransaction_CreatedBy')
  CREATE INDEX [IX_TokenTransaction_CreatedBy] ON [dbo].[TokenTransaction] ([createdById]);
GO

-- Mốc chuyển đổi (03 dùng để nhặt các thao tác code cũ ghi thêm trong lúc chờ deploy)
IF OBJECT_ID(N'[dbo].[_TokenCutover]', N'U') IS NULL
  CREATE TABLE [dbo].[_TokenCutover] ([cutoverAt] DATETIME2 NOT NULL);
GO
IF NOT EXISTS (SELECT 1 FROM [dbo].[_TokenCutover])
  INSERT INTO [dbo].[_TokenCutover] ([cutoverAt]) VALUES (SYSUTCDATETIME());
GO

/* ---------- C. Backup bảng Token ---------- */
IF OBJECT_ID(N'[dbo].[Token_old]', N'U') IS NULL
  SELECT * INTO [dbo].[Token_old] FROM [dbo].[Token];
GO

/* ---------- D. Giao dịch "Đầu kỳ" cho token còn hạn ---------- */
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @now DATETIME2 = SYSUTCDATETIME();

;WITH tg AS (
  SELECT t.[id] AS tokenId, t.[createdById],
         CASE WHEN t.[parentId] IS NULL OR p.[id] IS NULL
              THEN CASE WHEN t.[forceExpired] = 1
                        THEN DATEADD(SECOND, CAST(ROUND(t.[durationDays] * 86400, 0) AS INT), ISNULL(t.[periodStartAt], t.[createdAt]))
                        ELSE t.[expireAt] END
              ELSE CASE WHEN p.[forceExpired] = 1
                        THEN DATEADD(SECOND, CAST(ROUND(p.[durationDays] * 86400, 0) AS INT), ISNULL(p.[periodStartAt], p.[createdAt]))
                        ELSE p.[expireAt] END
         END AS targetEnd
  FROM [dbo].[Token] t
  LEFT JOIN [dbo].[Token] p ON p.[id] = t.[parentId]
)
INSERT INTO [dbo].[TokenTransaction]
  ([id],[tokenId],[type],[startAt],[endAt],[days],[amount],[paidAt],[note],[createdById],[isDeleted],[createdAt],[updatedAt])
SELECT LOWER(CONVERT(NVARCHAR(36), NEWID())), tg.tokenId, 'OPENING',
       @now, tg.targetEnd,
       DATEDIFF_BIG(SECOND, @now, tg.targetEnd) / 86400.0,
       0, @now,
       N'Số dư đầu kỳ khi chuyển sang giao dịch (hạn còn lại từ hệ thống cũ, không tính tiền)',
       tg.createdById, 0, @now, @now
FROM tg
WHERE tg.targetEnd > DATEADD(SECOND, 60, @now)
  AND NOT EXISTS (SELECT 1 FROM [dbo].[TokenTransaction] x WHERE x.[tokenId] = tg.tokenId);
PRINT CONCAT('D. Tao giao dich Dau ky: ', @@ROWCOUNT, ' token');

COMMIT TRAN;
GO

PRINT N'01_migrate.sql xong. Chạy 02_verify.sql, rồi deploy code mới, rồi chạy ngay 03_after_deploy.sql.';
GO
