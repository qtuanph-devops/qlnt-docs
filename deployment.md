# Build, CI và Deploy

## 1. Hạ tầng bên ngoài cần chuẩn bị trước

Các container ứng dụng **không tự tạo hạ tầng**. Trước khi deploy các microservice lên Kubernetes, bạn cần dựng sẵn bên ngoài (hoặc trong namespace hạ tầng riêng):

1. **PostgreSQL 17**: tạo 4 database + 4 role riêng (`qlnt_identity`, `qlnt_property`, `qlnt_billing`, `qlnt_notification`) và chạy thủ công 100% file `.sql` trong [database/](database/README.md).
2. **Redis 7**: chỉ phục vụ `identity` (OTP và registration session).
3. **SMTP Server** *(tùy chọn)*: phục vụ `identity` gửi email OTP.
4. **Kubernetes Ingress Controller**: định tuyến:
   - `/api` và `/admin` -> Service `gateway` (`9090`)
   - `/` -> Service `web` (`8080`)
   - 6 service còn lại (`identity`, `property`, `billing`, `notification`, `bff`, `reporting`) chỉ mở `ClusterIP` nội bộ.

> Không cần Kafka/RabbitMQ hay CronJob ngoài cho `notification` và `billing` vì mỗi service đã có worker goroutine nội tại.

## 2. Danh sách Image và Port (7 Go microservices + Web)

Mỗi Go service là một project Go 1.25 / Gin **độc lập hoàn toàn** (không chia sẻ code local, mỗi service có `go.mod`, `Dockerfile` multi-stage `golang:1.25-alpine` -> `alpine:3.21` chạy non-root user `app`):

| Service | Thư mục (`qlnt-platform`) | Image GHCR | Port | DB / Cache | Health probes |
|---|---|---|---|---|---|
| `gateway` | `services/gateway` | `ghcr.io/qtuanph-devops/qlnt-gateway` | `9090` | Không | `/healthz`, `/readyz` |
| `bff` | `services/bff` | `ghcr.io/qtuanph-devops/qlnt-bff` | `8085` | Không | `/healthz`, `/readyz` |
| `identity` | `services/identity` | `ghcr.io/qtuanph-devops/qlnt-identity` | `8082` | `qlnt_identity` + Redis | `/healthz`, `/readyz` |
| `property` | `services/property` | `ghcr.io/qtuanph-devops/qlnt-property` | `8080` | `qlnt_property` | `/healthz`, `/readyz` |
| `billing` | `services/billing` | `ghcr.io/qtuanph-devops/qlnt-billing` | `8081` | `qlnt_billing` | `/healthz`, `/readyz` |
| `notification` | `services/notification` | `ghcr.io/qtuanph-devops/qlnt-notification` | `8084` | `qlnt_notification` | `/healthz`, `/readyz` |
| `reporting` | `services/reporting` | `ghcr.io/qtuanph-devops/qlnt-reporting` | `8083` | Không | `/healthz`, `/readyz` |
| `web` | `apps/web` | `ghcr.io/qtuanph-devops/qlnt-web` | `8080` | Không | `/` |

*(Trên nhánh `staging`/`main` hiện vẫn đang chạy monolith cũ `qlnt-core:9090` + `qlnt-web:8080` cho tới khi bạn merge `dev` sang `staging`/`main` và bổ sung Helm chart vào `qlnt-deploy`.)*

## 3. Quy trình CI (`.github/workflows/ci.yml` trên nhánh `dev`)

Workflow `platform-ci` được thiết kế gọn nhẹ giống `staging`, **chỉ kiểm tra code, build/push Docker image và cập nhật tag sang `qlnt-deploy`**, không dựng database/Redis trong CI:

1. **`changes`**: phát hiện thay đổi ở `apps/web/**`, `.github/workflows/ci.yml` và từng `services/<name>/**` (`gateway`, `bff`, `identity`, `property`, `billing`, `notification`, `reporting`).
2. **`services` (`matrix.service`)**: với từng service có thay đổi (hoặc cả 7 service khi sửa `ci.yml` / chạy thủ công):
   - `test -z "$(gofmt -l .)"`
   - `go vet ./...`
   - `go test -race -count=1 ./...`
   - `go build ./...`
3. **`web`**: `npm ci --legacy-peer-deps` -> `npm test -- --watchAll=false` -> `npm run build` -> upload artifact `web-build`.
4. **`docker-services` & `docker-web`**:
   - Trên `dev` / PR: build Docker image cục bộ CI (`load: true`), tag `sha-<12-ky-tu>`.
   - Trên `staging`: push lên GHCR với tag `staging-<12-ky-tu>`.
   - Trên `main`: push lên GHCR với tag `production-<12-ky-tu>`.
5. **`update-deployment`**: khi push thành công lên `staging` hoặc `main`, tự động cập nhật `helm-charts/<service>/values.yaml` trong repo `qlnt-deploy` (`deploy/development` hoặc `deploy/production`) và tạo/merge PR tự động (bỏ qua nếu chart `<service>` chưa tạo trong `qlnt-deploy`).

## 4. Triển khai trên Kubernetes / Helm (`qlnt-deploy`)

Trình tự triển khai khi chuyển sang bộ 7 microservice:

1. Tạo PostgreSQL databases & chạy toàn bộ SQL trong [database/](database/README.md).
2. Chuẩn bị Redis 7 cho `identity`.
3. Tạo `ConfigMap` (`qlnt-shared-config`) và `Secret` (`qlnt-shared-secrets` + 4 DB secret riêng) theo [configuration-security.md](configuration-security.md).
4. Tạo Helm chart tương ứng trong `qlnt-deploy/helm-charts/{gateway,bff,identity,property,billing,notification,reporting}` với container port, livenessProbe `/healthz`, readinessProbe `/readyz`, `envFrom` trỏ ConfigMap/Secret.
5. Kiểm tra chart và cài đặt (Argo CD / Helm CLI):
   ```bash
   helm lint ./helm-charts/gateway
   helm upgrade --install gateway ./helm-charts/gateway -n qlnt-stage
   ```
