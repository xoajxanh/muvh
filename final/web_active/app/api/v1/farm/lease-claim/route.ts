import { NextRequest, NextResponse } from 'next/server';
import { prisma, ensureInitialSeed } from '@/lib/db';
import { buildSign, MAX_TS_SKEW_SECONDS } from '@/lib/farm-auth';
import { BO_QUA_LV200, BO_QUA_LV50 } from '@/lib/farm-play';

export const dynamic = 'force-dynamic';

// =========================================================================
// [MOD FEATURE]: FARM KC - GIU (LEASE) MOT LO TAI KHOAN DE CHAY
// Mo ta: may bam BAT DAU voi so luong N -> server giu N acc cho may do trong
//        LEASE_PHUT phut. May khac khong nhan duoc nhung acc nay.
//        May crash/tat -> het han -> acc tu ve kho, khong ai phai go tay.
//
// Nguyen tu: dung MOT cau UPDATE ... OUTPUT voi (UPDLOCK, READPAST). Hai may
// bam cung luc KHONG the nhan trung, vi dong nao dang bi khoa thi bo qua.
//
// Hai nguon acc:
//   1. Dong FarmInviterPlay/FarmInviteePlay da co, chua xong, lease tu do
//   2. Acc trong kho CHUA tung chay tren server nay -> INSERT dong moi kem lease
//
// POST /api/v1/farm/lease-claim
// Body: { username, password, mode: "200"|"50", serverId, soLuong,
//         deviceId, deviceName, ts, sign }
// Ky: sign = MD5(username + serverId + soLuong + ts + SALT)
// =========================================================================

const LEASE_PHUT = 15;

