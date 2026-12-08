# Chuyển sang giao dịch token (TokenTransaction), không migrate tiền cũ

Phương án đã chốt: **không chuyển dữ liệu tiền cũ**. Doanh thu, tổng đã thu và doanh số theo người đều tính từ lúc chuyển đổi. Dữ liệu cũ được backup để tra cứu:

- `Token_old`: bản chụp bảng Token lúc chạy 01.
- `TokenPayment_old`: sổ thanh toán cũ (đổi tên ở 03).
- `TokenNote` (lịch sử thay đổi): giữ nguyên, vẫn hiện ở trang chi tiết.

Mỗi token **còn hạn** được 1 giao dịch **"Đầu kỳ"** 0đ, từ lúc chuyển đổi tới đúng hạn hiện tại, để khách đang dùng không bị văng. Token đã hết hạn thì không có giao dịch, khi gia hạn sẽ bắt đầu từ lúc gia hạn.

Code **không còn tự ALTER/CREATE bảng** lúc chạy. Mọi thay đổi DB nằm trong các file dưới đây, chạy tay bằng SSMS hoặc sqlcmd.

| File | Khi nào | Làm gì |
|---|---|---|
| `01_migrate.sql` | Ngay **trước** khi deploy. Code cũ vẫn chạy bình thường. | Thêm cột/bảng còn thiếu, tạo `TokenTransaction` và `_TokenCutover` (mốc chuyển đổi), chụp `Token_old`, tạo giao dịch Đầu kỳ. Không sửa bảng cũ. |
| `02_verify.sql` | Sau 01, trước deploy. | Chỉ đọc. So token đang chạy theo code cũ và code mới. |
| `03_after_deploy.sql` | Ngay **sau** khi deploy, chạy 1 lần. | Nhặt token tạo hoặc gia hạn bằng code cũ trong lúc chờ, đặt lại `Token.price` = giá mỗi kỳ, sửa hạn cache cho token bị ép Hết hạn, đổi tên `TokenPayment` → `TokenPayment_old`. |
| `99_rollback.sql` | Chỉ khi phải quay về code cũ (deploy code cũ trước rồi chạy). | Đổi tên lại `TokenPayment`, chép giao dịch có tiền về đó, đẩy hạn token bị ép về quá khứ. |

## Trình tự cập nhật

1. Backup DB.
2. Tạm **không tạo / gia hạn token** cho tới khi xong bước 5 (khoảng 5–10 phút). Nếu lỡ thao tác thì 03 vẫn tự nhặt được.
3. Chạy `01_migrate.sql`, rồi `02_verify.sql`:
   - `[1]`: `has_backup = 1`, `tokens_active_without_txn = 0`.
   - `[2]`: không có dòng nào.
4. Build và deploy code mới. Mod chịu 5 lần lỗi (khoảng 5 phút) nên restart server được.
5. Chạy `03_after_deploy.sql`.
6. Mở thử vài token để kiểm tra: bảng Giao dịch (có dòng "Đầu kỳ"), nút Gia hạn có token phụ, công tắc Hết hạn, Dashboard.

**Không** deploy code mới khi chưa chạy `01_migrate.sql`. Code mới đọc bảng `TokenTransaction`, thiếu bảng là API check token lỗi ngay.

## Quy tắc mới (tóm tắt)

- **Còn hạn:** token còn hạn khi có giao dịch chưa xóa với `startAt <= bây giờ < endAt`. Gia hạn sớm không ảnh hưởng kỳ hiện tại.
- **Token phụ:** có giao dịch riêng (tiền riêng), nhưng chỉ chạy khi **cả nó và token cha** đều còn giao dịch hiệu lực. Token cha hết hạn, bị xóa hay bị ép Hết hạn thì token phụ hết theo.
- **Doanh thu:** tính theo **ngày thu tiền** (`paidAt`), cho **người lập giao dịch**.
- **Chồng ngày:** giao dịch cùng token không được chồng ngày. Chạm đầu-cuối thì được.
- **Quyền Sale:** chỉ thao tác token mình tạo. Được gia hạn, thêm và sửa giao dịch (kể cả ngày thu tiền, kể cả token đã hết hạn), nhưng không xóa được. Mọi thao tác ghi log vào token, và vào token cha nếu là token phụ.
- **Quyền Admin:** chỉ Admin xóa / khôi phục giao dịch.
- **Cache:** `Token.expireAt / durationDays / periodStartAt / encryptedToken` chỉ là cache. API check token sinh chuỗi token mới mỗi lần.
