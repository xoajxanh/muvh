/* =========================================================================
   03_after_deploy.sql  -  CHẠY NGAY SAU KHI DEPLOY CODE MỚI (1 LẦN)
   -------------------------------------------------------------------------
   1. Nhặt các thao tác code CŨ ghi thêm trong lúc chờ deploy (sau mốc _TokenCutover):
      a. Token tạo mới trong lúc chờ: chép dòng CREATE thành giao dịch CREATE (có tiền thật).
      b. Gia hạn bằng nút Gia hạn cũ trong lúc chờ: chép thành giao dịch RENEW (có tiền thật),
         token phụ của nó được nối 1 dòng "Đầu kỳ" 0đ tới hạn mới (code cũ kéo hạn token phụ theo cha).
      (Khuyến nghị: trong lúc chạy 01 -> deploy -> 03 thì tạm KHÔNG tạo / gia hạn token.)
   2. Token.price đổi nghĩa thành "giá mỗi kỳ" (gợi ý khi gia hạn). Token từng gia hạn bằng nút
      Gia hạn cũ có price = tổng cộng dồn -> đặt lại = số tiền lần gia hạn gần nhất.
   3. Tính lại hạn cache (expireAt) cho token bị ép Hết hạn và token phụ của chúng
      (code cũ đẩy expireAt về quá khứ, code mới chỉ dùng cờ).
   4. Đổi tên TokenPayment -> TokenPayment_old (code mới không dùng nữa).
   ========================================================================= */
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRAN;

DECLARE @now DATETIME2 = SYSUTCDATETIME();
DECLARE @cut DATETIME2 = (SELECT TOP 1 [cutoverAt] FROM [dbo].[_TokenCutover]);

