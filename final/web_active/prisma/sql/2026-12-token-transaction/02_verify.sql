/* =========================================================================
   02_verify.sql  -  KIỂM TRA SAU 01_migrate.sql, TRƯỚC KHI DEPLOY (CHỈ ĐỌC)
   -------------------------------------------------------------------------
   Kỳ vọng:
     [1] tokens_active_without_txn = 0, has_backup = 1.
     [2] KHÔNG có dòng nào: mọi token đang chạy theo code cũ cũng đang chạy theo code mới và ngược lại.
   Token phụ theo code mới: cần giao dịch còn hạn của CHÍNH NÓ và của TOKEN CHA.
   ========================================================================= */
SET NOCOUNT ON;
DECLARE @now DATETIME2 = SYSUTCDATETIME();

/* [1] Tổng quan */
SELECT
  (SELECT TOP 1 [cutoverAt] FROM [dbo].[_TokenCutover]) AS cutoverAt_utc,
  CASE WHEN OBJECT_ID(N'[dbo].[Token_old]', N'U') IS NULL THEN 0 ELSE 1 END AS has_backup,
  (SELECT COUNT(*) FROM [dbo].[TokenTransaction]) AS txn_rows,
  (SELECT COUNT(*) FROM [dbo].[TokenTransaction] WHERE [type] = 'OPENING') AS opening_rows,
  (SELECT COUNT(*) FROM [dbo].[Token] t
     WHERE t.[isDeleted] = 0 AND t.[forceExpired] = 0 AND t.[expireAt] > @now
       AND NOT EXISTS (SELECT 1 FROM [dbo].[TokenTransaction] x
                       WHERE x.[tokenId] = t.[id] AND x.[isDeleted] = 0 AND x.[startAt] <= @now AND x.[endAt] > @now)
  ) AS tokens_active_without_txn;

/* [2] So trạng thái CÒN HẠN theo code cũ và code mới (token chưa xóa) */
;WITH s AS (
  SELECT t.[id], t.[type], t.[customerName], t.[characterUid], t.[deviceSnMd5], t.[parentId], t.[expireAt], t.[forceExpired],
         CASE
           WHEN t.[parentId] IS NULL THEN CASE WHEN t.[forceExpired] = 0 AND t.[expireAt] > @now THEN 1 ELSE 0 END
           ELSE CASE WHEN p.[isDeleted] = 0 AND t.[forceExpired] = 0 AND p.[expireAt] > @now THEN 1 ELSE 0 END
         END AS old_active,
         CASE
           WHEN t.[forceExpired] = 1 THEN 0
           WHEN t.[parentId] IS NOT NULL AND (p.[isDeleted] = 1 OR p.[forceExpired] = 1) THEN 0
           WHEN t.[parentId] IS NOT NULL AND NOT EXISTS (SELECT 1 FROM [dbo].[TokenTransaction] y
                        WHERE y.[tokenId] = t.[parentId] AND y.[isDeleted] = 0 AND y.[startAt] <= @now AND y.[endAt] > @now) THEN 0
           WHEN EXISTS (SELECT 1 FROM [dbo].[TokenTransaction] x
                        WHERE x.[tokenId] = t.[id] AND x.[isDeleted] = 0 AND x.[startAt] <= @now AND x.[endAt] > @now) THEN 1
           ELSE 0
         END AS new_active
  FROM [dbo].[Token] t
  LEFT JOIN [dbo].[Token] p ON p.[id] = t.[parentId]
  WHERE t.[isDeleted] = 0
)
SELECT s.*,
       CASE WHEN s.old_active = 1 THEN N'!!! Code mới sẽ CHẶN token đang chạy' ELSE N'!!! Code mới sẽ MỞ token đang bị chặn' END AS note
FROM s
WHERE s.old_active <> s.new_active
ORDER BY note, s.[type], s.[customerName];
