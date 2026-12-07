import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: TÙY CHỌN GIAO DIỆN THEO TÀI KHOẢN (VD: CỘT HIỂN THỊ CỦA DANH SÁCH TOKEN)
// GET  -> { prefs: {...} }
// PUT  -> body { key, value } : ghi đè 1 khóa trong prefs của tài khoản đang đăng nhập
// =========================================================================
function parse(raw: string | null | undefined): Record<string, any> {
  if (!raw) return {};
  try {
    const v = JSON.parse(raw);
    return v && typeof v === 'object' ? v : {};
  } catch {
    return {};
  }
}

export async function GET(req: NextRequest) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  try {
    const u = await prisma.user.findUnique({ where: { id: session.userId }, select: { uiPrefs: true } });
    return NextResponse.json({ prefs: parse(u?.uiPrefs) });
  } catch {
    return NextResponse.json({ prefs: {} });
  }
}

export async function PUT(req: NextRequest) {
  const session = await getSessionUser(req);
  if (!session) return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  try {
    const { key, value } = await req.json();
    if (!key || typeof key !== 'string' || key.length > 100) {
      return NextResponse.json({ error: 'Khóa không hợp lệ' }, { status: 400 });
    }
    const u = await prisma.user.findUnique({ where: { id: session.userId }, select: { uiPrefs: true } });
    const prefs = parse(u?.uiPrefs);
    prefs[key] = value;
    const json = JSON.stringify(prefs);
    if (json.length > 20000) return NextResponse.json({ error: 'Dữ liệu quá lớn' }, { status: 400 });
    await prisma.user.update({ where: { id: session.userId }, data: { uiPrefs: json } });
    return NextResponse.json({ success: true });
  } catch (err: any) {
    return NextResponse.json({ error: err.message || 'Lỗi lưu tùy chọn' }, { status: 500 });
  }
}
