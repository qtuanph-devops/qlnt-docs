# Mô hình dữ liệu và miền nghiệp vụ

## 1. Phân tách Database theo Bounded Context (nhánh `dev`)

Mỗi microservice có dữ liệu tách biệt và **không join/đọc-ghi trực tiếp database của service khác**. Toàn bộ file SQL tạo bảng thủ công nằm trong [database/](database/README.md):

| Service | Database PostgreSQL | Cache | Bảng sở hữu |
|---|---|---|---|
| `identity` | `qlnt_identity` | Redis 7 | `residents`, `users`, `resident_apartment_numbers` |
| `property` | `qlnt_property` | — | `apartments`, `resident_projection`, `apartment_occupancies` |
| `billing` | `qlnt_billing` | — | `bills`, `apartment_fee_units`, `payments`, `outbox_events`, `billing_requests` |
| `notification` | `qlnt_notification` | — | `notifications`, `manual_notifications`, `notification_batches`, `notification_dead_letters` |
| `bff` | Không | — | Stateless, tổng hợp dữ liệu từ `identity`, `property`, `billing` |
| `reporting` | Không | — | Stateless, tổng hợp báo cáo & xuất `.xlsx` từ `identity`, `property`, `billing` |
| `gateway` | Không | — | Stateless reverse proxy |

*(Monolith cũ `services/core` trên nhánh `staging`/`main` vẫn dùng chung 1 database `bluemoon_db` với `ddl-auto=update`.)*

## 2. Chi tiết các bảng theo từng database

### `qlnt_identity` ([01-qlnt_identity.sql](database/01-qlnt_identity.sql))
- `residents`: thông tin cá nhân cư dân (`full_name`, `email` unique, `phone`, `age`, `gender`, `role`, `status`, `created_at`).
- `users`: tài khoản đăng nhập (`name` unique, BCrypt `password_hash`, `role`, `activation`, `resident_id` FK tới `residents`, `date_created`).
- `resident_apartment_numbers`: bảng ánh xạ `(resident_id, apartment_number)`.
- Dữ liệu OTP và phiên đăng ký tạm được lưu trên **Redis 7** (prefix `identity:`), hỗ trợ chạy nhiều replica mà không mất OTP.

### `qlnt_property` ([02-qlnt_property.sql](database/02-qlnt_property.sql))
- `apartments`: thông tin căn hộ (`apartment_number` unique, `room_number`, `floor`, `area NUMERIC(10,2)`, `status`, `type`, `version`).
- `resident_projection`: bản sao read-only thông tin cư dân từ `identity` (`resident_id` PK) phục vụ hiển thị nhanh trong property.
- `apartment_occupancies`: lịch sử/trạng thái ở thực tế `(apartment_id, resident_id, start_date, end_date, status, billing_status)`. Ràng buộc `uq_occupancy_active` đảm bảo chỉ có 1 bản ghi `ACTIVE` cho mỗi cặp `(apartment_id, resident_id)`; cột `billing_status` (`PENDING`/`DONE`) dùng kích hoạt xuất hóa đơn lần đầu cho cư dân đầu tiên.

### `qlnt_billing` ([03-qlnt_billing.sql](database/03-qlnt_billing.sql))
- `bills`: hóa đơn gắn với `apartment_number` (`bill_type`, `amount NUMERIC(14,2)`, `due_date`, `status`, `reminder_sent_on`, trường QR/transaction/payment reference, `version`).
- `apartment_fee_units`: bảng đơn giá theo m2, điện, nước, bãi xe (mặc định có sẵn dòng `id = 1`).
- `payments`: sổ cái thanh toán (`bill_id` FK `ON DELETE RESTRICT`, `provider`, `provider_transaction_id`, `amount`, `status`, `paid_at`, `confirmed_by`, `raw_payload`). Có unique index `uq_payments_manual_succeeded` tránh xác nhận thanh toán thủ công trùng.
- `outbox_events`: hàng đợi sự kiện billing chưa gửi (`published_at IS NULL`) cho `notification` poll qua HTTP.
- `billing_requests`: bảng lưu idempotency theo `(request_id, request_type)`.

### `qlnt_notification` ([04-qlnt_notification.sql](database/04-qlnt_notification.sql))
- `notifications`: hộp thư thông báo của từng `resident_id` (`source_event_id` unique khi phát sinh từ outbox để chống trùng).
- `manual_notifications`: lưu lịch sử các thông báo thủ công admin đã gửi (`resident_ids JSONB`).
- `notification_batches`: lưu batch ID user tạm thời theo `admin_username` có `expires_at` (thay cho HTTP session cũ).
- `notification_dead_letters`: lưu các sự kiện outbox từ `billing` bị lỗi quá số lần retry.

## 3. Lưu ý chuyển đổi từ `core` monolith
1. Dữ liệu tiền `bills.amount` đã chuyển từ `Double` sang `NUMERIC(14,2)`.
2. OTP/registration và batch notification không còn phụ thuộc HTTP session / bộ nhớ in-memory của từng pod.
3. Nếu migrate giữ lại dữ liệu từ `bluemoon_db`, chạy SQL khởi tạo schema mới trong [database/](database/README.md) rồi dùng công cụ backfill của `property` và `billing`.