IF OBJECT_ID(N'[dbo].[TokenPayment]', N'U') IS NOT NULL AND @cut IS NOT NULL
BEGIN
  -- 1a. Token tạo trong lúc chờ (chưa có giao dịch nào)
  INSERT INTO [dbo].[TokenTransaction]
    ([id],[tokenId],[type],[startAt],[endAt],[days],[amount],[paidAt],[note],[createdById],[isDeleted],[createdAt],[updatedAt])
  SELECT p.[id], p.[tokenId], 'CREATE', p.[startAt], p.[endAt],
         DATEDIFF_BIG(SECOND, p.[startAt], p.[endAt]) / 86400.0,
         CASE WHEN t.[isTest] = 1 THEN 0 ELSE p.[amount] END,
         p.[paidAt], p.[note], ISNULL(p.[createdById], t.[createdById]), 0, p.[createdAt], @now
  FROM [dbo].[TokenPayment] p
  JOIN [dbo].[Token] t ON t.[id] = p.[tokenId]
  WHERE p.[type] = 'CREATE' AND p.[createdAt] > @cut
    AND NOT EXISTS (SELECT 1 FROM [dbo].[TokenTransaction] x WHERE x.[tokenId] = p.[tokenId]);
  PRINT CONCAT('1a. Token tao trong luc cho: ', @@ROWCOUNT);

  -- 1b. Gia hạn trong lúc chờ (bỏ qua nếu chồng ngày với giao dịch đã có)
  INSERT INTO [dbo].[TokenTransaction]
    ([id],[tokenId],[type],[startAt],[endAt],[days],[amount],[paidAt],[note],[createdById],[isDeleted],[createdAt],[updatedAt])
  SELECT p.[id], p.[tokenId], 'RENEW', p.[startAt], p.[endAt],
         DATEDIFF_BIG(SECOND, p.[startAt], p.[endAt]) / 86400.0,
         CASE WHEN t.[isTest] = 1 THEN 0 ELSE p.[amount] END,
         p.[paidAt], p.[note], ISNULL(p.[createdById], t.[createdById]), 0, p.[createdAt], @now
  FROM [dbo].[TokenPayment] p
  JOIN [dbo].[Token] t ON t.[id] = p.[tokenId]
  WHERE p.[type] = 'RENEW' AND p.[createdAt] > @cut
    AND NOT EXISTS (SELECT 1 FROM [dbo].[TokenTransaction] x WHERE x.[id] = p.[id])
    AND NOT EXISTS (SELECT 1 FROM [dbo].[TokenTransaction] x
                    WHERE x.[tokenId] = p.[tokenId] AND x.[isDeleted] = 0 AND x.[startAt] < p.[endAt] AND x.[endAt] > p.[startAt]);
  PRINT CONCAT('1b. Gia han trong luc cho: ', @@ROWCOUNT);

  -- 1b'. Token phụ của các token vừa gia hạn trong lúc chờ: nối "Đầu kỳ" 0đ tới hạn mới của cha
  ;WITH r AS (
    SELECT p.[tokenId] AS parentId, MAX(p.[endAt]) AS newEnd
    FROM [dbo].[TokenPayment] p
    WHERE p.[type] = 'RENEW' AND p.[createdAt] > @cut
    GROUP BY p.[tokenId]
  )
  INSERT INTO [dbo].[TokenTransaction]
    ([id],[tokenId],[type],[startAt],[endAt],[days],[amount],[paidAt],[note],[createdById],[isDeleted],[createdAt],[updatedAt])
  SELECT LOWER(CONVERT(NVARCHAR(36), NEWID())), c.[id], 'OPENING', st.s, r.newEnd,
         DATEDIFF_BIG(SECOND, st.s, r.newEnd) / 86400.0, 0, @now,
         N'Số dư đầu kỳ: kéo hạn theo token cha (gia hạn trong lúc chuyển đổi)', c.[createdById], 0, @now, @now
  FROM r
  JOIN [dbo].[Token] c ON c.[parentId] = r.parentId AND c.[isDeleted] = 0
  CROSS APPLY (SELECT MAX(x.[endAt]) AS maxEnd FROM [dbo].[TokenTransaction] x WHERE x.[tokenId] = c.[id] AND x.[isDeleted] = 0) m
  CROSS APPLY (SELECT CASE WHEN m.maxEnd IS NOT NULL AND m.maxEnd > @now THEN m.maxEnd ELSE @now END AS s) st
  WHERE DATEDIFF_BIG(SECOND, st.s, r.newEnd) > 60;
  PRINT CONCAT('1b''. Noi han token phu: ', @@ROWCOUNT);

  -- 2. price = số tiền lần gia hạn gần nhất (cho token từng gia hạn bằng nút Gia hạn cũ)
  UPDATE t SET t.[price] = lastRenew.[amount]
  FROM [dbo].[Token] t
  CROSS APPLY (
    SELECT TOP 1 p.[amount] FROM [dbo].[TokenPayment] p
    WHERE p.[tokenId] = t.[id] AND p.[type] = 'RENEW' AND p.[amount] > 0
    ORDER BY p.[paidAt] DESC
  ) lastRenew
  WHERE t.[isTest] = 0 AND t.[price] <> lastRenew.[amount];
  PRINT CONCAT('2. Dat lai price (gia moi ky): ', @@ROWCOUNT, ' token');
END;

-- 3. Hạn cache cho token bị ép Hết hạn và token phụ của chúng
UPDATE t SET t.[expireAt] = m.maxEnd
FROM [dbo].[Token] t
CROSS APPLY (SELECT MAX(x.[endAt]) AS maxEnd FROM [dbo].[TokenTransaction] x WHERE x.[tokenId] = t.[id] AND x.[isDeleted] = 0) m
WHERE m.maxEnd IS NOT NULL
  AND (t.[forceExpired] = 1 OR EXISTS (SELECT 1 FROM [dbo].[Token] p WHERE p.[id] = t.[parentId] AND p.[forceExpired] = 1));
PRINT CONCAT('3. Tinh lai expireAt cho token bi ep het han: ', @@ROWCOUNT, ' token');

COMMIT TRAN;
GO

-- 4. Đổi tên sổ thanh toán cũ
IF OBJECT_ID(N'[dbo].[TokenPayment]', N'U') IS NOT NULL AND OBJECT_ID(N'[dbo].[TokenPayment_old]', N'U') IS NULL
BEGIN
  EXEC sp_rename N'dbo.TokenPayment', N'TokenPayment_old';
  PRINT N'4. Da doi ten TokenPayment -> TokenPayment_old';
END;
GO
