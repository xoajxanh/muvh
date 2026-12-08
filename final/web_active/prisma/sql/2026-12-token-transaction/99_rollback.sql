/* =========================================================================
   99_rollback.sql  -  QUAY VỀ CODE CŨ
   -------------------------------------------------------------------------
   Trình tự: deploy lại code cũ -> chạy file này.
   1. Đổi tên TokenPayment_old -> TokenPayment (code cũ cần bảng này).
   2. Chép các giao dịch có tiền do code mới tạo (không tính "Đầu kỳ" 0đ) về TokenPayment
      để Dashboard cũ không mất doanh thu phát sinh sau chuyển đổi.
   3. Code cũ hiểu 'Hết hạn' giả lập = expireAt ở quá khứ -> đẩy expireAt của token bị ép
      (và token phụ của chúng) về quá khứ.
   Bảng TokenTransaction, Token_old, _TokenCutover được GIỮ LẠI.
   ========================================================================= */
SET NOCOUNT ON;
GO
IF OBJECT_ID(N'[dbo].[TokenPayment]', N'U') IS NULL AND OBJECT_ID(N'[dbo].[TokenPayment_old]', N'U') IS NOT NULL
BEGIN
  EXEC sp_rename N'dbo.TokenPayment_old', N'TokenPayment';
  PRINT N'1. Da doi ten TokenPayment_old -> TokenPayment';
END;
GO

SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @now DATETIME2 = SYSUTCDATETIME();

INSERT INTO [dbo].[TokenPayment] ([id],[tokenId],[type],[amount],[days],[startAt],[endAt],[paidAt],[createdById],[note],[createdAt])
SELECT x.[id], x.[tokenId], CASE WHEN x.[type] = 'CREATE' THEN 'CREATE' ELSE 'RENEW' END,
       x.[amount], x.[days], x.[startAt], x.[endAt], x.[paidAt], x.[createdById], x.[note], x.[createdAt]
FROM [dbo].[TokenTransaction] x
WHERE x.[isDeleted] = 0
  AND x.[type] <> 'OPENING'
  AND NOT EXISTS (SELECT 1 FROM [dbo].[TokenPayment] p WHERE p.[id] = x.[id]);
PRINT CONCAT('2. Chep giao dich moi ve TokenPayment: ', @@ROWCOUNT, ' dong');

UPDATE t SET t.[expireAt] = DATEADD(SECOND, -1, @now)
FROM [dbo].[Token] t
WHERE (t.[forceExpired] = 1 OR EXISTS (SELECT 1 FROM [dbo].[Token] p WHERE p.[id] = t.[parentId] AND p.[forceExpired] = 1))
  AND t.[expireAt] > @now;
PRINT CONCAT('3. Day expireAt ve qua khu cho token bi ep het han: ', @@ROWCOUNT, ' token');

COMMIT TRAN;
GO
