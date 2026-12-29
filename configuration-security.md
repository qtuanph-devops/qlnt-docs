# Cấu hình, Hạ tầng & Bảo mật (Kubernetes ConfigMap / Secret)

> Tài liệu này đối chiếu trực tiếp từ `internal/config/config.go`, `cmd/api/main.go` và `internal/platform/logger.go` của cả 7 Go microservice trên nhánh `dev` của `qlnt-platform`.

## 1. Hạ tầng bạn cần chuẩn bị sẵn

Code Go **không tự tạo database, không tự tạo bảng và không tự khởi tạo Redis**. Hạ tầng bên ngoài / trong cluster cần chuẩn bị trước gồm:

| Thành phần | Bắt buộc? | Service sử dụng | Ghi chú triển khai |
|---|---|---|---|
| **PostgreSQL 17** | **Bắt buộc** | `identity`, `property`, `billing`, `notification` | Cần 4 database & 4 role riêng (`qlnt_identity`, `qlnt_property`, `qlnt_billing`, `qlnt_notification`). Chạy thủ công 100% file `.sql` trong [database/](database/README.md). `gateway`, `bff`, `reporting` không dùng DB. |
| **Redis 7** | **Bắt buộc** (`identity`), **Fail-open** (6 service còn lại) | **Cả 7 Go services** | `identity` dùng lưu phiên đăng ký/OTP/rate-limit + cache. 6 service còn lại (`gateway`, `property`, `billing`, `notification`, `bff`, `reporting`) kết nối fail-open qua `REDIS_URL` để rate-limit, distributed lock và cache đọc theo epoch O(1). |
| **SMTP Server** | Tùy chọn (khi dùng OTP email) | Chỉ `identity` | Gửi OTP đăng ký và quên mật khẩu (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD`, `SMTP_FROM`). Nếu chưa cấu hình `SMTP_HOST`, service vẫn chạy nhưng API gửi OTP sẽ báo lỗi. |
| **Message Broker (Kafka / RabbitMQ)** | **Không cần** | — | `notification` chủ động poll HTTP internal outbox của `billing` (`/internal/v1/outbox/events`) mỗi `OUTBOX_POLL_INTERVAL` (mặc định `2s`). |
| **Kubernetes Ingress** | **Bắt buộc** | `web` (`8080`) và `gateway` (`9090`) | Chỉ expose `web` (path `/`) và `gateway` (path `/api`, `/admin`) ra ngoài qua Ingress. 6 service còn lại (`identity`, `property`, `billing`, `notification`, `bff`, `reporting`) chỉ expose nội bộ `ClusterIP`. |

## 2. Quy tắc đồng bộ Secret dùng chung

Trước khi tạo `Secret` trong Kubernetes namespace, tạo sẵn các giá trị ngẫu nhiên và dùng **chung** như sau:

1. **`APP_JWT_SECRET`**: giống hệt nhau trên cả **6 service xử lý JWT** (`identity`, `property`, `billing`, `notification`, `bff`, `reporting`). Phải là chuỗi **standard base64** giải mã ra tối thiểu **32 bytes** (44+ ký tự base64), ví dụ:
   ```bash
   openssl rand -base64 48
   ```
2. **Internal Service Tokens** (`X-Internal-Token` cho giao tiếp `/internal/v1/**` nội bộ cluster):
   - `IDENTITY_INTERNAL_TOKEN`: đặt giống nhau ở `identity`, `bff`, `notification`, `reporting`.
   - `PROPERTY_INTERNAL_TOKEN`: đặt giống nhau ở `property`, `bff`, `billing`, `notification`, `reporting`.
   - `BILLING_INTERNAL_TOKEN`: đặt giống nhau ở `billing`, `bff`, `notification`, `reporting`.
   - `NOTIFICATION_INTERNAL_TOKEN`: đặt trên `notification` (bảo vệ `/internal/v1/**` của notification).
   > **Cảnh báo:** Nếu không đặt `*_INTERNAL_TOKEN` trên service sở hữu (`identity`, `property`, `billing`, `notification`), mọi request vào `/internal/v1/**` của service đó sẽ bị từ chối (`401`/`403`).

## 3. Bảng biến môi trường chi tiết theo từng Service (ConfigMap vs Secret)

### 3.1. `gateway` (Port `9090` — Stateless)

> Lưu ý: `gateway` dùng hậu tố **`_URL`** (`IDENTITY_URL`, `PROPERTY_URL`, ...), khác với các service khác dùng `_BASE_URL`.

| Biến | Bắt buộc | Mặc định | Phân loại K8s | Giá trị mẫu / Ghi chú |
|---|---:|---|---|---|
| `PORT` | Không | `9090` | ConfigMap | Cổng HTTP container. |
| `IDENTITY_URL` | **Có** | — | ConfigMap | `http://identity:8082` (http/https, không query/fragment). |
| `PROPERTY_URL` | **Có** | — | ConfigMap | `http://property:8080` |
| `BILLING_URL` | **Có** | — | ConfigMap | `http://billing:8081` |
| `NOTIFICATION_URL` | **Có** | — | ConfigMap | `http://notification:8084` |
| `BFF_URL` | **Có** | — | ConfigMap | `http://bff:8085` |
| `REPORTING_URL` | **Có** | — | ConfigMap | `http://reporting:8083` |
| `GATEWAY_TIMEOUT` | Không | `30s` | ConfigMap | Go duration dương (`15s`, `30s`, `1m`). |
| `APP_CORS_ALLOWED_ORIGINS` | Không | `http://localhost:3000` | ConfigMap | Danh sách origin phân cách dấu phẩy, ví dụ `https://qlnt.example.com`. |
| `GIN_MODE` | Không | `release` (code tự đặt) | ConfigMap | Đặt `release` trên staging/production. |
| `LOG_LEVEL` | Không | `info` | ConfigMap | `debug`, `info`, `warn`, `error`. |

### 3.2. `bff` (Port `8085` — Stateless)

| Biến | Bắt buộc | Mặc định | Phân loại K8s | Giá trị mẫu / Ghi chú |
|---|---:|---|---|---|
| `PORT` | Không | `8085` | ConfigMap | Cổng HTTP container. |
| `IDENTITY_BASE_URL` | **Có** | — | ConfigMap | `http://identity:8082` |
| `PROPERTY_BASE_URL` | **Có** | — | ConfigMap | `http://property:8080` |
| `BILLING_BASE_URL` | **Có** | — | ConfigMap | `http://billing:8081` |
| `BFF_REQUEST_TIMEOUT_SECONDS` | Không | `10` | ConfigMap | Số nguyên `1..120`. |
| `APP_CORS_ALLOWED_ORIGINS` | Không | `http://localhost:3000` | ConfigMap | Origin frontend. |
| `GIN_MODE` | Không | `release` | ConfigMap | `release` |
| `LOG_LEVEL` | Không | `info` | ConfigMap | `debug`, `info`, `warn`, `error`. |
| `APP_JWT_SECRET` | **Có** | — | **Secret** | Base64 key >= 32 bytes (dùng chung). |
| `IDENTITY_INTERNAL_TOKEN` | **Có** | — | **Secret** | Khớp token trên `identity`. |
| `PROPERTY_INTERNAL_TOKEN` | **Có** | — | **Secret** | Khớp token trên `property`. |
| `BILLING_INTERNAL_TOKEN` | **Có** | — | **Secret** | Khớp token trên `billing`. |

### 3.3. `identity` (Port `8082` — PostgreSQL + Redis)

| Biến | Bắt buộc | Mặc định | Phân loại K8s | Giá trị mẫu / Ghi chú |
|---|---:|---|---|---|
| `PORT` | Không | `8082` | ConfigMap | Cổng HTTP container. |
| `APP_CORS_ALLOWED_ORIGINS` | Không | `http://localhost:3000` | ConfigMap | Origin frontend. |
| `SMTP_HOST` | Không | rỗng | ConfigMap | Ví dụ `smtp.gmail.com`. |
| `SMTP_PORT` | Không | `587` | ConfigMap | `1..65535`. |
| `SMTP_FROM` | Không | rỗng | ConfigMap | Địa chỉ gửi email. |
| `SMTP_STARTTLS` | Không | `true` | ConfigMap | `true` / `false`. |
| `REGISTRATION_COOKIE_SECURE` | Không | `false` | ConfigMap | Đặt `true` khi chạy HTTPS qua Ingress. |
| `GIN_MODE` | Không | `release` | ConfigMap | `release` |
| `LOG_LEVEL` | Không | `info` | ConfigMap | `debug`, `info`, `warn`, `error`. |
| `DATABASE_URL` | **Có** | — | **Secret** | `postgres://qlnt_identity:<PASS>@<PG_HOST>:5432/qlnt_identity?sslmode=require` |
| `REDIS_URL` | **Có** | — | **Secret** | `redis://:<PASS>@<REDIS_HOST>:6379/0` (hoặc `redis://<REDIS_HOST>:6379/0`). |
| `APP_JWT_SECRET` | **Có** | — | **Secret** | Base64 key >= 32 bytes (dùng chung). |
| `APP_ADMIN_PASSWORD` | Không | — | *(đã bỏ bắt buộc)* | Service `identity` không còn tự seed user `admin` lúc khởi động; tài khoản quản trị được tạo thủ công qua SQL. |
| `IDENTITY_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Token bảo vệ `/internal/v1/**`. |
| `SMTP_USERNAME` | Không | rỗng | **Secret** | Tài khoản SMTP (nếu bật auth). |
| `SMTP_PASSWORD` | Không | rỗng | **Secret** | Mật khẩu/App password SMTP. |

### 3.4. `property` (Port `8080` — PostgreSQL)

| Biến | Bắt buộc | Mặc định | Phân loại K8s | Giá trị mẫu / Ghi chú |
|---|---:|---|---|---|
| `PORT` | Không | `8080` | ConfigMap | Cổng HTTP container. |
| `IDENTITY_BASE_URL` | Khuyến nghị **Có** | rỗng | ConfigMap | `http://identity:8082` |
| `APP_CORS_ALLOWED_ORIGINS` | Không | `http://localhost:3000` | ConfigMap | Origin frontend. |
| `GIN_MODE` | Không | `release` | ConfigMap | `release` |
| `DATABASE_URL` | **Có** | — | **Secret** | `postgres://qlnt_property:<PASS>@<PG_HOST>:5432/qlnt_property?sslmode=require` |
| `APP_JWT_SECRET` | **Có** | — | **Secret** | Base64 key >= 32 bytes (dùng chung). |
| `PROPERTY_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Token bảo vệ `/internal/v1/**`. |

### 3.5. `billing` (Port `8081` — PostgreSQL)

| Biến | Bắt buộc | Mặc định | Phân loại K8s | Giá trị mẫu / Ghi chú |
|---|---:|---|---|---|
| `PORT` | Không | `8081` | ConfigMap | Cổng HTTP container. |
| `PROPERTY_BASE_URL` | **Có** | — | ConfigMap | `http://property:8080` |
| `BILLING_QR_BASE_URL` | Không | `https://qr.randompay.vn/` | ConfigMap | Base URL tạo link QR thanh toán. |
| `BILLING_REMINDER_ENABLED` | Không | `true` | ConfigMap | Bật/tắt job nhắc hạn hóa đơn (`true`/`false`). |
| `BILLING_REMINDER_HOUR` | Không | `8` | ConfigMap | Giờ chạy job nhắc hạn trong ngày (`0..23`). |
| `APP_CORS_ALLOWED_ORIGINS` | Không | `http://localhost:3000` | ConfigMap | Origin frontend. |
| `GIN_MODE` | Không | `release` | ConfigMap | `release` |
| `DATABASE_URL` | **Có** | — | **Secret** | `postgres://qlnt_billing:<PASS>@<PG_HOST>:5432/qlnt_billing?sslmode=require` |
| `APP_JWT_SECRET` | **Có** | — | **Secret** | Base64 key >= 32 bytes (dùng chung). |
| `BILLING_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Token bảo vệ `/internal/v1/**` của `billing`. |
| `PROPERTY_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Token để `billing` gọi `/internal/v1/**` của `property`. |

### 3.6. `notification` (Port `8084` — PostgreSQL)

| Biến | Bắt buộc | Mặc định | Phân loại K8s | Giá trị mẫu / Ghi chú |
|---|---:|---|---|---|
| `PORT` | Không | `8084` | ConfigMap | Cổng HTTP container. |
| `IDENTITY_BASE_URL` | **Có** | — | ConfigMap | `http://identity:8082` |
| `PROPERTY_BASE_URL` | **Có** | — | ConfigMap | `http://property:8080` |
| `BILLING_BASE_URL` | **Có** | — | ConfigMap | `http://billing:8081` |
| `OUTBOX_POLL_INTERVAL` | Không | `2s` | ConfigMap | Chu kỳ poll outbox `billing` (Go duration dương). |
| `APP_CORS_ALLOWED_ORIGINS` | Không | `http://localhost:3000` | ConfigMap | Origin frontend. |
| `GIN_MODE` | Không | `release` | ConfigMap | `release` |
| `LOG_LEVEL` | Không | `info` | ConfigMap | `debug`, `info`, `warn`, `error`. |
| `DATABASE_URL` | **Có** | — | **Secret** | `postgres://qlnt_notification:<PASS>@<PG_HOST>:5432/qlnt_notification?sslmode=require` |
| `APP_JWT_SECRET` | **Có** | — | **Secret** | Base64 key >= 32 bytes (dùng chung). |
| `NOTIFICATION_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Token bảo vệ `/internal/v1/**` của `notification`. |
| `IDENTITY_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Khớp token trên `identity`. |
| `PROPERTY_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Khớp token trên `property`. |
| `BILLING_INTERNAL_TOKEN` | Khuyến nghị **Có** | rỗng | **Secret** | Khớp token trên `billing`. |

### 3.7. `reporting` (Port `8083` — Stateless)

| Biến | Bắt buộc | Mặc định | Phân loại K8s | Giá trị mẫu / Ghi chú |
|---|---:|---|---|---|
| `PORT` | Không | `8083` | ConfigMap | Cổng HTTP container. |
| `IDENTITY_BASE_URL` | **Có** | — | ConfigMap | `http://identity:8082` |
| `PROPERTY_BASE_URL` | **Có** | — | ConfigMap | `http://property:8080` |
| `BILLING_BASE_URL` | **Có** | — | ConfigMap | `http://billing:8081` |
| `REPORTING_REQUEST_TIMEOUT_SECONDS` | Không | `15` | ConfigMap | Số nguyên `1..120`. |
| `APP_CORS_ALLOWED_ORIGINS` | Không | `http://localhost:3000` | ConfigMap | Origin frontend. |
| `GIN_MODE` | Không | `release` | ConfigMap | `release` |
| `LOG_LEVEL` | Không | `info` | ConfigMap | `debug`, `info`, `warn`, `error`. |
| `APP_JWT_SECRET` | **Có** | — | **Secret** | Base64 key >= 32 bytes (dùng chung). |
| `IDENTITY_INTERNAL_TOKEN` | **Có** | — | **Secret** | Khớp token trên `identity`. |
| `PROPERTY_INTERNAL_TOKEN` | **Có** | — | **Secret** | Khớp token trên `property`. |
| `BILLING_INTERNAL_TOKEN` | **Có** | — | **Secret** | Khớp token trên `billing`. |

### 3.8. `web` (Port `8080` — Nginx tĩnh)

- `REACT_APP_API_BASE_URL`: biến build-time (mặc định rỗng `''` để gọi `/api` cùng origin qua Ingress tới `gateway`). Không cần biến runtime Secret/ConfigMap đặc biệt ngoài port Nginx `8080`.

## 4. Mẫu Kubernetes ConfigMap & Secret dùng chung

Bạn có thể tạo 1 `ConfigMap` dùng chung cho URL nội bộ + CORS và 1 `Secret` dùng chung cho JWT/internal tokens (cộng thêm `DATABASE_URL` riêng từng service) như mẫu placeholder sau:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: qlnt-shared-config
  namespace: qlnt-stage
data:
  GIN_MODE: "release"
  LOG_LEVEL: "info"
  APP_CORS_ALLOWED_ORIGINS: "https://qlnt-staging.example.com"
  # Dùng cho gateway (*_URL)
  IDENTITY_URL: "http://identity:8082"
  PROPERTY_URL: "http://property:8080"
  BILLING_URL: "http://billing:8081"
  NOTIFICATION_URL: "http://notification:8084"
  BFF_URL: "http://bff:8085"
  REPORTING_URL: "http://reporting:8083"
  GATEWAY_TIMEOUT: "30s"
  # Dùng cho bff, property, billing, notification, reporting (*_BASE_URL)
  IDENTITY_BASE_URL: "http://identity:8082"
  PROPERTY_BASE_URL: "http://property:8080"
  BILLING_BASE_URL: "http://billing:8081"
  # Tuy chon theo service
  REGISTRATION_COOKIE_SECURE: "true"
  SMTP_HOST: "smtp.gmail.com"
  SMTP_PORT: "587"
  SMTP_STARTTLS: "true"
  SMTP_FROM: "no-reply@example.com"
  BILLING_QR_BASE_URL: "https://qr.randompay.vn/"
  BILLING_REMINDER_ENABLED: "true"
  BILLING_REMINDER_HOUR: "8"
  OUTBOX_POLL_INTERVAL: "2s"
  BFF_REQUEST_TIMEOUT_SECONDS: "10"
  REPORTING_REQUEST_TIMEOUT_SECONDS: "15"
```

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: qlnt-shared-secrets
  namespace: qlnt-stage
type: Opaque
stringData:
  APP_JWT_SECRET: "REPLACE_WITH_OPENSSL_RAND_BASE64_48"
  APP_ADMIN_PASSWORD: "REPLACE_WITH_STRONG_ADMIN_PASSWORD"
  IDENTITY_INTERNAL_TOKEN: "REPLACE_WITH_RANDOM_TOKEN_IDENTITY"
  PROPERTY_INTERNAL_TOKEN: "REPLACE_WITH_RANDOM_TOKEN_PROPERTY"
  BILLING_INTERNAL_TOKEN: "REPLACE_WITH_RANDOM_TOKEN_BILLING"
  NOTIFICATION_INTERNAL_TOKEN: "REPLACE_WITH_RANDOM_TOKEN_NOTIFICATION"
  REDIS_URL: "redis://:REPLACE_WITH_REDIS_PASSWORD@redis:6379/0"
  SMTP_USERNAME: "REPLACE_WITH_SMTP_USER"
  SMTP_PASSWORD: "REPLACE_WITH_SMTP_PASS"
```

Và tạo 4 Secret chứa `DATABASE_URL` riêng (tránh service này đọc nhầm DB của service khác):

- `qlnt-identity-db-secret`: `DATABASE_URL=postgres://qlnt_identity:<PASS>@<PG_HOST>:5432/qlnt_identity?sslmode=require`
- `qlnt-property-db-secret`: `DATABASE_URL=postgres://qlnt_property:<PASS>@<PG_HOST>:5432/qlnt_property?sslmode=require`
- `qlnt-billing-db-secret`: `DATABASE_URL=postgres://qlnt_billing:<PASS>@<PG_HOST>:5432/qlnt_billing?sslmode=require`
- `qlnt-notification-db-secret`: `DATABASE_URL=postgres://qlnt_notification:<PASS>@<PG_HOST>:5432/qlnt_notification?sslmode=require`

## 5. Kiến trúc Redis, TTL & Bảo vệ bộ nhớ (7/7 Go Services)

Toàn bộ 7 Go microservice dùng **chung 1 instance Redis** nhưng tách biệt theo **prefix riêng**, áp dụng **fail-open** (timeout `400ms`, nếu Redis lỗi sẽ log cảnh báo và tự fallback sang PostgreSQL/HTTP downstream, tuyệt đối không trả lỗi `500` hay làm crash pod) và **giới hạn payload tối đa `256 KB`/entry** để tránh phình RAM.

### Cơ chế đồng bộ với Database (tránh cache cũ & xóa là mất ngay)
- **O(1) Epoch Versioning (`*:ver`)**: Mỗi service sở hữu dữ liệu tăng counter (`INCR identity:ver`, `INCR property:ver`, `INCR billing:ver`, `INCR bff:ver`) ngay sau khi ghi/sửa/xóa thành công. Các service tổng hợp (`bff`, `reporting`, `notification`) đọc epoch bằng **1 lệnh `MGET`** và gắn thẳng vào cache key — dữ liệu đổi ở bất kỳ đâu thì cache liên quan tự vô hiệu hóa tức thì mà **không dùng `KEYS *`/`SCAN`**.
- **Xóa tường minh (`DEL`)**: Khi xóa bản ghi (`DeleteOwnedUser`, `apartment.Delete`, `bill.Delete`, `notification.Delete`, `MarkRead`, `MarkAllRead`, gửi thông báo), service chủ động `DEL` ngay key chi tiết **kết hợp** tăng epoch.
- **TTL ngắn vừa phải (30s–120s)**: Kể cả khi sửa/xóa trực tiếp trong PostgreSQL qua pgAdmin (bỏ qua API), dữ liệu vẫn tự làm mới trong vòng tối đa `30s–120s`.
- **Không bao giờ cache dữ liệu mật**: `Login` và `ChangePassword` luôn đọc thẳng PostgreSQL; `PasswordHash` có `json:"-"` nên không bao giờ nằm trong Redis.

| Service | Prefix / Keyspace | Mục đích | TTL | Cơ chế invalidate |
|---|---|---|---|---|
| `gateway` | `gateway:rl:{api\|auth}:<clientIP>` | Rate limit phân tán theo IP thật từ ALB (`X-Forwarded-For`), mặc định `300/60s` (API) và `60/60s` (Auth) | `60s` (sliding window Lua) | Hết hạn tự động |
| `identity` | `identity:registration:*`, `identity:otp*`, `identity:forgot-password-attempts:*`, `identity:v<ver>:*` | Phiên đăng ký, OTP hash, rate-limit OTP/forgot-password, cache account/resident | Auth: `5m–15m`; Cache: `60s` | `DEL` khi xóa + `INCR identity:ver` sau mọi ghi |
| `property` | `property:v<ver>:*` | Cache danh sách/chi tiết căn hộ, tầng, occupants | `90s` | `DEL` khi xóa + `INCR property:ver` sau mọi ghi |
| `billing` | `billing:v<ver>:*`, `billing:lock:due-soon-reminder:<YYYY-MM-DD>` | Cache hóa đơn, lọc hóa đơn, đơn giá phí, distributed lock nhắc hạn ngày | `bills`: `45s`, `filter`: `30s`, `fee-unit`: `120s`, `lock`: `12h` | `DEL` khi xóa + `INCR billing:ver` sau mọi ghi |
| `notification` | `notification:inbox:<residentID>`, `notification:manual-list`, `notification:user-res:v<idVer>:<user>`, `notification:lock:outbox-poll` | Cache inbox, broadcast, mapping user->resident, lock chống poll outbox trùng replica | `inbox`/`manual`: `30s`, `user-res`: `60s`, `lock`: `~1.5s` | `DEL` ngay sau đọc/xóa/gửi + gắn `identity:ver` |
| `bff` | `bff:v<id>-<prop>-<bill>-<bff>:*` | Cache `ApartmentDetail` và lọc cư dân/admin | `apt-detail`: `45s`, `filter`: `30s` | `MGET` 4 epoch + `INCR bff:ver` sau mọi ghi |
| `reporting` | `reporting:v<epochs>:*` | Cache `OverviewReport`, `RevenueReport`, `ApartmentReport` | `45s` | `MGET` epoch (`identity`/`property`/`billing`) |

> **Lưu ý Kubernetes:** Chỉ cần gắn secret `qlnt-shared-secrets` (chứa `REDIS_URL`) cho cả **7 Helm chart** (trong đó đã bổ sung cho `gateway` ở `qlnt-deploy/helm-charts/gateway/values.yaml`).

## 6. Checklist bảo mật repository

- Không commit `.env`, private key, mật khẩu thật, hoặc dump database người dùng lên Git.
- Chỉ đưa biến non-secret vào `ConfigMap` / `values.yaml`; toàn bộ password, DSN (`DATABASE_URL`, `REDIS_URL`), JWT secret và internal token phải đặt trong `Secret` hoặc External Secrets Manager.
