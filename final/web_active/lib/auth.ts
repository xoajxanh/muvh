import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { cookies } from 'next/headers';
import { NextRequest } from 'next/server';

const JWT_SECRET = process.env.JWT_SECRET || 'MUVH_SUPER_SECRET_JWT_KEY_2026_XOAI';

export interface UserSession {
  userId: string;
  username: string;
  displayName: string;
  role: 'ADMIN' | 'SALE';
}

export function hashPassword(password: string): string {
  return bcrypt.hashSync(password, 10);
}

export function comparePassword(password: string, hash: string): boolean {
  return bcrypt.compareSync(password, hash);
}

export function signJwtToken(payload: UserSession): string {
  return jwt.sign(payload, JWT_SECRET, { expiresIn: '7d' });
}

export function verifyJwtToken(token: string): UserSession | null {
  try {
    return jwt.verify(token, JWT_SECRET) as UserSession;
  } catch (e) {
    return null;
  }
}

export async function getSessionUser(req?: NextRequest): Promise<UserSession | null> {
  let token: string | undefined;

  if (req) {
    const authHeader = req.headers.get('authorization');
    if (authHeader && authHeader.startsWith('Bearer ')) {
      token = authHeader.substring(7);
    } else {
      token = req.cookies.get('muvh_session')?.value;
    }
  } else {
    const cookieStore = cookies();
    token = cookieStore.get('muvh_session')?.value;
  }

  if (!token) return null;
  const session = verifyJwtToken(token);
  if (!session) return null;
  // Tài khoản bị khóa thì phiên đang đăng nhập cũng mất hiệu lực (cache ngắn để giảm truy vấn DB)
  if (session.role !== 'ADMIN' && (await isUserLocked(session.userId))) return null;
  return session;
}

const lockCache = new Map<string, { locked: boolean; ts: number }>();

export function clearLockCache(userId?: string) {
  if (userId) lockCache.delete(userId);
  else lockCache.clear();
}

async function isUserLocked(userId: string): Promise<boolean> {
  const hit = lockCache.get(userId);
  if (hit && Date.now() - hit.ts < 10000) return hit.locked;
  try {
    const { prisma } = await import('./db');
    const u = await prisma.user.findUnique({ where: { id: userId }, select: { isLocked: true } });
    const locked = !u || u.isLocked; // tài khoản đã bị xóa cũng coi như không hợp lệ
    lockCache.set(userId, { locked, ts: Date.now() });
    return locked;
  } catch {
    return false; // lỗi DB: không chặn nhầm
  }
}
