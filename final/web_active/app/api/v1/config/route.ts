import { NextRequest, NextResponse } from 'next/server';
import { prisma, ensureInitialSeed } from '@/lib/db';
import { attachNotification } from '@/lib/notification';
import { listTxns, computeCoverage, combineCoverage, buildTokenString } from '@/lib/transactions';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: HỖ TRỢ TOKEN PHỤ (PARENT - CHILD SUB-TOKEN)
// Mô tả: Kiểm tra kế thừa trạng thái ACTIVE/EXPIRED và đóng gói expire_time theo Token Cha
// =========================================================================

export async function GET(req: NextRequest) {
  return attachNotification(await handleCheck(req));
}

async function handleCheck(req: NextRequest): Promise<NextResponse> {
  try {
    await ensureInitialSeed();
    const { searchParams } = new URL(req.url);
    const sn = searchParams.get('sn');
    const uid = searchParams.get('uid');
    const roleName = searchParams.get('name') || searchParams.get('roleName') || '';
    const serverName = searchParams.get('server') || searchParams.get('serverName') || '';
    const isLogin = searchParams.get('isLogin') === '1';

    if (!sn || !uid) {
      return NextResponse.json({ error: 'LH zalo: 0923144441' }, { status: 400 });
    }

    const cleanSn = sn.trim();
    const cleanUid = uid.trim();

    const token = await prisma.token.findFirst({
      where: {
        deviceSnMd5: cleanSn,
        characterUid: cleanUid,
        type: { not: 'SVIP' },
        isDeleted: false,
      },
      include: {
        parent: true,
      },
      orderBy: { createdAt: 'desc' },
    });

    if (!token) {
      // Kiểm tra xem có token đã bị xóa hay không để báo lỗi chính xác
      const deletedToken = await prisma.token.findFirst({
        where: {
          deviceSnMd5: cleanSn,
          characterUid: cleanUid,
          type: { not: 'SVIP' },
          isDeleted: true,
        },
        orderBy: { createdAt: 'desc' },
      });

      if (deletedToken) {
        return NextResponse.json({
          error: 'LH zalo: 0923144441',
          status: 'DELETED',
          isDeleted: true,
        }, { status: 403 });
      }

      return NextResponse.json({
        error: 'LH zalo: 0923144441',
        status: 'NOT_FOUND',
      }, { status: 444 });
    }

    const now = new Date();

    // =========================================================================
    // [MOD FEATURE]: KIỂM TRA HẠN THEO GIAO DỊCH (TokenTransaction)
    // - Token còn hạn khi có giao dịch chưa xóa: startAt <= now < endAt (gia hạn sớm không ảnh hưởng kỳ hiện tại).
    // - Token phụ: phải còn giao dịch của CHÍNH NÓ và token cha cũng phải còn hạn (cha hết hạn thì phụ hết theo),
    //   token cha chưa xóa / chưa bị ép hết hạn. Hạn dùng = phần giao nhau của 2 vùng phủ.
    // - Chuỗi token sinh động theo vùng phủ liên tục hiện tại (không dùng chuỗi lưu sẵn).
    // =========================================================================
    const isSub = !!(token.parentId && token.parent);
    const isDeviceSub = isSub && token.parent!.deviceSnMd5 !== token.deviceSnMd5;
    const subInfo = isSub
      ? {
          isSubToken: true,
          subTokenType: isDeviceSub ? 'DEVICE' : 'CHARACTER',
          parentCharacterUid: token.parent!.characterUid,
          parentDeviceSnMd5: token.parent!.deviceSnMd5,
        }
      : { isSubToken: false };

    if (isSub && token.parent!.isDeleted) {
      return NextResponse.json({ error: 'LH zalo: 0923144441', status: 'DELETED', isDeleted: true, ...subInfo }, { status: 403 });
    }

    const ownCov = computeCoverage(await listTxns(prisma, token.id), now);
    const cov = isSub ? combineCoverage(ownCov, computeCoverage(await listTxns(prisma, token.parent!.id), now)) : ownCov;
    const forced = token.forceExpired || (isSub && token.parent!.forceExpired);
    if (forced || !cov.active || !cov.start || !cov.end) {
      return NextResponse.json({
        error: 'LH zalo: 0923144441',
        status: 'EXPIRED',
        isExpired: true,
        expireAt: cov.maxEnd || token.expireAt,
        ...subInfo,
      }, { status: 403 });
    }

    const activeTokenToReturn = buildTokenString(token, cov.start, cov.end);
    const activeExpireAt = cov.end;
    const activeDurationDays = cov.days;

    // =========================================================================
    // [MOD FEATURE]: CHỐNG CHƠI SONG SONG TRÊN CÙNG MÃ MÁY (ANTI-CONCURRENT 75S)
    // Mô tả: Kiểm tra nếu trên cùng mã máy có nhân vật/token khác vừa online trong vòng 75s
    // =========================================================================
    const thresholdDate = new Date(now.getTime() - 75 * 1000);
    const concurrentToken = await prisma.token.findFirst({
      where: {
        id: { not: token.id },
        deviceSnMd5: cleanSn,
        isDeleted: false,
        lastOnline: { gte: thresholdDate },
      },
      orderBy: { lastOnline: 'desc' },
    });

    if (concurrentToken) {
      const otherName = concurrentToken.lastCharacterName || concurrentToken.characterUid || 'khác';
      return NextResponse.json({
        error: 'LH zalo: 0923144441',
        status: 'CONCURRENT_BLOCKED',
      }, { status: 403 });
    }

    // =========================================================================
    // [MOD FEATURE]: CẬP NHẬT TRẠNG THÁI ONLINE VÀ THÔNG TIN NHÂN VẬT (HEARTBEAT)
    // Mô tả: Lưu lastOnline, lastCharacterName, lastServerName mỗi khi client ping
    // =========================================================================
    try {
      await prisma.token.update({
        where: { id: token.id },
        data: {
          lastOnline: now,
          ...(roleName && roleName.trim() !== '' ? { lastCharacterName: roleName.trim() } : {}),
          ...(serverName && serverName.trim() !== '' ? { lastServerName: serverName.trim() } : {}),
        },
      });
    } catch (updateErr) {
      console.error('[Config Update] Failed to update lastOnline:', updateErr);
    }

    return NextResponse.json({
      success: true,
      status: 'ACTIVE',
      isExpired: false,
      token: activeTokenToReturn,
      expireAt: activeExpireAt,
      durationDays: activeDurationDays,
      isSubToken: isSub,
      ...(isSub ? { parentCharacterUid: token.parent!.characterUid } : {}),
    });
  } catch (err: any) {
    return NextResponse.json({ error: 'LH zalo: 0923144441' }, { status: 500 });
  }
}
