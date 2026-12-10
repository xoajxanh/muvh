import { prisma } from '@/lib/db';
import { generateEncryptedToken, generateSvipEncryptedToken } from '@/lib/keygen';

// =========================================================================
// [MOD FEATURE]: GIAO DỊCH TOKEN (TokenTransaction)
// Mô tả: Mỗi lần tạo / gia hạn / điều chỉnh token là 1 giao dịch (startAt, endAt, days, amount).
//  - Token còn hạn khi có giao dịch chưa xóa: startAt <= now < endAt (gia hạn sớm không ảnh hưởng kỳ hiện tại).
//  - Chuỗi token gửi cho Mod sinh động theo "vùng phủ liên tục" tính từ giao dịch đang hiệu lực.
//  - Token.expireAt / durationDays / periodStartAt / encryptedToken chỉ là cache, tính lại sau mỗi thay đổi.
//  - Giao dịch của cùng 1 token không được chồng ngày.
// =========================================================================

type Db = typeof prisma | any;

export const DAY_MS = 86400 * 1000;
const TOUCH_MS = 1000; // 2 giao dịch cách nhau <= 1s coi như liền mạch

export interface TxnLike {
  id: string;
  startAt: Date;
  endAt: Date;
  days: number;
  amount: number;
  isDeleted?: boolean;
}

export interface Coverage {
  active: TxnLike | null; // giao dịch đang hiệu lực
  start: Date | null; // đầu vùng phủ liên tục (= active.startAt)
  end: Date | null; // cuối vùng phủ liên tục (nối các giao dịch liền nhau sau active)
  days: number; // (end - start) tính theo ngày
  next: TxnLike | null; // giao dịch tương lai gần nhất (khi chưa có active)
  last: TxnLike | null; // giao dịch có endAt lớn nhất
  maxEnd: Date | null;
}

export function roundDays(ms: number) {
  return Math.round((ms / DAY_MS) * 1e6) / 1e6;
}

export function computeCoverage(txnsIn: TxnLike[], now = new Date()): Coverage {
  const txns = txnsIn
    .filter((t) => !t.isDeleted)
    .map((t) => ({ ...t, startAt: new Date(t.startAt), endAt: new Date(t.endAt) }))
    .sort((a, b) => a.startAt.getTime() - b.startAt.getTime());
  const nowMs = now.getTime();

  let last: TxnLike | null = null;
  for (const t of txns) if (!last || t.endAt.getTime() > last.endAt.getTime()) last = t;

  let active: TxnLike | null = null;
  for (const t of txns) {
    if (t.startAt.getTime() <= nowMs && nowMs < t.endAt.getTime()) {
      if (!active || t.startAt.getTime() > active.startAt.getTime()) active = t;
    }
  }

  let start: Date | null = null;
  let end: Date | null = null;
  if (active) {
    start = active.startAt;
    let endMs = active.endAt.getTime();
    let extended = true;
    while (extended) {
      extended = false;
      for (const t of txns) {
        if (t.startAt.getTime() <= endMs + TOUCH_MS && t.endAt.getTime() > endMs) {
          endMs = t.endAt.getTime();
          extended = true;
        }
      }
    }
    end = new Date(endMs);
  }

  let next: TxnLike | null = null;
  if (!active) {
    for (const t of txns) {
      if (t.startAt.getTime() > nowMs && (!next || t.startAt.getTime() < next.startAt.getTime())) next = t;
    }
  }

  return {
    active,
    start,
    end,
    days: start && end ? roundDays(end.getTime() - start.getTime()) : 0,
    next,
    last,
    maxEnd: last ? last.endAt : null,
  };
}

const MIN_MS = 60 * 1000;
/** Coi giây = 00: so sánh theo phút. */
export const floorMin = (ms: number) => Math.floor(ms / MIN_MS) * MIN_MS;

/** Giao dịch (chưa xóa) bị chồng ngày với khoảng [start, end), so sánh theo phút (giây coi như 00).
 *  Chạm đầu-cuối (bắt đầu mới = kết thúc cũ, cùng phút) thì không tính là chồng. */
export function findOverlap(txns: TxnLike[], start: Date, end: Date, excludeId?: string): TxnLike | null {
  const s = floorMin(start.getTime());
  const e = floorMin(end.getTime());
  for (const t of txns) {
    if (t.isDeleted || t.id === excludeId) continue;
    if (floorMin(new Date(t.startAt).getTime()) < e && floorMin(new Date(t.endAt).getTime()) > s) return t;
  }
  return null;
}

export function fmtVN(d: Date | string | null | undefined) {
  if (!d) return '-';
  return new Date(d).toLocaleString('vi-VN', { timeZone: 'Asia/Ho_Chi_Minh' });
}

