import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';
import {
  listTxns,
  computeCoverage,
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
// [MOD FEATURE]: GIA HẠN TOKEN (DÙNG CHUNG TOKEN THƯỜNG & SVIP) - THEO GIAO DỊCH
// GET  -> dữ liệu cho form: token chính + các token phụ, giao dịch hiện có (để cảnh báo chồng ngày), giá trị mặc định.
// POST -> body: { items: [{ tokenId, startAt, days, amount, note, paidAt? }] }
//         items[0] là token chính (= id trên URL), các item sau là token phụ của nó (bỏ tick thì không gửi).
//         Mỗi item sinh 1 giao dịch RENEW; giao dịch token phụ trỏ parentTxnId về giao dịch token chính.
//         Chồng ngày với giao dịch sẵn có => từ chối toàn bộ (không ghi gì).
// Ngày bắt đầu mặc định = ngày kết thúc xa nhất hiện có (nếu đã qua thì = bây giờ).
// =========================================================================

function defaultStart(maxEnd: Date | null, now: Date) {
  return maxEnd && maxEnd.getTime() > now.getTime() ? maxEnd : now;
}

export async function GET(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  const token = await prisma.token.findUnique({
    where: { id: params.id },
    include: {
      vipPackage: { select: { price: true } },
      children: { where: { isDeleted: false }, orderBy: { createdAt: 'asc' }, include: { vipPackage: { select: { price: true } } } },
    },
  });
  if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });
  if (!canManage(session, token)) {
    return NextResponse.json({ error: 'Bạn không có quyền xem Token của nhân viên khác!' }, { status: 403 });
  }

  const now = new Date();
  const describe = async (t: any) => {
    const txns = await listTxns(prisma, t.id);
    const cov = computeCoverage(txns, now);
    return {
      id: t.id,
      customerName: t.customerName,
      characterUid: t.characterUid,
      deviceSnMd5: t.deviceSnMd5,
      isTest: t.isTest,
      price: t.vipPackage ? t.vipPackage.price : t.price, // giá gói; token Tùy chỉnh (không gắn gói) thì dùng giá đã lưu
      createdById: t.createdById,
      maxEnd: cov.maxEnd,
      defaultStartAt: defaultStart(cov.maxEnd, now),
      defaultDays: 30, // gia hạn mặc định 1 tháng, không lấy theo số ngày của lần gia hạn trước
      txns: txns.map((x: any) => ({ id: x.id, startAt: x.startAt, endAt: x.endAt })),
    };
  };

  return NextResponse.json({
    main: await describe(token),
    children: await Promise.all(token.children.map(describe)),
    type: token.type,
  });
}

