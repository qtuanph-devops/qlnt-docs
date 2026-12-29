# Database SQL thủ công cho các Go microservices

Các Go microservice trong `qlnt-platform` **không tự tạo database và không tự chạy DDL/auto-migrate** khi khởi động (`gateway`, `bff`, `reporting` không dùng database; chỉ 4 service `identity`, `property`, `billing`, `notification` dùng PostgreSQL 17). Bạn cần tạo sẵn database, role và chạy 100% các file `.sql` trong thư mục này trước khi deploy.

> Service `identity` **không còn tự tạo tài khoản `admin` khi khởi động**. Hãy tạo tài khoản quản trị thủ công qua SQL (hoặc chạy [05-seed-sample-data.sql](05-seed-sample-data.sql) cho môi trường dev/staging và đổi mật khẩu ngay trên production).

## Danh sách file SQL

| Thứ tự | File | Áp dụng vào | Nội dung chính |
|---|---|---|---|
| 0 | [00-init-databases.sql](00-init-databases.sql) | Cluster PostgreSQL (superuser) | Tạo 4 role và 4 database: `qlnt_identity`, `qlnt_property`, `qlnt_billing`, `qlnt_notification` |
| 1 | [01-qlnt_identity.sql](01-qlnt_identity.sql) | `qlnt_identity` | Bảng `residents`, `users`, `resident_apartment_numbers` và toàn bộ index |
| 2 | [02-qlnt_property.sql](02-qlnt_property.sql) | `qlnt_property` | Bảng `apartments`, `resident_projection`, `apartment_occupancies` (gồm `billing_status`) và index |
| 3 | [03-qlnt_billing.sql](03-qlnt_billing.sql) | `qlnt_billing` | Bảng `bills` (gồm `reminder_sent_on`), `apartment_fee_units` + dòng đơn giá mặc định `id = 1`, `payments` (`ON DELETE RESTRICT`), `outbox_events`, `billing_requests` |
| 4 | [04-qlnt_notification.sql](04-qlnt_notification.sql) | `qlnt_notification` | Bảng `notifications`, `manual_notifications`, `notification_batches`, `notification_dead_letters` và index |
| 5 | [05-seed-sample-data.sql](05-seed-sample-data.sql) | Cả 4 database *(tùy chọn)* | Seed dữ liệu mẫu đồng bộ: 50 căn hộ (`A0001`..`A0050`), 3 cư dân/user (`User@123456`), hóa đơn/payment mẫu và thông báo mẫu |

## Các bước chạy thủ công bằng `psql`

1. Mở [00-init-databases.sql](00-init-databases.sql) và thay các mật khẩu placeholder `CHANGE_ME_*_PASSWORD`.
2. Tạo 4 role và 4 database bằng tài khoản superuser (`postgres`):

```bash
PGHOST=<pg-host>
PGPORT=5432

psql -h "$PGHOST" -p "$PGPORT" -U postgres -v ON_ERROR_STOP=1 -f 00-init-databases.sql
```

3. Chạy schema vào từng database bằng đúng role owner vừa tạo (để toàn bộ bảng nằm trong `public` thuộc quyền sở hữu của service đó):

```bash
psql -h "$PGHOST" -p "$PGPORT" -U qlnt_identity     -d qlnt_identity     -v ON_ERROR_STOP=1 -f 01-qlnt_identity.sql
psql -h "$PGHOST" -p "$PGPORT" -U qlnt_property     -d qlnt_property     -v ON_ERROR_STOP=1 -f 02-qlnt_property.sql
psql -h "$PGHOST" -p "$PGPORT" -U qlnt_billing      -d qlnt_billing      -v ON_ERROR_STOP=1 -f 03-qlnt_billing.sql
psql -h "$PGHOST" -p "$PGPORT" -U qlnt_notification -d qlnt_notification -v ON_ERROR_STOP=1 -f 04-qlnt_notification.sql
```

4. *(Tùy chọn cho staging/demo)* Chạy dữ liệu mẫu đồng bộ cho cả 4 database:

```bash
psql -h "$PGHOST" -p "$PGPORT" -U postgres -v ON_ERROR_STOP=1 -f 05-seed-sample-data.sql
```

*(Nếu dùng DBeaver/pgAdmin, mở [05-seed-sample-data.sql](05-seed-sample-data.sql) và chạy từng phần theo chú thích database tương ứng.)*

## Chuyển dữ liệu từ `core` monolith (nếu giữ lại dữ liệu cũ)

Nếu hệ thống đang có dữ liệu trong database cũ `bluemoon_db` của Spring Boot `core`, các service `property` và `billing` trong `qlnt-platform` có sẵn công cụ backfill/reconcile (`services/property/cmd/backfill`, `services/billing/cmd/backfill`). Chạy schema mới ở trên trước rồi mới chạy backfill.
