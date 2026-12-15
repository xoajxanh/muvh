import { NextRequest, NextResponse } from 'next/server';
import { prisma, ensureInitialSeed } from '@/lib/db';
import { attachNotification } from '@/lib/notification';
import crypto from 'crypto';
import { listTxns, computeCoverage, buildTokenString } from '@/lib/transactions';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: API XÁC THỰC BẢN QUYỀN ONLINE CHO BẢN CLIENT (SVIP)
// Mô tả: Kiểm tra token active theo Device SN MD5 và Character UID (hỗ trợ UID = "ALL").
//        Ghi nhận lịch sử đăng nhập DeviceLoginHistory khi isLogin = 1.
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

    if (!sn) {
      return NextResponse.json({ error: 'LH zalo: 0923144441' }, { status: 400 });
    }

    const cleanSn = sn.trim();
    const cleanUid = (uid || '').trim();

    // Tìm tất cả token SVIP còn hiệu lực của máy này (khớp UID hoặc ALL)
    const matchingTokens = await prisma.token.findMany({
      where: {
        deviceSnMd5: cleanSn,
        type: 'SVIP',
        isDeleted: false,
        characterUid: cleanUid !== '' ? { in: [cleanUid, 'ALL', 'all'] } : { in: ['ALL', 'all'] },
      },
      orderBy: { createdAt: 'desc' },
    });

    let token = null;
    if (matchingTokens.length > 0) {
      // Ưu tiên token gán đích danh UID nhân vật, nếu không có mới lấy token ALL
      token = matchingTokens.find((t) => t.characterUid.toUpperCase() === cleanUid.toUpperCase()) ||
              matchingTokens.find((t) => t.characterUid.toUpperCase() === 'ALL') ||
              matchingTokens[0];
    }

    if (!token) {
      // Kiểm tra xem có token SVIP nào bị xóa không
      const deletedToken = await prisma.token.findFirst({
        where: {
          deviceSnMd5: cleanSn,
          type: 'SVIP',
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

    // Kiểm tra hạn theo giao dịch đang hiệu lực (startAt <= now < endAt) + cờ 'Hết hạn' giả lập
    const now = new Date();
    const cov = computeCoverage(await listTxns(prisma, token.id), now);
    if (token.forceExpired || !cov.active || !cov.start || !cov.end) {
      return NextResponse.json({
        error: 'LH zalo: 0923144441',
        status: 'EXPIRED',
        isExpired: true,
        expireAt: cov.maxEnd || token.expireAt,
      }, { status: 403 });
    }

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
      console.error('[SVIP Update] Failed to update lastOnline:', updateErr);
    }

    // Cờ bật tab MAP VIP (AUTO FARM GOLD) cho Client không admin; ký theo mã máy + cờ + hạn để Client kiểm tra
    const mapVip = Boolean(token.activeTabMapVip);
    const mapVipExp = Math.floor(cov.end.getTime() / 1000);
    const mapVipSalt = process.env.MOD_SECRET_SALT || 'MUVH_SECRET_SALT_XOAI';
    const mapVipSig = crypto
      .createHash('md5')
      .update(`${cleanSn}|${mapVip ? 1 : 0}|${mapVipExp}${mapVipSalt}`)
      .digest('hex')
      .toLowerCase();

    return NextResponse.json({
      success: true,
      status: 'ACTIVE',
      mapVip,
      mapVipExp,
      mapVipSig,
      isExpired: false,
      token: buildTokenString(token, cov.start, cov.end),
      expireAt: cov.end,
      durationDays: cov.days,
      characterUid: token.characterUid,
      mainTier: token.characterReincarnation,
      subTier: token.characterReincarnationSecondary,
    });
  } catch (err: any) {
    return NextResponse.json({ error: 'LH zalo: 0923144441' }, { status: 500 });
  }
}
