/* =========================================================================
   01_add_activeTabMapVip.sql  -  CHAY TAY TRUOC KHI DEPLOY BAN CO "Active Tab MAP VIP"
   Them cot activeTabMapVip (mac dinh 0 = tat) cho Token va VipPackage.
   Chay lai nhieu lan an toan (co kiem tra ton tai).
   ========================================================================= */
SET XACT_ABORT ON;
BEGIN TRAN;

IF COL_LENGTH(N'dbo.Token', N'activeTabMapVip') IS NULL
  ALTER TABLE [dbo].[Token] ADD [activeTabMapVip] BIT NOT NULL CONSTRAINT [DF_Token_activeTabMapVip] DEFAULT 0;

IF COL_LENGTH(N'dbo.VipPackage', N'activeTabMapVip') IS NULL
  ALTER TABLE [dbo].[VipPackage] ADD [activeTabMapVip] BIT NOT NULL CONSTRAINT [DF_VipPackage_activeTabMapVip] DEFAULT 0;

COMMIT TRAN;
GO
