# Trạng thái migrate Microservice

## 1. Hoàn thành trên nhánh `dev` (`qlnt-platform`)

Cả **7 microservice Go 1.25 / Gin** đều đã được migrate đầy đủ, tách thành **7 project Go hoàn toàn độc lập** (không còn `go-common`, không dùng `replace => ../`, mỗi service có `Dockerfile`, `.dockerignore`, `.gitignore`, `.golangci.yml` và bộ unit test riêng):

| Service | Cổng | Vai trò | Lưu trữ / Phụ thuộc | Trạng thái |
|---|---:|---|---|---|
| `gateway` | `9090` | Reverse proxy hợp nhất API trước toàn bộ Go service | Không DB | Đã xong |
| `identity` | `8082` | Xác thực JWT, OTP đăng ký/quên mật khẩu, quản lý user/resident | `qlnt_identity` + Redis 7 | Đã xong |
| `property` | `8080` | Quản lý căn hộ, gán cư dân (`apartment_occupancies`) | `qlnt_property` | Đã xong |
| `billing` | `8081` | Hóa đơn, đơn giá, điện/nước, thanh toán, reminder & outbox | `qlnt_billing` | Đã xong |
| `notification` | `8084` | Hộp thư thông báo, batch notify, outbox consumer & dead letters | `qlnt_notification` | Đã xong |
| `bff` | `8085` | Tổng hợp `/api/user/apartment-detail`, `/api/residents/*`, điều phối CRUD admin user | Gọi `identity`, `property`, `billing` | Đã xong |
| `reporting` | `8083` | Báo cáo `/api/reports/*` và xuất Excel (`/api/admin/export/bills`, `/api/export/apartments`, `/api/export/users`) | Gọi `identity`, `property`, `billing` | Đã xong |

## 2. Nguyên tắc kiến trúc đang áp dụng
- Mỗi service sở hữu riêng database/schema (4 service stateful dùng PostgreSQL 17, 3 service còn lại stateless).
- Code ứng dụng **không tự tạo DB hoặc tự chạy migration**: phải chuẩn bị PostgreSQL + chạy SQL trong [database/](database/README.md) và Redis trước khi khởi động pod.
- CI/CD trong `.github/workflows/ci.yml` chỉ thực hiện `gofmt`/`go vet`/`go test -race`/`go build` -> build/push image -> cập nhật tag sang `qlnt-deploy`.

## 3. Các bước tiếp theo để đưa lên `staging` / `main`
1. Dựng PostgreSQL 17 (4 DB) và chạy 100% file SQL trong [database/](database/README.md), dựng Redis 7 cho `identity`.
2. Tạo `ConfigMap` và `Secret` trên Kubernetes theo [configuration-security.md](configuration-security.md).
3. Tạo Helm charts trong `qlnt-deploy/helm-charts/` cho 7 Go microservices + cập nhật Ingress trỏ `/api` tới `gateway:9090`.
4. *(Nếu giữ dữ liệu cũ từ `bluemoon_db`)*: chạy công cụ backfill của `property` và `billing` sau khi tạo schema mới.
5. Merge `dev` -> `staging` để CI build/push cả 7 image lên GHCR và tự động cập nhật `qlnt-deploy`.
