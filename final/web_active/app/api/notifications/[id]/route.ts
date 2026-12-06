import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';

export const dynamic = 'force-dynamic';

function parseDate(v: any): Date | null {
  if (!v) return null;
  const d = new Date(v);
  return isNaN(d.getTime()) ? null : d;
}

export async function PUT(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session || session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Chỉ Admin mới có quyền quản lý Thông báo' }, { status: 403 });
  }

  try {
    const { id } = params;
    const body = await req.json();
    const current = await (prisma as any).notification.findUnique({ where: { id } });
    if (!current) return NextResponse.json({ error: 'Không tìm thấy thông báo' }, { status: 404 });

    const data: any = {};
    if (body.content !== undefined) {
      const content = String(body.content).trim();
      if (!content) return NextResponse.json({ error: 'Nội dung thông báo không được để trống' }, { status: 400 });
      data.content = content;
    }
    if (body.startAt !== undefined) {
      const d = parseDate(body.startAt);
      if (!d) return NextResponse.json({ error: 'Ngày giờ bắt đầu không hợp lệ' }, { status: 400 });
      data.startAt = d;
    }
    if (body.endAt !== undefined) {
      const d = parseDate(body.endAt);
      if (!d) return NextResponse.json({ error: 'Ngày giờ kết thúc không hợp lệ' }, { status: 400 });
      data.endAt = d;
    }
    if (body.isActive !== undefined) data.isActive = Boolean(body.isActive);

    const finalStart: Date = data.startAt || current.startAt;
    const finalEnd: Date = data.endAt || current.endAt;
    if (finalEnd <= finalStart) {
      return NextResponse.json({ error: 'Ngày giờ kết thúc phải sau ngày giờ bắt đầu' }, { status: 400 });
    }

    const updated = await (prisma as any).notification.update({ where: { id }, data });
    return NextResponse.json({ success: true, notification: updated });
  } catch (err: any) {
    return NextResponse.json({ error: err.message || 'Lỗi khi cập nhật thông báo' }, { status: 500 });
  }
}

export async function DELETE(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session || session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Chỉ Admin mới có quyền quản lý Thông báo' }, { status: 403 });
  }

  try {
    await (prisma as any).notification.delete({ where: { id: params.id } });
    return NextResponse.json({ success: true, message: 'Đã xóa thông báo' });
  } catch (err: any) {
    return NextResponse.json({ error: err.message || 'Lỗi khi xóa thông báo' }, { status: 500 });
  }
}
