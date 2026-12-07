import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma, ensurePaymentSchema } from '@/lib/db';
import { generateEncryptedToken, generateSvipEncryptedToken } from '@/lib/keygen';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: GIA HẠN TOKEN (DÙNG CHUNG CHO TOKEN THƯỜNG VÀ SVIP)
// Body: { days, amount, startAt?, paidAt?, note? }
//  - startAt mặc định = ngày hết hạn hiện tại của token (Admin có thể sửa tay để đặt ngày đặc biệt)
//  - Hạn mới = startAt + days. Token ghi nhớ periodStartAt = startAt.
//  - Ghi 1 dòng sổ thanh toán RENEW (doanh thu tính theo paidAt, mặc định = bây giờ)
// =========================================================================

export async function GET(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  const token = await prisma.token.findUnique({ where: { id: params.id } });
  if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });
  if (session.role === 'SALE' && token.createdById !== session.userId) {
    return NextResponse.json({ error: 'Bạn không có quyền xem Token của nhân viên khác!' }, { status: 403 });
  }
  const payments = await prisma.tokenPayment.findMany({ where: { tokenId: params.id }, orderBy: { paidAt: 'desc' } });
  return NextResponse.json({ payments, expireAt: token.expireAt, type: token.type });
}

export async function POST(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });

  try {
    const { id } = params;
    await ensurePaymentSchema();
    const token = await prisma.token.findUnique({ where: { id } });
    if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });

    if (session.role === 'SALE') {
      if (token.createdById !== session.userId) {
        return NextResponse.json({ error: 'Bạn không có quyền gia hạn Token của nhân viên khác!' }, { status: 403 });
      }
      if (new Date(token.expireAt) < new Date()) {
        return NextResponse.json({ error: 'Token đã hết hạn. Nhân viên Sale không được gia hạn, vui lòng liên hệ Admin!' }, { status: 403 });
      }
    }
    if (token.isDeleted) {
      return NextResponse.json({ error: 'Token đã bị xóa logic, hãy khôi phục trước khi gia hạn' }, { status: 400 });
    }
    if (token.parentId) {
      return NextResponse.json({ error: 'Token phụ kế thừa hạn từ Token cha. Hãy gia hạn Token cha để Token phụ tự cập nhật.' }, { status: 400 });
    }

    const body = await req.json();
    const days = Number(body.days);
    const amount = Number(body.amount ?? 0);
    if (!isFinite(days) || days <= 0) return NextResponse.json({ error: 'Số ngày gia hạn không hợp lệ' }, { status: 400 });
    if (!isFinite(amount) || amount < 0) return NextResponse.json({ error: 'Số tiền không hợp lệ' }, { status: 400 });

    // Ngày bắt đầu kỳ gia hạn: mặc định = ngày hết hạn của kỳ trước; chỉ Admin được đặt tay
    // Đang bật 'Hết hạn' giả lập thì mốc gia hạn = hạn thật (ngày bắt đầu kỳ + số ngày), không phải hạn đã bị ép
    let startAt = (token as any).forceExpired
      ? new Date(new Date((token as any).periodStartAt ?? token.createdAt).getTime() + token.durationDays * 86400 * 1000)
      : new Date(token.expireAt);
    if (body.startAt) {
      const d = new Date(body.startAt);
      if (isNaN(d.getTime())) return NextResponse.json({ error: 'Ngày bắt đầu gia hạn không hợp lệ' }, { status: 400 });
      if (session.role !== 'ADMIN' && Math.abs(d.getTime() - startAt.getTime()) > 1000) {
        return NextResponse.json({ error: 'Chỉ Admin mới được đổi ngày bắt đầu gia hạn' }, { status: 403 });
      }
      startAt = d;
    }
    let paidAt = new Date();
    if (body.paidAt && session.role === 'ADMIN') {
      const d = new Date(body.paidAt);
      if (!isNaN(d.getTime())) paidAt = d;
    }

    const endAt = new Date(startAt.getTime() + days * 86400 * 1000);

    // Sinh lại chuỗi token
    let encryptedToken: string;
    if (token.type === 'SVIP') {
      encryptedToken = generateSvipEncryptedToken({
        deviceSnMd5: token.deviceSnMd5,
        characterUid: token.characterUid,
        mainTier: token.characterReincarnation,
        subTier: token.characterReincarnationSecondary,
        durationDays: days,
        startTimeUnix: Math.floor(startAt.getTime() / 1000),
      }).encryptedToken;
    } else {
      let telegrams: string[];
      try {
        telegrams = JSON.parse(token.adminTelegrams);
      } catch {
        telegrams = ['@admin1', '@admin2'];
      }
      encryptedToken = generateEncryptedToken({
        deviceSnMd5: token.deviceSnMd5,
        characterUid: token.characterUid,
        durationDays: days,
        expireAtUnix: Math.floor(endAt.getTime() / 1000),
        fovMin: token.fovMin,
        fovMax: token.fovMax,
        bossRefreshMin: token.bossRefreshMin,
        bossRefreshMax: token.bossRefreshMax,
        maxMoveSpeed: token.maxMoveSpeed,
        maxAttackSpeed: token.maxAttackSpeed,
        maxMonsterRange: token.maxMonsterRange,
        maxPickupCount: token.maxPickupCount,
        pickupDelayMin: token.pickupDelayMin,
        pickupDelayMax: token.pickupDelayMax,
        activeTabBasic: token.activeTabBasic,
        activeTabAdvanced: token.activeTabAdvanced,
        activeTabAutofarm: token.activeTabAutofarm,
        characterReincarnation: token.characterReincarnation,
        characterReincarnationSecondary: token.characterReincarnationSecondary,
        adminTelegrams: telegrams,
      }).encryptedToken;
    }

    const note = body.note ? String(body.note).trim() : '';
    const countAmount = token.isTest ? 0 : amount;

    const [updated] = await prisma.$transaction([
      prisma.token.update({
        where: { id },
        data: {
          periodStartAt: startAt,
          activityAt: new Date(),
          forceExpired: false,
          durationDays: days,
          expireAt: endAt,
          price: token.price + countAmount,
          encryptedToken,
        },
      }),
      prisma.tokenPayment.create({
        data: {
          tokenId: id,
          type: 'RENEW',
          amount: countAmount,
          days,
          startAt,
          endAt,
          paidAt,
          createdById: session.userId,
          note: note || null,
        },
      }),
      // Token con (NV phụ / máy phụ) kế thừa hạn từ cha
      prisma.token.updateMany({ where: { parentId: id }, data: { expireAt: endAt } }),
      prisma.tokenNote.create({
        data: {
          tokenId: id,
          createdById: session.userId,
          action: 'UPDATE',
          detail: `Gia hạn ${days} ngày (từ ${startAt.toLocaleString('vi-VN')} đến ${endAt.toLocaleString('vi-VN')}), thu ${countAmount.toLocaleString('vi-VN')} VNĐ.${note ? ' Ghi chú: ' + note : ''}`,
        },
      }),
    ]);

    return NextResponse.json({ success: true, token: updated, message: 'Gia hạn thành công!' });
  } catch (err: any) {
    console.error('[Renew] Error:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi gia hạn Token' }, { status: 500 });
  }
}
