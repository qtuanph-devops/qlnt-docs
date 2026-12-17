# Danh mục API (7 Go Microservices trên nhánh `dev`)

Mọi request từ trình duyệt / `apps/web` đi qua `gateway` (`:9090`). Bảng dưới đây tổng hợp trực tiếp từ `services/gateway/internal/proxy/table.go` và router của từng Go microservice.

> Ngoài các endpoint nghiệp vụ bên dưới, cả 7 service đều có `GET /healthz` và `GET /readyz`.

## 1. Bảng định tuyến của `gateway` (`9090`)

| Rule / Prefix | Downstream | Ghi chú |
|---|---|---|
| `/api/auth/**`, `/api/user/home`, `/api/user/change-password`, `/admin/**`, `GET /api/admin/users`, `GET /api/admin/users/edit/**`, `GET /api/admin/users/resident-info/**` | `identity` (`8082`) | Auth, OTP, hồ sơ user, truy vấn danh sách/chi tiết user |
| `POST /api/admin/users/batch/notify` | `notification` (`8084`) | Rule riêng ưu tiên trước `POST /api/admin/users/**` |
| `POST /api/admin/users/**` | `bff` (`8085`) | Thêm/sửa/kích hoạt/vô hiệu hóa/xóa user & đồng bộ property |
| `/api/apartments/**`, `/api/admin/apartment-list/**` | `property` (`8080`) | Quản lý căn hộ và cư dân trong căn hộ |
| `/api/bills/**`, `/api/admin/bills/**`, `/api/fee-units/**`, `/api/utility-bills/**`, `/api/payments/**` | `billing` (`8081`) | Hóa đơn, đơn giá, hóa đơn điện/nước, thanh toán |
| `/api/admin/send-noti`, `/api/admin/notifications/**`, `/api/notifications/**` | `notification` (`8084`) | Thông báo cư dân và admin |
| `/api/user/apartment-detail`, `/api/residents/**` | `bff` (`8085`) | Aggregate từ `identity`, `property`, `billing` |
| `/api/reports/**`, `/api/admin/export/bills`, `/api/export/apartments`, `/api/export/users` | `reporting` (`8083`) | Báo cáo tổng hợp và xuất Excel `.xlsx` |

## 2. Endpoints công khai theo từng Service

### `identity` (`8082`)
- Auth (`/api/auth`): `POST /login`, `POST /register`, `GET /send-otp`, `POST /verify-otp`, `POST /resend-otp`, `POST /forgot-password`, `POST /reset-password`
- User (`/api/user` & `/admin`): `GET /home`, `GET/POST /change-password`
- Admin user read (`/api/admin/users`): `GET ""`, `GET /edit/:id`, `GET /resident-info/:userId` *(các endpoint mutation `/add`, `/delete/:id`, `/deactivate/:id`, `/edit/:id`, `/activate/:id`, `/batch/delete`, `/batch/activate` vẫn có trên `identity`, nhưng qua `gateway` được điều phối qua `bff` để đồng bộ với `property`)*

### `property` (`8080`)
- `/api/apartments`: `GET /list` (admin), `GET /filter` (admin), `GET /floors`, `POST /batch-update-status` (admin)
- `/api/admin/apartment-list` (`ROLE_ADMIN`): `GET ""`, `POST /add-apartment`, `GET /residents/:apartmentId`, `GET /edit-apartment/:id`, `POST /edit-apartment`, `DELETE /delete/:id`

### `billing` (`8081`)
- `/api/bills` (`ROLE_ADMIN`): `GET /list`, `GET /filter`, `GET /:id`, `POST /:id/mark-paid`, `DELETE /:id`, `POST /batch`, `POST /batch-update-status`
- `/api/fee-units` (`ROLE_ADMIN`): `GET ""`, `PUT ""`
- `/api/utility-bills` (`ROLE_ADMIN`): `GET ""`, `POST /generate`
- `/api/payments`: `POST /process` (cư dân/admin xử lý thanh toán hóa đơn)
- `/api/admin/bills` (`ROLE_ADMIN`): `GET ""`, `POST ""`, `GET /:id`, `PUT /edit/:id`, `DELETE /:id`, `POST /:id/confirm-payment`

### `notification` (`8084`)
- `/api/notifications`: `GET /check`, `POST /mark-as-read`, `PUT /mark-as-read/:id`, `DELETE /delete/:id`
- `/api/admin` (`ROLE_ADMIN`): `POST /send-noti`, `GET /notifications/manual`, `POST /notifications/prepare-batch`, `POST /notifications/batch/send`, `POST /users/batch/notify`

### `bff` (`8085`)
- `/api`: `GET /user/apartment-detail`, `GET /residents/filter` (`ROLE_ADMIN`), `GET /residents/admin/filter` (`ROLE_ADMIN`)
- `/api/admin/users` (`ROLE_ADMIN`): `POST /add`, `POST /edit/:id`, `POST /activate/:id`, `POST /deactivate/:id`, `POST /delete/:id`, `POST /batch/activate`, `POST /batch/delete`

### `reporting` (`8083`)
- `/api` (`ROLE_ADMIN`):
  - `GET /reports/revenue`
  - `GET /reports/apartments`
  - `GET /reports/overview`
  - `GET /admin/export/bills`
  - `GET /export/apartments`
  - `GET /export/users`

## 3. Endpoints nội bộ (`/internal/v1/**`, yêu cầu `X-Internal-Token`)

- **`identity`**: `/internal/v1/users/**` (`GET ""`, `/by-username/:name`, `/:id`, `POST ""`, `PUT /:id`, `DELETE /:id`, `/:id/activate`, `/:id/deactivate`), `/internal/v1/residents/**` (`GET ""`, `/by-user/:userId`, `/:id`, `POST /batch-get`)
- **`property`**: `/internal/v1/apartments/**` (`GET ""`, `/by-floor`, `/by-number/:number`, `/:id`, `/:id/occupants`, `POST /:id/occupants`, `DELETE /:id/occupants/:residentId`), `/internal/v1/residents/**` (`GET/PUT /:id/apartments`, `POST /:id/apartments/:apartmentNumber/billing-complete`, `PUT/DELETE /:id/projection`)
- **`billing`**: `/internal/v1/bills` (`POST /first-occupancy`, `GET /all`, `GET ""`, `GET /by-reference/:code`, `GET /:id`, `POST /:id/payments/manual`), `GET /internal/v1/fee-units`, `GET /internal/v1/outbox`, `POST /internal/v1/outbox/:id/ack`
- **`notification`**: `POST /internal/v1/notifications`