export async function POST(req: NextRequest) {
  try {
    await ensureInitialSeed();
    const body = await req.json();

    const username = String(body.username || '').trim().toLowerCase();
    const password = String(body.password || '').trim();
    const mode = String(body.mode || '200').trim();
    const serverId = parseInt(String(body.serverId ?? 0), 10) || 0;
    const soLuong = Math.max(1, Math.min(500, parseInt(String(body.soLuong ?? 0), 10) || 0));
    const deviceId = String(body.deviceId || '').trim();
    const deviceName = String(body.deviceName || '').trim();
    const ts = body.ts;
    const sign = String(body.sign || '');

    if (!username || !password) {
      return NextResponse.json({ ok: false, error: 'Thiếu username hoặc password' }, { status: 400 });
    }
    if (!serverId) {
      return NextResponse.json({ ok: false, error: 'Thiếu serverId' }, { status: 400 });
    }
    if (!deviceId) {
      return NextResponse.json({ ok: false, error: 'Thiếu deviceId' }, { status: 400 });
    }
    const tsNum = Number(ts);
    if (!Number.isFinite(tsNum) || Math.abs(Math.floor(Date.now() / 1000) - tsNum) > MAX_TS_SKEW_SECONDS) {
      return NextResponse.json({ ok: false, error: 'Request hết hạn hoặc ts không hợp lệ' }, { status: 401 });
    }
    if (buildSign([username, serverId, soLuong], ts).toLowerCase() !== sign.toLowerCase()) {
      return NextResponse.json({ ok: false, error: 'Chữ ký không hợp lệ' }, { status: 401 });
    }

    const acc = await (prisma as any).farmAccount.findUnique({
      where: { username },
      include: { ranges: true },
    });
    if (!acc) {
      return NextResponse.json({ ok: false, error: 'Tài khoản không tồn tại' }, { status: 404 });
    }
    if (acc.password !== password) {
      return NextResponse.json({ ok: false, error: 'Sai mật khẩu' }, { status: 401 });
    }

    const laLv200 = mode !== '50';
    const farmLevel = laLv200 ? 200 : 50;
    const bangPlay = laLv200 ? 'FarmInviterPlay' : 'FarmInviteePlay';
    const bangKho = laLv200 ? 'FarmInviter' : 'FarmInvitee';
    const trangThaiXong = laLv200 ? BO_QUA_LV200 : BO_QUA_LV50;

    // Cac dai STT duoc giao cho tai khoan nay tren server nay
    type DaiStt = { from: number; to: number };
    const dai: DaiStt[] = (acc.ranges || [])
      .filter((k: any) => k.farmLevel === farmLevel && k.serverId === serverId)
      .map((k: any) => ({ from: k.rangeFrom, to: k.rangeTo }));

    if (dai.length === 0) {
      return NextResponse.json(
        { ok: false, error: `Tài khoản chưa được giao dải nào ở server ${serverId} (Lv${farmLevel})` },
        { status: 400 },
      );
    }

    const serverName =
      (acc.ranges || []).find((k: any) => k.serverId === serverId && k.serverName)?.serverName || '';

    const dkDai = dai.map((d: DaiStt) => `([stt] >= ${d.from} AND [stt] <= ${d.to})`).join(' OR ');
    const dsXong = trangThaiXong.map((x) => `'${x}'`).join(',');
    const devEsc = deviceId.replace(/'/g, "''");
    const devNameEsc = deviceName.replace(/'/g, "''");
    const svNameEsc = String(serverName).replace(/'/g, "''");
    const creatorEsc = String(acc.createdById).replace(/'/g, "''");

    const nhan: { stt: number; email: string; password: string; status: string }[] = [];

    // ---------------------------------------------------------------------
    // 1) Nhan lai cac dong da co: chua xong VA lease tu do (hoac cua chinh may nay)
    // ---------------------------------------------------------------------
    // =====================================================================
    // [MOD FEATURE]: CHI LAY ACC THAT SU TU DO
    // Ban cu con cho lay lai acc cua CHINH deviceId nay
    // (OR leaseDeviceId = @dev). Khi hai gia lap trung ID - va dieu nay DA xay
    // ra - thi may thu hai "nhan lai" dung nhung acc may thu nhat dang cay.
    // Nay chi lay acc chua ai giu hoac lease da het han. Bam KET THUC se nha
    // lease ngay nen chay lai binh thuong; may crash thi doi lease het han.
    // =====================================================================
    // =====================================================================
    // [MOD FEATURE]: PHAI CO ORDER BY - UPDATE TOP (n) KHONG BAO DAM THU TU
    // Ban cu dung `UPDATE TOP (n) ... FROM` khong ORDER BY -> SQL Server duoc
    // quyen chon n dong BAT KY, nen moi may nhay vao mot cho khac nhau khong
    // theo quy luat (may thi #443, may thi #446), rat kho doi chieu.
    // Dung CTE co ORDER BY [stt] -> luon lay acc STT NHO NHAT con trong.
    // =====================================================================
    // =====================================================================
    // [MOD FEATURE]: ACC "CHO NGUOI MOI" (ACTIVE) XUONG CUOI LO
    // Acc Lv200 da cay xong level va CO MA MOI roi, chi dang cho du 5 luot moi
    // -> cay lai khong duoc gi. Uu tien cay acc chua co ma truoc; chi khi con
    // du suat trong lo moi lay acc ACTIVE de vao kiem tra xem da du moi chua.
    // (Vao game la dat muc tieu ngay vi level da >= 200, nen chi mat vai giay.)
    // Chi ap dung cho Lv200 - Lv50 khong co khai niem nay.
    // =====================================================================
    const layLo = async (soCan: number, chiLayActive: boolean) => {
      if (soCan <= 0) return;
      const dkActive = laLv200
        ? chiLayActive
          ? `AND p.[status] = 'ACTIVE'`
          : `AND p.[status] <> 'ACTIVE'`
        : chiLayActive
          ? `AND 1 = 0`
          : '';
      const sql = `
        WITH cte AS (
          SELECT TOP (${soCan}) p.*
          FROM [dbo].[${bangPlay}] AS p WITH (UPDLOCK, READPAST)
          WHERE p.[serverId] = ${serverId}
            AND p.[status] NOT IN (${dsXong})
            ${dkActive}
            AND (${dkDai})
            AND (p.[leaseUntil] IS NULL
                 OR p.[leaseUntil] < SYSUTCDATETIME())
          ORDER BY p.[stt]
        )
        UPDATE cte
        SET [leaseDeviceId] = N'${devEsc}',
            [leaseDeviceName] = N'${devNameEsc}',
            [leaseUntil] = DATEADD(minute, ${LEASE_PHUT}, SYSUTCDATETIME()),
            [updatedAt] = SYSUTCDATETIME()
        OUTPUT inserted.[stt], inserted.[email], inserted.[password], inserted.[status]
      `;
      const rows = await prisma.$queryRawUnsafe<any[]>(sql);
      for (const r of rows || []) {
        nhan.push({ stt: r.stt, email: r.email, password: r.password || '', status: r.status });
      }
    };

    // Buoc 1: acc dang do dang (chua co ma moi) - uu tien cao nhat
    await layLo(soLuong, false);

    // ---------------------------------------------------------------------
    // 2) Con thieu -> lay acc trong kho CHUA tung chay tren server nay
    // ---------------------------------------------------------------------
    const conThieu = soLuong - nhan.length;
    if (conThieu > 0) {
      const sqlInsert = `
        INSERT INTO [dbo].[${bangPlay}]
            ([id], [masterId], [stt], [email], [password], [serverId], [serverName],
             [status], [leaseDeviceId], [leaseDeviceName], [leaseUntil],
             [createdById], [createdAt], [updatedAt])
        OUTPUT inserted.[stt], inserted.[email], inserted.[password], inserted.[status]
        SELECT TOP (${conThieu})
            CONVERT(NVARCHAR(100), NEWID()), k.[id], k.[stt], k.[email], k.[password],
            ${serverId}, N'${svNameEsc}', 'NEW',
            N'${devEsc}', N'${devNameEsc}',
            DATEADD(minute, ${LEASE_PHUT}, SYSUTCDATETIME()),
            N'${creatorEsc}', SYSUTCDATETIME(), SYSUTCDATETIME()
        FROM [dbo].[${bangKho}] AS k WITH (UPDLOCK, READPAST)
        WHERE (${dkDai})
          AND NOT EXISTS (
                SELECT 1 FROM [dbo].[${bangPlay}] AS p
                WHERE p.[email] = k.[email] AND p.[serverId] = ${serverId}
              )
        ORDER BY k.[stt]
      `;
      // =====================================================================
      // [MOD FEATURE]: HAI MAY CHEN CUNG LUC -> THU LAI
      // Ca hai cung INSERT acc chua co dong Play -> dung unique (email,serverId),
      // mot ben bi tu choi va MAT TRANG ca me INSERT (khong phai chi dong trung).
      // Thu lai toi 3 lan: lan sau nhung acc kia da co dong Play roi nen nhanh 1
      // (UPDATE ... READPAST) hoac NOT EXISTS se loc chung ra, moi may nhan phan
      // con lai cua minh thay vi ve tay khong.
      // =====================================================================
      for (let lan = 1; lan <= 3; lan += 1) {
        const thieu = soLuong - nhan.length;
        if (thieu <= 0) break;
        try {
          const moi = await prisma.$queryRawUnsafe<any[]>(
            sqlInsert.replace(/SELECT TOP \(\d+\)/, `SELECT TOP (${thieu})`),
          );
          for (const r of moi || []) {
            nhan.push({ stt: r.stt, email: r.email, password: r.password || '', status: r.status });
          }
          break;
        } catch (e: any) {
          const laTrung = /duplicate|unique|UNIQUE KEY/i.test(String(e?.message || ''));
          if (!laTrung) throw e;
          if (lan === 3) break;
          // nhuong nhau mot nhip roi thu lai
          await new Promise((r) => setTimeout(r, 120 * lan));
        }
      }
    }

    // =====================================================================
    // Buoc 3: con du suat -> moi lay acc "CHO NGUOI MOI" (ACTIVE) de vao
    // kiem tra xem da du 5 luot moi chua. Xep CUOI lo nen bot cay het acc
    // moi roi mot lan nua moi lon lai nhung acc nay.
    // =====================================================================
    const conSuat = soLuong - nhan.length;
    if (conSuat > 0 && laLv200) {
      await layLo(conSuat, true);
    }

    // Acc chua co ma len truoc, acc cho nguoi moi xuong cuoi; trong moi nhom
    // thi theo STT tang dan.
    nhan.sort((a, b) => {
      const uA = a.status === 'ACTIVE' ? 1 : 0;
      const uB = b.status === 'ACTIVE' ? 1 : 0;
      if (uA !== uB) return uA - uB;
      return a.stt - b.stt;
    });

    return NextResponse.json({
      ok: true,
      mode: laLv200 ? '200' : '50',
      serverId,
      serverName,
      leasePhut: LEASE_PHUT,
      soXin: soLuong,
      soNhan: nhan.length,
      soChoNguoiMoi: nhan.filter((x) => x.status === 'ACTIVE').length,
      accounts: nhan,
    });
  } catch (err: any) {
    return NextResponse.json({ ok: false, error: err.message || 'Lỗi máy chủ' }, { status: 500 });
  }
}
