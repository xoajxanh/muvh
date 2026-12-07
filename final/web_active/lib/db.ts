import { PrismaClient } from '@prisma/client';
import { hashPassword } from './auth';

const globalForPrisma = global as unknown as { prisma: PrismaClient };

export const prisma =
  globalForPrisma.prisma ||
  new PrismaClient({
    log: process.env.NODE_ENV === 'development' ? ['error', 'warn'] : ['error'],
  });

if (process.env.NODE_ENV !== 'production') globalForPrisma.prisma = prisma;

let paymentSchemaReady = false;

// Sổ thanh toán (TokenPayment) + cột Token.periodStartAt - tự tạo & đổ dữ liệu cũ nếu chưa có.
// Tách từng lệnh riêng, không dùng FOREIGN KEY ở DB (Prisma vẫn join bình thường), và tự thử lại ở lần gọi sau nếu lỗi.
export async function ensurePaymentSchema() {
  if (paymentSchemaReady) return;
  const steps: [string, string][] = [
    ['periodStartAt', `IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'periodStartAt') ALTER TABLE [dbo].[Token] ADD [periodStartAt] DATETIME2 NULL;`],
    ['forceExpired col', `IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'forceExpired') ALTER TABLE [dbo].[Token] ADD [forceExpired] BIT NOT NULL DEFAULT 0;`],
    ['activityAt col', `IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[Token]') AND name = 'activityAt') ALTER TABLE [dbo].[Token] ADD [activityAt] DATETIME2 NULL;`],
    ['activityAt backfill', `UPDATE t SET t.[activityAt] = ISNULL((SELECT MAX(n.[createdAt]) FROM [dbo].[TokenNote] n WHERE n.[tokenId] = t.[id]), t.[createdAt]) FROM [dbo].[Token] t WHERE t.[activityAt] IS NULL;`],
    ['create table', `IF OBJECT_ID(N'[dbo].[TokenPayment]', N'U') IS NULL CREATE TABLE [dbo].[TokenPayment] (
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
        [createdAt] DATETIME2 NOT NULL DEFAULT GETDATE()
      );`],
    ['index token', `IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_TokenPayment_Token') CREATE INDEX [IX_TokenPayment_Token] ON [dbo].[TokenPayment] ([tokenId]);`],
    ['index paidAt', `IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_TokenPayment_PaidAt') CREATE INDEX [IX_TokenPayment_PaidAt] ON [dbo].[TokenPayment] ([paidAt]);`],
    ['backfill', `IF NOT EXISTS (SELECT 1 FROM [dbo].[TokenPayment])
        INSERT INTO [dbo].[TokenPayment] ([id],[tokenId],[type],[amount],[days],[startAt],[endAt],[paidAt],[createdById],[note])
        SELECT LOWER(NEWID()), t.[id], 'CREATE', t.[price], t.[durationDays], t.[createdAt], t.[expireAt], t.[createdAt], t.[createdById], N'Dữ liệu cũ (trước khi có sổ thanh toán)'
        FROM [dbo].[Token] t;`],
  ];
  for (const [name, sql] of steps) {
    try {
      await prisma.$executeRawUnsafe(sql);
    } catch (e) {
      console.error(`[ensurePaymentSchema] bước "${name}" lỗi:`, e);
      return; // lần gọi sau sẽ thử lại
    }
  }
  paymentSchemaReady = true;
}

let seedExecuted = false;

