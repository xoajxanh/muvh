import { NextResponse } from 'next/server';
import { prisma } from '@/lib/db';

// =========================================================================
// [MOD FEATURE]: THÔNG BÁO TOÀN HỆ THỐNG GỬI KÈM API CHECK TOKEN
// Mô tả: Lấy thông báo đang có hiệu lực (isActive + startAt <= now <= endAt),
//        nếu có nhiều thì lấy cái bắt đầu muộn nhất. Lỗi DB không được làm hỏng API check token.
// =========================================================================
export async function getActiveNotificationText(): Promise<string | null> {
  try {
    const now = new Date();
    const row = await (prisma as any).notification.findFirst({
      where: { isActive: true, startAt: { lte: now }, endAt: { gte: now } },
      orderBy: { startAt: 'desc' },
    });
    const text = row?.content ? String(row.content).trim() : '';
    return text !== '' ? text : null;
  } catch (e) {
    console.error('[Notification] Failed to load active notification:', e);
    return null;
  }
}

/** Gắn field `notification` vào phản hồi JSON của API check token (bỏ qua 400/5xx). */
export async function attachNotification(res: NextResponse): Promise<NextResponse> {
  if (res.status === 400 || res.status >= 500) return res;
  const text = await getActiveNotificationText();
  if (!text) return res;
  try {
    const body = await res.clone().json();
    if (body && typeof body === 'object' && !Array.isArray(body)) {
      return NextResponse.json({ ...body, notification: text }, { status: res.status });
    }
  } catch {
    // body không phải JSON -> giữ nguyên
  }
  return res;
}
