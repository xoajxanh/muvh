import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';

// =========================================================================
// [MOD FEATURE]: CHUYỂN QUYỀN SỞ HỮU TOKEN (Chỉ Admin)
// Đổi người tạo của TOÀN BỘ token của 1 tài khoản sang tài khoản khác (kể cả token đã xóa / hết hạn / SVIP).
// Giao dịch giữ nguyên người lập nên doanh số đã ghi nhận không đổi.
// =========================================================================
export async function POST(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session || session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Không có quyền (Chỉ Admin)' }, { status: 403 });
  }

  try {
    const { id } = params;
    const { toUserId } = await req.json();
    if (!toUserId) return NextResponse.json({ error: 'Chưa chọn người nhận' }, { status: 400 });
    if (toUserId === id) return NextResponse.json({ error: 'Người nhận phải khác người chuyển' }, { status: 400 });

    const [from, to] = await Promise.all([
      prisma.user.findUnique({ where: { id } }),
      prisma.user.findUnique({ where: { id: String(toUserId) } }),
    ]);
    if (!from || !to) return NextResponse.json({ error: 'Tài khoản không tồn tại' }, { status: 404 });
    if (to.isLocked) return NextResponse.json({ error: 'Tài khoản nhận đang bị khóa' }, { status: 400 });

    const count = await prisma.$transaction(
      async (tx) => {
        const tokens = await tx.token.findMany({ where: { createdById: from.id }, select: { id: true } });
        if (tokens.length === 0) return 0;
        await tx.token.updateMany({ where: { createdById: from.id }, data: { createdById: to.id } });
        await tx.tokenNote.createMany({
          data: tokens.map((t) => ({
            tokenId: t.id,
            createdById: session.userId,
            action: 'UPDATE',
            detail: `Admin [${session.displayName}] chuyển quyền sở hữu từ [${from.displayName}] sang [${to.displayName}].`,
          })),
        });
        return tokens.length;
      },
      { maxWait: 10000, timeout: 60000 }
    );

    return NextResponse.json({ success: true, count });
  } catch (err: any) {
    return NextResponse.json({ error: err.message || 'Lỗi khi chuyển quyền sở hữu' }, { status: 500 });
  }
}