export function overlapMessage(t: TxnLike, label = '') {
  return `${label}Bị trùng / chồng ngày với giao dịch ${fmtVN(t.startAt)} → ${fmtVN(t.endAt)}. Hãy chọn lại ngày bắt đầu hoặc số ngày.`;
}

export async function listTxns(db: Db, tokenId: string): Promise<TxnLike[]> {
  return db.tokenTransaction.findMany({
    where: { tokenId, isDeleted: false },
    orderBy: { startAt: 'asc' },
  });
}

/** Sinh chuỗi token (customer hoặc SVIP) cho khoảng [start, end). */
export function buildTokenString(token: any, start: Date, end: Date): string {
  const days = roundDays(end.getTime() - start.getTime());
  if (token.type === 'SVIP') {
    return generateSvipEncryptedToken({
      deviceSnMd5: token.deviceSnMd5,
      characterUid: token.characterUid,
      mainTier: token.characterReincarnation,
      subTier: token.characterReincarnationSecondary,
      durationDays: days,
      startTimeUnix: Math.floor(start.getTime() / 1000),
    }).encryptedToken;
  }
  let telegrams: string[];
  try {
    telegrams = JSON.parse(token.adminTelegrams);
  } catch {
    telegrams = ['@admin1', '@admin2'];
  }
  return generateEncryptedToken({
    deviceSnMd5: token.deviceSnMd5,
    characterUid: token.characterUid,
    durationDays: days,
    expireAtUnix: Math.floor(end.getTime() / 1000),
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
    activeTabMapVip: token.activeTabMapVip,
    characterReincarnation: token.characterReincarnation,
    characterReincarnationSecondary: token.characterReincarnationSecondary,
    adminTelegrams: telegrams,
  }).encryptedToken;
}

/**
 * Tính lại cache trên bảng Token từ giao dịch:
 *  expireAt = endAt xa nhất, durationDays / periodStartAt theo kỳ đang hiệu lực (hoặc kỳ cuối),
 *  encryptedToken theo vùng phủ hiện tại (hoặc kỳ cuối nếu đã hết hạn).
 */
export async function syncTokenCache(db: Db, tokenId: string) {
  const token = await db.token.findUnique({ where: { id: tokenId } });
  if (!token) return null;
  const txns = await listTxns(db, tokenId);
  const cov = computeCoverage(txns);
  if (!cov.last) {
    return token; // chưa có giao dịch nào -> giữ nguyên
  }
  const ref = cov.active || cov.next || cov.last;
  const strStart = cov.active ? cov.start! : new Date(ref.startAt);
  const strEnd = cov.active ? cov.end! : new Date(ref.endAt);
  return db.token.update({
    where: { id: tokenId },
    data: {
      expireAt: cov.maxEnd,
      durationDays: cov.active ? cov.days : ref.days,
      periodStartAt: strStart,
      encryptedToken: buildTokenString(token, strStart, strEnd),
    },
  });
}

export type TxnStatus = 'ACTIVE' | 'EXPIRING_SOON' | 'EXPIRED' | 'PENDING' | 'FORCE_EXPIRED' | 'DELETED';

/**
 * Hạn dùng thật của token phụ = phần giao nhau giữa vùng phủ của nó và vùng phủ của token cha:
 * token phụ còn giao dịch nhưng token cha hết hạn thì token phụ vẫn hết hạn theo cha.
 */
export function combineCoverage(own: Coverage, parentCov: Coverage | null): Coverage {
  if (!parentCov) return own;
  if (!own.active || !parentCov.active) {
    return { ...own, active: null, start: null, end: null, days: 0, next: own.active ? parentCov.next : own.next };
  }
  const start = own.start!.getTime() > parentCov.start!.getTime() ? own.start! : parentCov.start!;
  const end = own.end!.getTime() < parentCov.end!.getTime() ? own.end! : parentCov.end!;
  return { ...own, start, end, days: roundDays(end.getTime() - start.getTime()) };
}

/** Trạng thái thật của token theo giao dịch. Token phụ: truyền parent + parentCov (token cha hết hạn thì token phụ hết hạn theo). */
export function statusFromCoverage(token: any, parent: any | null, cov: Coverage, now = new Date(), parentCov: Coverage | null = null): TxnStatus {
  if (token.isDeleted || parent?.isDeleted) return 'DELETED';
  if (token.forceExpired || parent?.forceExpired) return 'FORCE_EXPIRED';
  const eff = combineCoverage(cov, parent ? parentCov : null);
  if (!eff.active) return eff.next ? 'PENDING' : 'EXPIRED';
  if (eff.end && eff.end.getTime() - now.getTime() <= 3 * DAY_MS) return 'EXPIRING_SOON';
  return 'ACTIVE';
}

