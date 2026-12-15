import { NextRequest, NextResponse } from 'next/server';
import { getSessionUser } from '@/lib/auth';
import { prisma } from '@/lib/db';
import { listTxns, computeCoverage, statusFromCoverage, syncTokenCache } from '@/lib/transactions';

export async function GET(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) {
    return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  }

  const { id } = params;
  const token = await prisma.token.findUnique({
    where: { id },
    include: {
      createdBy: { select: { id: true, username: true, displayName: true, role: true } },
      notes: {
        include: {
          createdBy: { select: { id: true, username: true, displayName: true } },
        },
        orderBy: { createdAt: 'desc' },
      },
    },
  });

  if (!token || token.type !== 'SVIP') {
    return NextResponse.json({ error: 'Token SVIP không tồn tại' }, { status: 404 });
  }

  if (session.role === 'SALE' && token.createdById !== session.userId) {
    return NextResponse.json({ error: 'Bạn không có quyền xem Token của nhân viên khác!' }, { status: 403 });
  }

  const now = new Date();
  const txns = await listTxns(prisma, token.id);
  const cov = computeCoverage(txns, now);
  const txnStatus = statusFromCoverage(token, null, cov, now);
  const status = txnStatus === 'FORCE_EXPIRED' ? 'EXPIRED' : txnStatus;

  return NextResponse.json({
    token: {
      ...token,
      isExpired: status === 'EXPIRED' || status === 'PENDING',
      isExpiringSoon: status === 'EXPIRING_SOON',
      status,
      txnStatus,
      effectiveExpireAt: cov.end || cov.maxEnd || token.expireAt,
      activeStartAt: cov.start,
      nextStartAt: cov.next ? cov.next.startAt : null,
      totalPaid: txns.reduce((sum, t) => sum + (Number(t.amount) || 0), 0),
    },
  });
}

export async function PUT(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) {
    return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  }

  try {
    const { id } = params;
    const existingToken = await prisma.token.findUnique({ where: { id } });
    if (!existingToken || existingToken.type !== 'SVIP') {
      return NextResponse.json({ error: 'Không tìm thấy Token SVIP' }, { status: 404 });
    }

    if (session.role === 'SALE' && existingToken.createdById !== session.userId) {
      return NextResponse.json({ error: 'Bạn không có quyền chỉnh sửa Token của người khác!' }, { status: 403 });
    }

    const body = await req.json();
    const {
      deviceSnMd5,
      characterUid,
      customerName,
      mainTier,
      subTier,
      isTest,
      notes,
      activeTabMapVip,
    } = body;
    // Ngày bắt đầu / số ngày / giá: không sửa ở đây nữa, chỉ đổi qua Gia hạn hoặc bảng giao dịch

    const cleanDeviceSn = deviceSnMd5 ? String(deviceSnMd5).trim() : existingToken.deviceSnMd5;
    const cleanUid = characterUid ? String(characterUid).trim() : existingToken.characterUid;

    if (cleanUid.toUpperCase() === 'ALL' && session.role !== 'ADMIN') {
      return NextResponse.json({
        error: 'Chỉ Quản trị viên (Admin) mới có quyền tạo hoặc đổi Token SVIP sang UID ALL!',
      }, { status: 403 });
    }

    const parsedMain = mainTier !== undefined ? Number(mainTier) : existingToken.characterReincarnation;
    const parsedSub = subTier !== undefined ? Number(subTier) : existingToken.characterReincarnationSecondary;
    const parsedIsTest = isTest !== undefined ? Boolean(isTest) : existingToken.isTest;

    const updatedToken = await prisma.token.update({
      where: { id },
      data: {
        deviceSnMd5: cleanDeviceSn,
        characterUid: cleanUid,
        customerName: customerName !== undefined ? (customerName ? String(customerName).trim() : null) : existingToken.customerName,
        activityAt: new Date(),
        characterReincarnation: parsedMain,
        characterReincarnationSecondary: parsedSub,
        isTest: parsedIsTest,
        activeTabMapVip: activeTabMapVip !== undefined ? Boolean(activeTabMapVip) : existingToken.activeTabMapVip,
        ...(parsedIsTest ? { price: 0 } : {}),
      },
    });
    // Sinh lại chuỗi token theo cấu hình mới (hạn lấy từ giao dịch)
    await syncTokenCache(prisma, id);

    if (notes && String(notes).trim() !== '') {
      await prisma.tokenNote.create({
        data: {
          tokenId: id,
          createdById: session.userId,
          action: 'UPDATE',
          detail: String(notes).trim(),
        },
      });
    }

    return NextResponse.json({
      success: true,
      token: updatedToken,
      message: 'Cập nhật Token SVIP thành công!',
    });
  } catch (err: any) {
    console.error('[SVIP Tokens] Error updating token:', err);
    return NextResponse.json({ error: err.message || 'Lỗi khi cập nhật Token SVIP' }, { status: 500 });
  }
}

export async function DELETE(req: NextRequest, { params }: { params: { id: string } }) {
  const session = await getSessionUser(req);
  if (!session) {
    return NextResponse.json({ error: 'Chưa đăng nhập' }, { status: 401 });
  }

  const { id } = params;
  const token = await prisma.token.findUnique({ where: { id } });
  if (!token || token.type !== 'SVIP') {
    return NextResponse.json({ error: 'Không tìm thấy Token SVIP' }, { status: 404 });
  }

  if (session.role === 'SALE' && token.createdById !== session.userId) {
    return NextResponse.json({ error: 'Bạn không có quyền xóa Token của người khác!' }, { status: 403 });
  }

  const { searchParams } = new URL(req.url);
  const action = searchParams.get('action') || 'soft';

  if (action === 'restore') {
    await prisma.token.update({
      where: { id },
      data: { isDeleted: false, deletedAt: null },
    });
    await prisma.tokenNote.create({
      data: {
        tokenId: id,
        createdById: session.userId,
        action: 'RESTORE',
        detail: 'Đã khôi phục Token SVIP',
      },
    });
    return NextResponse.json({ success: true, message: 'Đã khôi phục Token SVIP' });
  }

  if (action === 'hard' && session.role === 'ADMIN') {
    await prisma.tokenNote.deleteMany({ where: { tokenId: id } });
    await prisma.tokenTransaction.deleteMany({ where: { tokenId: id } });
    await prisma.token.delete({ where: { id } });
    return NextResponse.json({ success: true, message: 'Đã xóa vĩnh viễn Token SVIP' });
  }

  // Soft delete
  await prisma.token.update({
    where: { id },
    data: { isDeleted: true, deletedAt: new Date() },
  });

  await prisma.tokenNote.create({
    data: {
      tokenId: id,
      createdById: session.userId,
      action: 'SOFT_DELETE',
      detail: 'Đã xóa (thu hồi) Token SVIP',
    },
  });

  return NextResponse.json({ success: true, message: 'Đã thu hồi Token SVIP' });
}
