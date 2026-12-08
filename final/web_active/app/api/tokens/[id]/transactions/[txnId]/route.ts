import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';
import {
  listTxns,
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
// [MOD FEATURE]: SỬA / XÓA / KHÔI PHỤC 1 GIAO DỊCH
// PUT    -> { startAt, days, amount, note, paidAt }   (Admin + Sale tạo token, kể cả token đã hết hạn)
// DELETE -> xóa mềm (chỉ Admin). ?action=restore để khôi phục (chỉ Admin, vẫn chặn chồng ngày).
// Mọi thao tác ghi log trước / sau vào token.
// =========================================================================

async function load(req: NextRequest, params: { id: string; txnId: string }) {
  const session = await getSessionUser(req);
  if (!session) return { error: NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 }) };
  const token = await prisma.token.findUnique({ where: { id: params.id } });
  if (!token) return { error: NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 }) };
  if (!canManage(session, token)) {
    return { error: NextResponse.json({ error: 'Bạn không có quyền thao tác Token của nhân viên khác!' }, { status: 403 }) };
  }
  const txn = await prisma.tokenTransaction.findUnique({ where: { id: params.txnId } });
  if (!txn || txn.tokenId !== token.id) {
    return { error: NextResponse.json({ error: 'Giao dịch không tồn tại' }, { status: 404 }) };
  }
  return { session, token, txn };
}

export async function PUT(req: NextRequest, { params }: { params: { id: string; txnId: string } }) {
  const ctx = await load(req, params);
  if (ctx.error) return ctx.error;
  const { session, token, txn } = ctx as any;

  try {
    if (txn.isDeleted) return NextResponse.json({ error: 'Giao dịch đã bị xóa, hãy khôi phục trước khi sửa' }, { status: 400 });
    const body = await req.json();
    const startAt = body.startAt !== undefined ? parseDate(body.startAt) : new Date(txn.startAt);
    const days = body.days !== undefined ? Number(body.days) : txn.days;
    const amount = body.amount !== undefined ? Number(body.amount) : txn.amount;
    if (!startAt) return NextResponse.json({ error: 'Ngày bắt đầu không hợp lệ' }, { status: 400 });
    if (!isFinite(days) || days <= 0) return NextResponse.json({ error: 'Số ngày không hợp lệ' }, { status: 400 });
    if (!isFinite(amount) || amount < 0) return NextResponse.json({ error: 'Số tiền không hợp lệ' }, { status: 400 });
    const endAt = new Date(startAt.getTime() + days * DAY_MS);
    let paidAt = new Date(txn.paidAt);
    if (body.paidAt !== undefined) paidAt = parseDate(body.paidAt) || paidAt;
    const note = body.note !== undefined ? (body.note ? String(body.note).trim() : null) : txn.note;

    const data = {
      startAt,
      endAt,
      days: roundDays(endAt.getTime() - startAt.getTime()),
      amount: token.isTest ? 0 : amount,
      paidAt,
      note,
    };

    const updated = await prisma.$transaction(
      async (tx) => {
        const conflict = findOverlap(await listTxns(tx, token.id), startAt, endAt, txn.id);
        if (conflict) throw new Error(overlapMessage(conflict));
        const row = await tx.tokenTransaction.update({ where: { id: txn.id }, data: { ...data, updatedById: session.userId } });
        await tx.token.update({ where: { id: token.id }, data: { activityAt: new Date() } });
        await syncTokenCache(tx, token.id);
        await writeTxnLog(tx, token, session, 'TXN_UPDATE', `sửa giao dịch. Trước: ${describeTxn(txn)}. Sau: ${describeTxn(data)}.`);
        return row;
      },
      { timeout: 20000 },
    );
    return NextResponse.json({ success: true, transaction: updated, message: 'Đã cập nhật giao dịch' });
  } catch (err: any) {
    console.error('[Txn update] Error:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi sửa giao dịch' }, { status: 400 });
  }
}

export async function DELETE(req: NextRequest, { params }: { params: { id: string; txnId: string } }) {
  const ctx = await load(req, params);
  if (ctx.error) return ctx.error;
  const { session, token, txn } = ctx as any;
  if (session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Chỉ Admin mới được xóa / khôi phục giao dịch' }, { status: 403 });
  }

  const restore = new URL(req.url).searchParams.get('action') === 'restore';
  try {
    await prisma.$transaction(
      async (tx) => {
        if (restore) {
          if (!txn.isDeleted) throw new Error('Giao dịch chưa bị xóa');
          const conflict = findOverlap(await listTxns(tx, token.id), new Date(txn.startAt), new Date(txn.endAt), txn.id);
          if (conflict) throw new Error(overlapMessage(conflict, 'Không khôi phục được: '));
          await tx.tokenTransaction.update({
            where: { id: txn.id },
            data: { isDeleted: false, deletedAt: null, deletedById: null, updatedById: session.userId },
          });
        } else {
          if (txn.isDeleted) throw new Error('Giao dịch đã bị xóa');
          await tx.tokenTransaction.update({
            where: { id: txn.id },
            data: { isDeleted: true, deletedAt: new Date(), deletedById: session.userId },
          });
        }
        await tx.token.update({ where: { id: token.id }, data: { activityAt: new Date() } });
        await syncTokenCache(tx, token.id);
        await writeTxnLog(tx, token, session, restore ? 'TXN_RESTORE' : 'TXN_DELETE', `${restore ? 'khôi phục' : 'xóa'} giao dịch: ${describeTxn(txn)}.`);
      },
      { timeout: 20000 },
    );
    return NextResponse.json({ success: true, message: restore ? 'Đã khôi phục giao dịch' : 'Đã xóa giao dịch' });
  } catch (err: any) {
    console.error('[Txn delete] Error:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi xóa giao dịch' }, { status: 400 });
  }
}
