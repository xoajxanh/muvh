import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma, ensurePaymentSchema } from '@/lib/db';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: CÔNG TẮC "HẾT HẠN" GIẢ LẬP (CHỈ ADMIN) - DÙNG CHUNG TOKEN THƯỜNG & SVIP
// Body: { enabled: boolean }
//  - Bật : forceExpired = true, expireAt = hiện tại - 1s (token cha thì token phụ cũng theo).
//          Mọi chỗ kiểm tra hạn (API check token của Mod, danh sách, dashboard) đều thấy đã hết hạn.
//  - Tắt : forceExpired = false, expireAt tính lại như bình thường = (ngày bắt đầu kỳ hoặc ngày tạo) + số ngày;
//          token phụ thì lấy lại hạn của token cha.
//  Chuỗi token (encryptedToken) không đổi nên tắt đi là dùng lại được ngay.
// =========================================================================
export async function POST(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  if (session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Chỉ Admin mới được dùng chức năng này' }, { status: 403 });
  }

  try {
    await ensurePaymentSchema();
    const { id } = params;
    const token = await prisma.token.findUnique({ where: { id }, include: { parent: true } });
    if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });

    const body = await req.json();
    const enabled = Boolean(body.enabled);

    let newExpireAt: Date;
    if (enabled) {
      newExpireAt = new Date(Date.now() - 1000);
    } else if (token.parentId && token.parent) {
      newExpireAt = new Date(token.parent.expireAt);
    } else {
      const base = new Date((token as any).periodStartAt ?? token.createdAt);
      newExpireAt = new Date(base.getTime() + token.durationDays * 86400 * 1000);
    }

    const [updated] = await prisma.$transaction([
      prisma.token.update({
        where: { id },
        data: { forceExpired: enabled, expireAt: newExpireAt, activityAt: new Date() },
      }),
      // Token phụ (không tự bị ép riêng) kế thừa hạn của token cha
      prisma.token.updateMany({ where: { parentId: id, forceExpired: false }, data: { expireAt: newExpireAt } }),
      prisma.tokenNote.create({
        data: {
          tokenId: id,
          createdById: session.userId,
          action: 'UPDATE',
          detail: enabled
            ? 'Admin bật HẾT HẠN (giả lập) cho Token này.'
            : `Admin tắt HẾT HẠN (giả lập). Hạn tính lại: ${newExpireAt.toLocaleString('vi-VN')}.`,
        },
      }),
    ]);

    return NextResponse.json({
      success: true,
      token: updated,
      message: enabled ? 'Đã chuyển Token sang trạng thái HẾT HẠN' : 'Đã tắt Hết hạn, Token tính hạn lại như bình thường',
    });
  } catch (err: any) {
    console.error('[ForceExpire] Error:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi đổi trạng thái hết hạn' }, { status: 500 });
  }
}
