import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';
import { syncTokenCache } from '@/lib/transactions';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: CÔNG TẮC "HẾT HẠN" GIẢ LẬP (CHỈ ADMIN) - DÙNG CHUNG TOKEN THƯỜNG & SVIP
// Body: { enabled: boolean }
//  - Chỉ bật / tắt cờ forceExpired, KHÔNG đụng tới ngày tháng hay giao dịch.
//  - API check token: token bị ép (hoặc token cha bị ép) => trả về hết hạn.
//  - Tắt đi là token chạy lại theo giao dịch như bình thường.
// =========================================================================
export async function POST(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  if (session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Chỉ Admin mới được dùng chức năng này' }, { status: 403 });
  }

  try {
    const { id } = params;
    const token = await prisma.token.findUnique({ where: { id } });
    if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });

    const body = await req.json();
    const enabled = Boolean(body.enabled);

    const [updated] = await prisma.$transaction([
      prisma.token.update({
        where: { id },
        data: { forceExpired: enabled, activityAt: new Date() },
      }),
      prisma.tokenNote.create({
        data: {
          tokenId: id,
          createdById: session.userId,
          action: 'UPDATE',
          detail: enabled
            ? 'Admin bật HẾT HẠN (giả lập) cho Token này (token phụ đi kèm cũng bị chặn).'
            : 'Admin tắt HẾT HẠN (giả lập). Token chạy lại theo giao dịch.',
        },
      }),
    ]);

    // Cache hạn (expireAt...) luôn theo giao dịch, kể cả dữ liệu cũ bị code trước đẩy về quá khứ
    await syncTokenCache(prisma, id);
    const kids = await prisma.token.findMany({ where: { parentId: id }, select: { id: true } });
    for (const k of kids) await syncTokenCache(prisma, k.id);

    return NextResponse.json({
      success: true,
      token: updated,
      message: enabled ? 'Đã chuyển Token sang trạng thái HẾT HẠN' : 'Đã tắt Hết hạn, Token chạy lại theo giao dịch',
    });
  } catch (err: any) {
    console.error('[ForceExpire] Error:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi đổi trạng thái hết hạn' }, { status: 500 });
  }
}