export async function POST(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });

  try {
    const { id } = params;
    const token = await prisma.token.findUnique({ where: { id }, include: { parent: true } });
    if (!token) return NextResponse.json({ error: 'Token không tồn tại' }, { status: 404 });
    if (!canManage(session, token)) {
      return NextResponse.json({ error: 'Bạn không có quyền gia hạn Token của nhân viên khác!' }, { status: 403 });
    }
    if (token.isDeleted) {
      return NextResponse.json({ error: 'Token đã bị xóa logic, hãy khôi phục trước khi gia hạn' }, { status: 400 });
    }
    if (token.parentId) {
      return NextResponse.json({ error: 'Token phụ được gia hạn cùng Token cha (trong form gia hạn của Token cha), hoặc thêm giao dịch tay ở trang chi tiết.' }, { status: 400 });
    }

    // Sale được gia hạn cả token đã hết hạn (bản chất là tạo giao dịch mới); mọi thao tác đều ghi log, Sale không xóa được giao dịch.
    const now = new Date();

    const body = await req.json();
    const rawItems: any[] = Array.isArray(body.items) ? body.items : [];
    if (rawItems.length === 0 || rawItems[0].tokenId !== id) {
      return NextResponse.json({ error: 'Dữ liệu gia hạn không hợp lệ' }, { status: 400 });
    }

    const children = await prisma.token.findMany({ where: { parentId: id, isDeleted: false } });
    const childMap = new Map(children.map((c) => [c.id, c]));

    // Kiểm tra từng dòng trước khi ghi
    const items: { tok: any; startAt: Date; endAt: Date; days: number; amount: number; note: string; paidAt: Date }[] = [];
    const seen = new Set<string>();
    for (let i = 0; i < rawItems.length; i++) {
      const it = rawItems[i];
      const tok = i === 0 ? token : childMap.get(it.tokenId);
      const label = i === 0 ? 'Token chính: ' : `Token phụ ${tok?.customerName || tok?.characterUid || it.tokenId}: `;
      if (!tok) return NextResponse.json({ error: `${label}không phải token phụ của token này` }, { status: 400 });
      if (seen.has(tok.id)) return NextResponse.json({ error: `${label}bị lặp` }, { status: 400 });
      seen.add(tok.id);
      if (!canManage(session, tok)) return NextResponse.json({ error: `${label}bạn không có quyền gia hạn` }, { status: 403 });

      const days = Number(it.days);
      const amount = Number(it.amount ?? 0);
      let startAt = parseDate(it.startAt);
      if (!startAt) return NextResponse.json({ error: `${label}ngày bắt đầu không hợp lệ` }, { status: 400 });
      // Không để hở / chồng giây giữa kỳ cũ và kỳ mới (bot quét đúng lúc đó sẽ báo hết hạn oan):
      // nếu ngày bắt đầu (tính theo phút) trùng phút kết thúc của một giao dịch, hoặc chỉ cách < 1 phút sau đó -> khớp đúng giây kết thúc.
      for (const t of await listTxns(prisma, tok.id)) {
        if ((t as any).isDeleted) continue;
        const endMs = new Date((t as any).endAt).getTime();
        const diff = startAt.getTime() - endMs;
        if (Math.floor(startAt.getTime() / 60000) === Math.floor(endMs / 60000) || (diff >= 0 && diff < 60000)) {
          startAt = new Date(endMs);
          break;
        }
      }
      if (!isFinite(days) || days <= 0) return NextResponse.json({ error: `${label}số ngày không hợp lệ` }, { status: 400 });
      if (!isFinite(amount) || amount < 0) return NextResponse.json({ error: `${label}số tiền không hợp lệ` }, { status: 400 });
      const endAt = new Date(startAt.getTime() + days * DAY_MS);

      const conflict = findOverlap(await listTxns(prisma, tok.id), startAt, endAt);
      if (conflict) return NextResponse.json({ error: overlapMessage(conflict, label) }, { status: 400 });

      const paidAt = parseDate(it.paidAt) || now;

      items.push({
        tok,
        startAt,
        endAt,
        days: roundDays(endAt.getTime() - startAt.getTime()),
        amount: tok.isTest ? 0 : amount,
        note: it.note ? String(it.note).trim() : '',
        paidAt,
      });
    }

    await prisma.$transaction(
      async (tx) => {
        let mainTxnId: string | null = null;
        for (let i = 0; i < items.length; i++) {
          const it = items[i];
          // Kiểm tra lại trong transaction (tránh 2 người gia hạn cùng lúc)
          const conflict = findOverlap(await listTxns(tx, it.tok.id), it.startAt, it.endAt);
          if (conflict) throw new Error(overlapMessage(conflict));

          const created: { id: string } = await tx.tokenTransaction.create({
            data: {
              tokenId: it.tok.id,
              parentTxnId: i === 0 ? null : mainTxnId,
              type: 'RENEW',
              startAt: it.startAt,
              endAt: it.endAt,
              days: it.days,
              amount: it.amount,
              paidAt: it.paidAt,
              note: it.note || null,
              createdById: session.userId,
            },
          });
          if (i === 0) mainTxnId = created.id;

          await tx.token.update({
            where: { id: it.tok.id },
            data: { activityAt: now, ...(it.tok.isTest ? {} : { price: it.amount }) },
          });
          await syncTokenCache(tx, it.tok.id);
          await writeTxnLog(tx, it.tok, session, 'RENEW', `gia hạn${i > 0 ? ' (kèm token cha)' : ''}: ${describeTxn(it)}.`);
        }
      },
      { timeout: 20000 },
    );

    return NextResponse.json({ success: true, message: `Gia hạn thành công ${items.length} token!` });
  } catch (err: any) {
    console.error('[Renew] Error:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi gia hạn Token' }, { status: 500 });
  }
}
