# Build, CI và Deploy

## 1. Hạ tầng bên ngoài cần chuẩn bị trước

Các container ứng dụng **không tự tạo hạ tầng**. Trước khi deploy các microservice lên Kubernetes, bạn cần dựng sẵn bên ngoài (hoặc trong namespace hạ tầng riêng):

1. **PostgreSQL 17**: tạo 4 database + 4 role riêng (`qlnt_identity`, `qlnt_property`, `qlnt_billing`, `qlnt_notification`) và chạy thủ công 100% file `.sql` trong [database/](database/README.md) (có sẵn [05-seed-sample-data.sql](database/05-seed-sample-data.sql) nếu muốn seed 50 căn hộ + dữ liệu demo).
2. **Redis 7**: chỉ phục vụ `identity` (OTP và registration session).
3. **SMTP Server** *(tùy chọn)*: phục vụ `identity` gửi email OTP.
4. **Kubernetes Ingress Controller**: chỉ expose `web` (`80 -> 8080`, path `/`) và `gateway` (`9090`, path `/api`, `/admin`); 6 service còn lại chạy `ClusterIP` nội bộ.

> Không cần Kafka/RabbitMQ hay CronJob ngoài cho `notification` và `billing` vì mỗi service đã có worker goroutine nội tại.

## 2. Bảng tổng hợp Service, Port, Image & Triển khai K8s

| Service / Chart | Image GHCR | Container / Service Port | K8s Service DNS nội bộ | Ingress ngoài? | DB / Cache | Secrets cần mount (`envFromSecrets`) | Probes |
|---|---|---|---|---|---|---|---|
| `gateway` | `ghcr.io/qtuanph-devops/qlnt-gateway` | `9090` | `http://gateway:9090` | **Có** (`/api`, `/admin`) | Không | Không | `/healthz`, `/readyz` |
| `bff` | `ghcr.io/qtuanph-devops/qlnt-bff` | `8085` | `http://bff:8085` | Không (`ClusterIP`) | Không | `qlnt-shared-secrets` | `/healthz`, `/readyz` |
| `identity` | `ghcr.io/qtuanph-devops/qlnt-identity` | `8082` | `http://identity:8082` | Không (`ClusterIP`) | `qlnt_identity` + Redis 7 | `qlnt-shared-secrets`, `qlnt-identity-db-secret` | `/healthz`, `/readyz` |
| `property` | `ghcr.io/qtuanph-devops/qlnt-property` | `8080` | `http://property:8080` | Không (`ClusterIP`) | `qlnt_property` | `qlnt-shared-secrets`, `qlnt-property-db-secret` | `/healthz`, `/readyz` |
| `billing` | `ghcr.io/qtuanph-devops/qlnt-billing` | `8081` | `http://billing:8081` | Không (`ClusterIP`) | `qlnt_billing` | `qlnt-shared-secrets`, `qlnt-billing-db-secret` | `/healthz`, `/readyz` |
| `notification` | `ghcr.io/qtuanph-devops/qlnt-notification` | `8084` | `http://notification:8084` | Không (`ClusterIP`) | `qlnt_notification` | `qlnt-shared-secrets`, `qlnt-notification-db-secret` | `/healthz`, `/readyz` |
| `reporting` | `ghcr.io/qtuanph-devops/qlnt-reporting` | `8083` | `http://reporting:8083` | Không (`ClusterIP`) | Không | `qlnt-shared-secrets` | `/healthz`, `/readyz` |
| `web` | `ghcr.io/qtuanph-devops/qlnt-web` | Service `80` → Container `8080` | `http://web:80` | **Có** (`/`) | Không | Không | `/` |

## 3. Quy trình CI (`.github/workflows/ci.yml`)

Workflow `platform-ci` gọn nhẹ, chỉ kiểm tra code, build/push Docker image và cập nhật tag sang `qlnt-deploy` (không dựng DB/Redis trong CI):

1. **`changes`**: phát hiện thay đổi ở `apps/web/**`, `.github/workflows/ci.yml` và từng `services/<name>/**` (`gateway`, `bff`, `identity`, `property`, `billing`, `notification`, `reporting`).
2. **`services` (`matrix.service`)**: với từng Go service có thay đổi:
   - `test -z "$(gofmt -l .)"`
   - `go vet ./...`
   - `go test -race -count=1 ./...`
   - `go build ./...`
3. **`web`**: `npm ci --legacy-peer-deps` -> `npm test -- --watchAll=false` -> `npm run build` -> upload artifact `web-build`.
4. **`docker-services` & `docker-web`**:
   - Trên `dev` / PR: build Docker image cục bộ CI (`load: true`), tag `sha-<12-ky-tu>`.
   - Trên `staging`: push lên GHCR với tag `staging-<12-ky-tu>`.
   - Trên `main`: push lên GHCR với tag `production-<12-ky-tu>`.
5. **`update-deployment`**: khi push lên `staging` hoặc `main`, tự động cập nhật `helm-charts/<service>/values.yaml` trong repo `qlnt-deploy` (`deploy/development` hoặc `deploy/production`) và tạo/merge PR tự động.

## 4. Triển khai trên Kubernetes / Helm (`qlnt-deploy`)

Repo `qlnt-deploy/helm-charts/` (nhánh `deploy/development`) đã có sẵn toàn bộ **8 chart**: `gateway`, `bff`, `identity`, `property`, `billing`, `notification`, `reporting`, `web`.

1. Tạo PostgreSQL databases & chạy toàn bộ SQL trong [database/](database/README.md) (cộng thêm [05-seed-sample-data.sql](database/05-seed-sample-data.sql) nếu cần seed mẫu).
2. Chuẩn bị Redis 7 cho `identity`.
3. Tạo các Kubernetes `Secret` (`qlnt-shared-secrets` + 4 DB secrets) và `ConfigMap` (nếu dùng `envFromConfigMap`) theo [configuration-security.md](configuration-security.md).
4. Kiểm tra chart và cài đặt với tên release trùng tên chart để khớp DNS nội bộ:
   ```bash
   for svc in identity property billing notification bff reporting gateway web; do
     helm lint "./helm-charts/$svc"
     helm upgrade --install "$svc" "./helm-charts/$svc" -n qlnt-stage
   done
   ```
5. Bật `ingress.enabled: true` và cấu hình host/TLS cho `gateway` (`/api`, `/admin`) và `web` (`/`).
