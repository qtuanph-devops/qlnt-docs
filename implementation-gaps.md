# Khoảng trống và lưu ý vận hành hiện tại

Các endpoint frontend/backend thiếu trước đây (`/api/utility-bills/**`, `/api/fee-units/**`, `/api/bills/batch`, `/api/notifications/**`, `/api/payments/process`, `/api/admin/users/batch/notify`, `/api/reports/**`, `/api/admin/export/bills`, `/api/export/apartments`, `/api/export/users`) **đều đã được implement trên nhánh `dev`** trong 7 Go microservice.

Danh sách dưới đây ghi nhận các việc **thuộc phía hạ tầng, dữ liệu và triển khai** cần hoàn tất trước khi chuyển traffic từ `core` sang bộ microservice mới:

## 1. Hạ tầng và khởi tạo thủ công (chưa có trong `qlnt-deploy`)
- **Database PostgreSQL thủ công**: Code Go không tự tạo DB/bảng; cần tạo 4 DB + 4 role và chạy các file trong [database/](database/README.md).
- **Redis cho `identity`**: cần instance Redis 7 để `identity` chạy (nếu thiếu `REDIS_URL`, service sẽ thoát ngay khi start).
- **Helm charts trong `qlnt-deploy`**: hiện `qlnt-deploy` mới có chart `core` và `web`; cần bổ sung chart cho `gateway`, `bff`, `identity`, `property`, `billing`, `notification`, `reporting` và cập nhật Ingress trỏ `/api` sang `gateway:9090`.

## 2. Dữ liệu và cấu hình runtime
- **Backfill dữ liệu từ `bluemoon_db`**: Nếu giữ lại dữ liệu hiện có trên staging/production, cần chạy job backfill của `property` và `billing` (và migrate user/resident sang `qlnt_identity`) trước khi cắt traffic.
- **Khớp đồng bộ `APP_JWT_SECRET` và `*_INTERNAL_TOKEN`**: Phải cấu hình thống nhất giữa các pod theo [configuration-security.md](configuration-security.md), nếu thiếu `IDENTITY_INTERNAL_TOKEN` / `PROPERTY_INTERNAL_TOKEN` / `BILLING_INTERNAL_TOKEN`, các cuộc gọi nội bộ `/internal/v1/**` sẽ bị từ chối.
- **SMTP trên `identity`**: Cần khai báo `SMTP_HOST` và credentials nếu sử dụng luồng OTP email.

## 3. Frontend (`apps/web`) và kiểm thử tích hợp E2E
- **CI tối giản không dựng DB**: CI trong `.github/workflows/ci.yml` không tạo PostgreSQL/Redis tạm, nên các integration test DB trong Go sẽ tự skip trên CI; cần kiểm thử end-to-end luồng thực tế trên môi trường `staging` sau khi deploy đủ 7 pod + DB + Redis.
- **Web unit tests**: `apps/web/src` hiện chủ yếu mới có test `apiConfig.test.js`; `CI=false` khi `npm run build` vẫn đang cho phép ESLint warning cũ trong code React.