/** Trạng thái + vùng phủ thực tế của 1 token (tự nạp giao dịch của token cha nếu là token phụ). */
export async function tokenRuntime(db: Db, token: any, parent: any | null, now = new Date()) {
  const txns = await listTxns(db, token.id);
  const own = computeCoverage(txns, now);
  const parentCov = parent ? computeCoverage(await listTxns(db, parent.id), now) : null;
  const eff = combineCoverage(own, parentCov);
  return { txns, own, parentCov, eff, status: statusFromCoverage(token, parent, own, now, parentCov) };
}

/** Gắn txnStatus + totalPaid + coverage cho danh sách token (1 truy vấn cho cả trang). */
export async function attachTxnInfo<T extends { id: string }>(db: Db, tokens: T[]): Promise<(T & { txnStatus: TxnStatus; totalPaid: number; coverageEnd: Date | null })[]> {
  if (tokens.length === 0) return [];
  const ids = Array.from(new Set([...tokens.map((t) => t.id), ...tokens.map((t: any) => t.parent?.id || t.parentId).filter(Boolean)]));
  const rows: any[] = await db.tokenTransaction.findMany({
    where: { tokenId: { in: ids }, isDeleted: false },
    select: { id: true, tokenId: true, startAt: true, endAt: true, days: true, amount: true },
  });
  const byToken = new Map<string, any[]>();
  for (const r of rows) {
    if (!byToken.has(r.tokenId)) byToken.set(r.tokenId, []);
    byToken.get(r.tokenId)!.push(r);
  }
  const now = new Date();
  return tokens.map((t: any) => {
    const txns = byToken.get(t.id) || [];
    const cov = computeCoverage(txns, now);
    const pid = t.parent?.id || t.parentId;
    const parentCov = pid ? computeCoverage(byToken.get(pid) || [], now) : null;
    return {
      ...t,
      txnStatus: statusFromCoverage(t, pid ? t.parent || {} : null, cov, now, parentCov),
      totalPaid: txns.reduce((s, x) => s + (Number(x.amount) || 0), 0),
      coverageEnd: combineCoverage(cov, parentCov).end,
    };
  });
}

/** Quyền thao tác giao dịch: ADMIN mọi token; SALE (quản trị viên) chỉ token mình tạo. */
export function canManage(session: { role: string; userId: string }, token: { createdById: string }) {
  return session.role === 'ADMIN' || token.createdById === session.userId;
}

export function parseDate(v: any): Date | null {
  if (v === undefined || v === null || v === '') return null;
  const d = new Date(v);
  return isNaN(d.getTime()) ? null : d;
}

export function describeTxn(t: { startAt: any; endAt: any; days: number; amount: number; paidAt?: any; note?: string | null }) {
  return `${fmtVN(t.startAt)} → ${fmtVN(t.endAt)} (${t.days} ngày), ${Number(t.amount || 0).toLocaleString('vi-VN')} đ${t.paidAt ? `, thu ngày ${fmtVN(t.paidAt)}` : ''}${t.note ? `, ghi chú: ${t.note}` : ''}`;
}

/** Giao dịch đầu tiên khi tạo token. */
export async function createInitialTxn(
  db: Db,
  p: { tokenId: string; startAt: Date; endAt: Date; amount: number; createdById: string; note?: string | null },
) {
  return db.tokenTransaction.create({
    data: {
      tokenId: p.tokenId,
      type: 'CREATE',
      startAt: p.startAt,
      endAt: p.endAt,
      days: roundDays(p.endAt.getTime() - p.startAt.getTime()),
      amount: p.amount,
      paidAt: new Date(),
      createdById: p.createdById,
      note: p.note ?? null,
    },
  });
}

/**
 * Ghi log thao tác giao dịch vào token, và nếu là token phụ thì ghi thêm vào token cha
 * (để Admin xem ở token cha là biết Sale đã làm gì với cả nhóm).
 */
export async function writeTxnLog(db: Db, token: any, session: { userId: string; displayName: string; role: string }, action: string, detail: string) {
  const who = `[${session.displayName}${session.role === 'SALE' ? ' - Sale' : ''}]`;
  await db.tokenNote.create({ data: { tokenId: token.id, createdById: session.userId, action, detail: `${who} ${detail}` } });
  if (token.parentId) {
    await db.tokenNote.create({
      data: {
        tokenId: token.parentId,
        createdById: session.userId,
        action,
        detail: `${who} [Token phụ ${token.customerName || ''} UID ${token.characterUid} / máy ${String(token.deviceSnMd5).slice(0, 10)}…] ${detail}`,
      },
    });
  }
}
