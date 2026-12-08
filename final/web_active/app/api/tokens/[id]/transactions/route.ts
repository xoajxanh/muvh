import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';
import {
  listTxns,
  computeCoverage,
  tokenRuntime,
  findOverlap,
  overlapMessage,
  syncTokenCache,
  canManage,
  parseDate,
  roundDays,
  describeTxn,
  DAY_MS,
  writeTxnLog,
} from '@/lib/transactions';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: BẢNG GIAO DỊCH CỦA TOKEN (CRUD CỨU HỘ DỮ LIỆU)
// GET  -> danh sách giao dịch (Admin thấy cả dòng đã xóa), tổng tiền, quyền thao tác.
// POST -> thêm giao dịch tay: { startAt, days, amount, note, paidAt? (Admin) }
// Quyền: Admin mọi token; Sale (quản trị viên) chỉ token mình tạo, kể cả token đã hết hạn; chỉ Admin được xóa.
// Mọi thao tác ghi log vào token (và token cha nếu là token phụ).
// =========================================================================

export async function GET(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  const token = await prisma.token.findUnique({ where: { id: params.id }, include: { parent: true } });
  if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });
  if (!canManage(session, token)) {
    return NextResponse.json({ error: 'Bạn không có quyền xem Token của nhân viên khác!' }, { status: 403 });
  }

  const isAdmin = session.role === 'ADMIN';
  const rows = await prisma.tokenTransaction.findMany({
    where: { tokenId: token.id, ...(isAdmin ? {} : { isDeleted: false }) },
    include: { createdBy: { select: { id: true, displayName: true, username: true } } },
    orderBy: { startAt: 'desc' },
  });
  const alive = rows.filter((r) => !r.isDeleted);
  const now = new Date();
  const cov = computeCoverage(alive, now);
  const rt = await tokenRuntime(prisma, token, token.parent, now);

  return NextResponse.json({
    transactions: rows.map((r) => ({
      ...r,
      isActive: !!cov.active && cov.active.id === r.id,
      isFuture: !r.isDeleted && new Date(r.startAt).getTime() > now.getTime(),
    })),
    totalPaid: alive.reduce((s, r) => s + (Number(r.amount) || 0), 0),
    status: rt.status,
    coverageEnd: rt.eff.end,
    parentCoverageEnd: rt.parentCov ? rt.parentCov.end : null,
    isSubToken: !!token.parentId,
    canEdit: true,
    canDelete: isAdmin,
    canEditPaidAt: true,
  });
}

export async function POST(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });

  try {
    const token = await prisma.token.findUnique({ where: { id: params.id } });
    if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });
    if (!canManage(session, token)) {
      return NextResponse.json({ error: 'Bạn không có quyền thao tác Token của nhân viên khác!' }, { status: 403 });
    }
    if (token.isDeleted) {
      return NextResponse.json({ error: 'Token đã bị xóa logic, hãy khôi phục trước' }, { status: 400 });
    }

    const body = await req.json();
    const startAt = parseDate(body.startAt);
    const days = Number(body.days);
    const amount = Number(body.amount ?? 0);
    if (!startAt) return NextResponse.json({ error: 'Ngày bắt đầu không hợp lệ' }, { status: 400 });
    if (!isFinite(days) || days <= 0) return NextResponse.json({ error: 'Số ngày không hợp lệ' }, { status: 400 });
    if (!isFinite(amount) || amount < 0) return NextResponse.json({ error: 'Số tiền không hợp lệ' }, { status: 400 });
    const endAt = new Date(startAt.getTime() + days * DAY_MS);
    const now = new Date();
    const paidAt = parseDate(body.paidAt) || now;
    const note = body.note ? String(body.note).trim() : '';

    const data = {
      startAt,
      endAt,
      days: roundDays(endAt.getTime() - startAt.getTime()),
      amount: token.isTest ? 0 : amount,
      paidAt,
      note: note || null,
    };

    const created = await prisma.$transaction(
      async (tx) => {
        const conflict = findOverlap(await listTxns(tx, token.id), startAt, endAt);
        if (conflict) throw new Error(overlapMessage(conflict));
        const row = await tx.tokenTransaction.create({
          data: { ...data, tokenId: token.id, type: 'MANUAL', createdById: session.userId },
        });
        await tx.token.update({ where: { id: token.id }, data: { activityAt: now } });
        await syncTokenCache(tx, token.id);
        await writeTxnLog(tx, token, session, 'TXN_CREATE', `thêm giao dịch: ${describeTxn(data)}.`);
        return row;
      },
      { timeout: 20000 },
    );

    return NextResponse.json({ success: true, transaction: created, message: 'Đã thêm giao dịch' });
  } catch (err: any) {
    console.error('[Txn create] Error:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi thêm giao dịch' }, { status: 400 });
  }
}
