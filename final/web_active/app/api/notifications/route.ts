import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma, ensureInitialSeed } from '@/lib/db';

export const dynamic = 'force-dynamic';

// Thông báo toàn hệ thống: CHỈ ADMIN. Thời gian client gửi lên là ISO (UTC).

function parseDate(v: any): Date | null {
  if (!v) return null;
  const d = new Date(v);
  return isNaN(d.getTime()) ? null : d;
}

export async function GET(req: NextRequest) {
  await ensureInitialSeed();
  const session = await getSessionUser(req);
  if (!session || session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Chỉ Admin mới có quyền quản lý Thông báo' }, { status: 403 });
  }
  const notifications = await (prisma as any).notification.findMany({ orderBy: { startAt: 'desc' } });
  return NextResponse.json({ notifications });
}

export async function POST(req: NextRequest) {
  await ensureInitialSeed();
  const session = await getSessionUser(req);
  if (!session || session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Chỉ Admin mới có quyền quản lý Thông báo' }, { status: 403 });
  }

  try {
    const body = await req.json();
    const content = String(body.content || '').trim();
    const startAt = parseDate(body.startAt);
    const endAt = parseDate(body.endAt);

    if (!content) return NextResponse.json({ error: 'Vui lòng nhập nội dung thông báo' }, { status: 400 });
    if (!startAt || !endAt) return NextResponse.json({ error: 'Ngày giờ bắt đầu / kết thúc không hợp lệ' }, { status: 400 });
    if (endAt <= startAt) return NextResponse.json({ error: 'Ngày giờ kết thúc phải sau ngày giờ bắt đầu' }, { status: 400 });

    const created = await (prisma as any).notification.create({
      data: {
        content,
        startAt,
        endAt,
        isActive: body.isActive === undefined ? true : Boolean(body.isActive),
        createdById: session.userId,
      },
    });
    return NextResponse.json({ success: true, notification: created });
  } catch (err: any) {
    return NextResponse.json({ error: err.message || 'Lỗi khi thêm thông báo' }, { status: 500 });
  }
}
