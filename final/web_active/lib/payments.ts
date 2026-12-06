import { prisma, ensurePaymentSchema } from '@/lib/db';

// =========================================================================
// [MOD FEATURE]: SỔ THANH TOÁN TOKEN (TokenPayment)
// Mô tả: Mỗi lần tạo / gia hạn token ghi 1 dòng. Doanh thu tính theo paidAt (ngày thu tiền),
//        không còn dồn vào tháng tạo token. Token.price = tổng các dòng (để hiển thị).
// =========================================================================

type Db = typeof prisma | any;

/** Ghi dòng thanh toán lúc tạo token. */
export async function recordCreatePayment(
  db: Db,
  params: { tokenId: string; amount: number; days: number; startAt: Date; endAt: Date; createdById?: string | null; note?: string | null },
) {
  await ensurePaymentSchema();
  return db.tokenPayment.create({
    data: {
      tokenId: params.tokenId,
      type: 'CREATE',
      amount: params.amount,
      days: params.days,
      startAt: params.startAt,
      endAt: params.endAt,
      paidAt: new Date(),
      createdById: params.createdById ?? null,
      note: params.note ?? null,
    },
  });
}

/**
 * Khi admin/sale sửa tay ô "Giá" trong form chỉnh sửa token: coi như sửa nhầm số tiền,
 * chênh lệch được cộng vào dòng CREATE (tháng tạo) để tổng sổ luôn = price và không méo các tháng gia hạn.
 */
export async function syncPriceToLedger(db: Db, token: { id: string; createdAt: Date; expireAt: Date; durationDays: number; createdById: string }, newPrice: number) {
  const agg = await db.tokenPayment.aggregate({ where: { tokenId: token.id }, _sum: { amount: true } });
  const sum = agg._sum.amount || 0;
  const delta = newPrice - sum;
  if (Math.abs(delta) < 0.0001) return;

  const createRow = await db.tokenPayment.findFirst({ where: { tokenId: token.id, type: 'CREATE' }, orderBy: { paidAt: 'asc' } });
  if (createRow) {
    await db.tokenPayment.update({ where: { id: createRow.id }, data: { amount: createRow.amount + delta } });
  } else {
    await db.tokenPayment.create({
      data: {
        tokenId: token.id,
        type: 'CREATE',
        amount: delta,
        days: token.durationDays,
        startAt: token.createdAt,
        endAt: token.expireAt,
        paidAt: token.createdAt,
        createdById: token.createdById,
        note: 'Điều chỉnh giá',
      },
    });
  }
}
