# Tổng quan hiện trạng

## 1. Trạng thái giữa các nhánh trong `qlnt-platform`

Repository `qlnt-platform` giữ 3 nhánh chính: `dev`, `staging`, `main`.

- **Nhánh `staging` & `main` (đang vận hành monolith)**:
  - Chạy `apps/web` (`qlnt-web:8080`) + `services/core` (Spring Boot 3.4.3 / Java 17, `qlnt-core:9090`) cùng 1 PostgreSQL `bluemoon_db`.
- **Nhánh `dev` (kiến trúc microservice Go hoàn chỉnh)**:
  - Chuyển đổi toàn bộ nghiệp vụ sang **7 Go 1.25 / Gin microservice độc lập hoàn toàn** (mỗi service = 1 Go module + 1 `Dockerfile` + 1 container image riêng) kết hợp với `apps/web`:

```text
Trình duyệt / Client
  └── Ingress
        ├── /        --> web (React 18 / Nginx, port 8080)
        └── /api     --> gateway (Go/Gin, port 9090)
                           ├── /api/auth, /api/user/home, /api/user/change-password, /admin,
                           │   GET /api/admin/users/**              --> identity (8082) [PostgreSQL + Redis]
                           ├── /api/apartments/**, /api/admin/apartment-list/**
                           │                                        --> property (8080) [PostgreSQL]
                           ├── /api/bills/**, /api/admin/bills/**, /api/fee-units/**,
                           │   /api/utility-bills/**, /api/payments/**
                           │                                        --> billing (8081)  [PostgreSQL]
                           ├── /api/notifications/**, /api/admin/send-noti,
                           │   /api/admin/notifications/**, POST /api/admin/users/batch/notify
                           │                                        --> notification (8084) [PostgreSQL]
                           ├── /api/user/apartment-detail, /api/residents/**,
                           │   POST /api/admin/users/** (trừ batch/notify)
                           │                                        --> bff (8085)      [Stateless]
                           └── /api/reports/**, /api/admin/export/bills,
                               /api/export/apartments, /api/export/users
                                                                    --> reporting (8083) [Stateless]
```

## 2. Đặc điểm kỹ thuật của từng thành phần trên `dev`

### Web (`apps/web`)
- React 18, Create React App (`react-scripts` 5), Node.js 26 LTS, React Router 6 và Chakra UI.
- Gọi API qua đường dẫn tương đối `/api/...` (cùng origin ở production/staging nhờ `REACT_APP_API_BASE_URL=''`), dev local proxy sang `http://localhost:9090` (`gateway`).
- Token JWT lưu trong `localStorage`, gửi qua header `Authorization: Bearer <token>`.

### 7 Go Microservices (`services/*`)
- Dùng chung chuẩn Go 1.25 + Gin:
  - Mỗi service độc lập 100%, không dùng module `go-common` hay `replace => ../`.
  - Middleware chuẩn: `RequestID`, `RequestLogger` (`log/slog` JSON), `Recovery`, `CORS` (`APP_CORS_ALLOWED_ORIGINS`), `router.SetTrustedProxies(nil)`, `graceful shutdown` khi nhận `SIGINT`/`SIGTERM`.
  - Mọi service đều expose `GET /healthz` và `GET /readyz`.
  - Giao tiếp service-to-service qua HTTP REST `/internal/v1/**` được bảo vệ bằng header `X-Internal-Token`.
  - **Không tự tạo database hoặc tự chạy SQL migration** lúc khởi động: schema PostgreSQL 17 phải được tạo thủ công trước bằng các file trong [database/](database/README.md).

## 3. Lưu ý về `notification` & `billing` background workers
- `billing`: có worker nội tại quét hóa đơn sắp đến hạn (cấu hình qua `BILLING_REMINDER_ENABLED`, `BILLING_REMINDER_HOUR`) và ghi sự kiện vào bảng `outbox_events`.
- `notification`: có worker polling HTTP (`GET /internal/v1/outbox` và `POST /internal/v1/outbox/:id/ack`) của `billing` theo chu kỳ `OUTBOX_POLL_INTERVAL` để tạo thông báo cho cư dân; các sự kiện lỗi sau khi retry hết sẽ ghi vào `notification_dead_letters`.
- Nhờ thiết kế HTTP outbox polling + Redis trên `identity`, **không cần dựng Kafka/RabbitMQ**.
