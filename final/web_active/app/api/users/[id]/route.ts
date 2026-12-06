import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser, hashPassword, clearLockCache } from '@/lib/auth';
import { prisma } from '@/lib/db';

export async function PUT(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session || session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Không có quyền (Chỉ Admin)' }, { status: 403 });
  }

  try {
    const { id } = params;
    const body = await req.json();
    const { displayName, newPassword, isLocked } = body;

    const target = await prisma.user.findUnique({ where: { id } });
    if (!target) return NextResponse.json({ error: 'Tài khoản không tồn tại' }, { status: 404 });
    if (target.role === 'ADMIN') {
      return NextResponse.json({ error: 'Không thể thao tác lên tài khoản Admin tại đây' }, { status: 403 });
    }

    const updateData: any = {};
    if (displayName) updateData.displayName = displayName.trim();
    if (typeof isLocked === 'boolean') updateData.isLocked = isLocked;
    if (newPassword && newPassword.trim() !== '') {
      updateData.passwordHash = hashPassword(newPassword.trim());
    }

    const updatedUser = await prisma.user.update({
      where: { id },
      data: updateData,
      select: { id: true, username: true, displayName: true, role: true, isLocked: true, updatedAt: true },
    });
    clearLockCache(id);

    return NextResponse.json({ success: true, user: updatedUser });
  } catch (err: any) {
    return NextResponse.json({ error: err.message || 'Lỗi khi cập nhật tài khoản' }, { status: 500 });
  }
}

export async function DELETE(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session || session.role !== 'ADMIN') {
    return NextResponse.json({ error: 'Không có quyền (Chỉ Admin)' }, { status: 403 });
  }

  try {
    const { id } = params;
    if (id === session.userId) {
      return NextResponse.json({ error: 'Không thể tự xóa chính mình' }, { status: 400 });
    }

    const target = await prisma.user.findUnique({ where: { id }, include: { _count: { select: { tokens: true } } } });
    if (!target) return NextResponse.json({ error: 'Tài khoản không tồn tại' }, { status: 404 });
    if (target.role === 'ADMIN') {
      return NextResponse.json({ error: 'Không thể xóa tài khoản Admin' }, { status: 403 });
    }
    if (target._count.tokens > 0) {
      return NextResponse.json({
        error: `Tài khoản này đã tạo ${target._count.tokens} token nên không thể xóa. Hãy dùng chức năng Khóa tài khoản.`,
      }, { status: 400 });
    }

    await prisma.user.delete({
      where: { id },
    });
    clearLockCache(id);

    return NextResponse.json({ success: true, message: 'Đã xóa người dùng' });
  } catch (err: any) {
    return NextResponse.json({ error: 'Không thể xóa tài khoản (đang có dữ liệu liên quan như nhật ký/mẫu tin nhắn). Hãy dùng chức năng Khóa tài khoản.' }, { status: 500 });
  }
}
