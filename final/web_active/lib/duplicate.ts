import { prisma } from '@/lib/db';

// =========================================================================
// [MOD FEATURE]: CHẶN TRÙNG CẶP MÃ MÁY MD5 + UID VỚI TOKEN ĐANG HOẠT ĐỘNG
// Đang hoạt động = chưa xóa, chưa ép hết hạn, còn hạn (kể cả gói chưa tới ngày bắt đầu). Xét trên mọi nhân viên.
// Token SVIP là loại riêng, không tính. Trả về câu báo lỗi nếu trùng, null nếu được phép.
// =========================================================================
export async function activeDuplicateError(
  deviceSnMd5: string,
  characterUid: string,
  role: string,
  excludeId?: string
): Promise<string | null> {
  const dup = await prisma.token.findFirst({
    where: {
      deviceSnMd5: deviceSnMd5.trim(),
      characterUid: characterUid.trim(),
      type: { not: 'SVIP' },
      isDeleted: false,
      forceExpired: false,
      expireAt: { gte: new Date() },
      ...(excludeId ? { id: { not: excludeId } } : {}),
    },
    include: { createdBy: { select: { displayName: true } } },
  });
  if (!dup) return null;

  const message = 'Cặp Mã máy + UID này đang có Token còn hoạt động, không thể thêm. Vui lòng liên hệ Admin.';
  // Chỉ Admin được thấy token trùng là của ai (Sale không được xem khách của người khác)
  if (role !== 'ADMIN') return message;
  return `${message} (Khách: ${dup.customerName || 'Chưa nhập'}, người tạo: ${dup.createdBy?.displayName || '?'})`;
}