export async function ensureInitialSeed() {
  if (seedExecuted) return;
  seedExecuted = true;
  try {
    // Safely ensure missing columns exist and types are FLOAT on live DB without dropping any data
    try {
      await prisma.$executeRawUnsafe(`
        IF NOT EXISTS (
          SELECT * FROM sys.columns 
          WHERE object_id = OBJECT_ID(N'[dbo].[Token]') 
          AND name = 'customerName'
        )
        BEGIN
          ALTER TABLE [dbo].[Token] ADD [customerName] NVARCHAR(255) NULL;
        END;

        IF NOT EXISTS (
          SELECT * FROM sys.columns 
          WHERE object_id = OBJECT_ID(N'[dbo].[Token]') 
          AND name = 'isTest'
        )
        BEGIN
          ALTER TABLE [dbo].[Token] ADD [isTest] BIT NOT NULL DEFAULT 0;
        END;

        IF NOT EXISTS (
          SELECT * FROM sys.columns 
          WHERE object_id = OBJECT_ID(N'[dbo].[Token]') 
          AND name = 'characterReincarnationSecondary'
        )
        BEGIN
          ALTER TABLE [dbo].[Token] ADD [characterReincarnationSecondary] INT NOT NULL DEFAULT 7;
        END;

        ALTER TABLE [dbo].[VipPackage] ALTER COLUMN [durationDays] FLOAT NOT NULL;
        ALTER TABLE [dbo].[Token] ALTER COLUMN [durationDays] FLOAT NOT NULL;
      `);
    } catch (migErr) {
      console.error('Column check warning:', migErr);
    }

    // Bảng Notification (thông báo toàn hệ thống gửi kèm API check token) - tự tạo nếu chưa có
    try {
      await prisma.$executeRawUnsafe(`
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
      `);
    } catch (notiErr) {
      console.error('Notification table check warning:', notiErr);
    }

    // Cột User.isLocked (khóa tài khoản nhân viên)
    try {
      await prisma.$executeRawUnsafe(`
        IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[User]') AND name = 'isLocked')
        BEGIN
          ALTER TABLE [dbo].[User] ADD [isLocked] BIT NOT NULL DEFAULT 0;
        END;
        IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID(N'[dbo].[User]') AND name = 'uiPrefs')
        BEGIN
          ALTER TABLE [dbo].[User] ADD [uiPrefs] NVARCHAR(MAX) NULL;
        END;
      `);
    } catch (lockErr) {
      console.error('User.isLocked check warning:', lockErr);
    }

    await ensurePaymentSchema();

    const userCount = await prisma.user.count();
    if (userCount === 0) {
      console.log('Seeding initial Super Admin user...');
      const adminPass = hashPassword('admin123');
      const salePass = hashPassword('sale123');

      const superAdmin = await prisma.user.create({
        data: {
          username: 'admin',
          passwordHash: adminPass,
          displayName: 'Super Admin',
          role: 'ADMIN',
        },
      });

      await prisma.user.create({
        data: {
          username: 'sale1',
          passwordHash: salePass,
          displayName: 'Nhân viên CSKH 1',
          role: 'SALE',
        },
      });

      console.log('Seeding default VIP packages...');
      const defaultPackages = [
        { name: 'Gói VIP 3 Ngày', durationDays: 3, price: 50000 },
        { name: 'Gói VIP 7 Ngày', durationDays: 7, price: 100000 },
        { name: 'Gói VIP 15 Ngày', durationDays: 15, price: 180000 },
        { name: 'Gói VIP 30 Ngày', durationDays: 30, price: 300000 },
        { name: 'Gói VIP 90 Ngày', durationDays: 90, price: 800000 },
      ];

      for (const pkg of defaultPackages) {
        await prisma.vipPackage.create({
          data: {
            name: pkg.name,
            durationDays: pkg.durationDays,
            fovMin: 20,
            fovMax: 90,
            bossRefreshMin: 1,
            bossRefreshMax: 60,
            maxMoveSpeed: 2.5,
            maxAttackSpeed: 2.5,
            maxMonsterRange: 50,
            maxPickupCount: 100,
            activeTabBasic: true,
            activeTabAdvanced: true,
            activeTabAutofarm: true,
            price: pkg.price,
          },
        });
      }
      console.log('Seeding default Telegram CSKH contacts...');
      await prisma.telegramContact.createMany({
        data: [
          { username: '@xoajxanh', name: 'Admin Xoài' },
          { username: '@legend92vn', name: 'Admin Legend' },
        ],
      });

      console.log('Database initial seed complete!');
    }

    // Seed default message templates if empty
    try {
      const templateCount = await (prisma as any).messageTemplate.count();
      if (templateCount === 0) {
        const firstUser = await prisma.user.findFirst();
        if (firstUser) {
          console.log('Seeding default message templates...');
          await (prisma as any).messageTemplate.createMany({
            data: [
              {
                title: 'Bảng Giá Tool MU Vĩnh Hằng',
                shortcut: 'bg',
                category: 'BÁO GIÁ',
                imageUrl: '/uploads/templates/bang_gia_vutmod.png',
                content: 'Mình gửi b bảng giá tham khảo Tool MU Vĩnh Hằng bên mình:\n\n⚙️ BẢN THƯỜNG (400k/tháng): Chạy nhanh, Đánh xa, Zoom gần xa, Auto PK (Tự khóa mục tiêu, chọn mục tiêu pk), Nhặt KUN + PV 80%.\n\n👑 BẢN VIP (600k/tháng): Bao gồm toàn bộ tính năng Bản Thường + AUTO SĂN BOSS (Tự chuyển kênh/map, tự vào ấn Vàng/KC, tự hồi sinh khi bị PK và tiếp tục săn boss).\n\nBác cần cài đặt bản nào báo em hỗ trợ ngay nhé!',
                isGlobal: true,
                sortOrder: 1,
                createdById: firstUser.id,
              },
              {
                title: 'Thông Tin Chuyển Khoản & Thanh Toán',
                shortcut: 'stk',
                category: 'THANH TOÁN',
                imageUrl: null,
                content: 'Dạ em gửi bác thông tin tài khoản thanh toán kích hoạt Tool ạ:\n\n🏦 Ngân hàng: MB Bank (Quân Đội)\n💳 Số tài khoản: 0988888888\n👤 Chủ tài khoản: VUT MOD TEAM\n📝 Nội dung CK: [Tên Zalo/Telegram] - [Gói Tool]\n\nBác chuyển khoản xong chụp lại biên lai gửi em để em kích hoạt token ngay cho bác nhé!',
                isGlobal: true,
                sortOrder: 2,
                createdById: firstUser.id,
              },
              {
                title: 'Hướng Dẫn Lấy Mã Thiết Bị & UID',
                shortcut: 'hd',
                category: 'HƯỚNG DẪN',
                imageUrl: null,
                content: 'Dạ để kích hoạt bản quyền Tool, bác làm giúp em 2 bước này nhé:\n\n1️⃣ Tải và cài đặt file APK Mod theo link em gửi.\n2️⃣ Đăng nhập vào game, bấm vào icon Mod ở góc màn hình để copy "Mã Thiết Bị" và "UID Nhân Vật" gửi qua đây cho em.\n\nEm kích hoạt Token bản quyền trong vòng 1 phút là bác vào chiến được luôn ạ!',
                isGlobal: true,
                sortOrder: 3,
                createdById: firstUser.id,
              }
            ]
          });
          console.log('Seeded 3 default message templates!');
        }
      }
    } catch (tplErr) {
      console.error('Error seeding message templates:', tplErr);
    }
  } catch (err) {
    console.error('Error during initial seed:', err);
  }
}

