# Build, CI và Deploy

Đây là runbook chuẩn cho luồng phát hành. Branch mapping tổng quan ở
[current-state.md](current-state.md); trạng thái cluster phải xác minh riêng.

## Branch, image và chart đích

| Branch nguồn `qlnt-platform` | Nội dung CI phát hành | Image | Branch `qlnt-deploy` |
|---|---|---|---|
| `dev` | 7 Go service + web | `sha-<12-char-sha>`; build CI-local, không push GHCR | Không tự cập nhật chart |
| `staging` | 7 Go service + web | `staging-<12-char-sha>`; push GHCR | `deploy/development`: 7 service + web |
| `main` | Spring Boot `core` + web | `production-<12-char-sha>`; push GHCR | `deploy/production`: `core` + web |

Các workflow ở mỗi branch tương ứng với stack của branch đó. Không lấy pipeline
Go trên `dev`/`staging` làm mô tả pipeline production trên `main`.

## CI và publish

Workflow nằm tại `qlnt-platform/.github/workflows/ci.yml`. Với Go services,
CI phát hiện service thay đổi rồi chạy `gofmt`, `go vet`, `go test -race` và
`go build`. Web chạy `npm ci`, unit tests, `npm run build` và lưu artifact.
Workflow `main` verify Spring `core` bằng Maven với PostgreSQL tạm trong runner,
ngoài phần verify web.

Pull request và push lên `dev` build image CI-local (`load: true`), không
publish lên GHCR. Push lên `staging`/`main` publish image với tag gắn 12 ký tự
đầu của commit SHA:

- Go images: `ghcr.io/qtuanph-devops/qlnt-<service>:<tag>`
- Legacy API: `ghcr.io/qtuanph-devops/qlnt-core:<tag>`
- Web: `ghcr.io/qtuanph-devops/qlnt-web:<tag>`

Sau khi build thành công, `update-deployment` dùng GitHub App token để sửa
`image.tag` trong chart bị ảnh hưởng, tạo PR vào branch deploy tương ứng rồi
squash-merge PR đó. Đây là cập nhật Git; workflow **không chạy Helm và không
triển khai vào cluster**.

## Triển khai development stack

Branch `qlnt-deploy:deploy/development` chứa 8 chart: `gateway`, `bff`,
`identity`, `property`, `billing`, `notification`, `reporting` và `web`.

Trước khi cài chart, chuẩn bị PostgreSQL 17 (bốn database/role và schema từ
[database/README.md](database/README.md)), Redis 7 cho `identity`, namespace,
Ingress Controller và Secret/ConfigMap theo
[configuration-security.md](configuration-security.md). Schema không được
tạo tự động khi service start. SMTP chỉ cần nếu bật OTP email.

Từ branch `deploy/development`, chạy:

```bash
for svc in gateway bff identity property billing notification reporting web; do
  helm lint "./helm-charts/$svc"
  helm upgrade --install "$svc" "./helm-charts/$svc" -n qlnt-stage
done
```

Tạo/kiểm tra cấu hình Ingress để `/` tới web và `/api`, `/admin` tới gateway.
Các service còn lại giao tiếp qua Kubernetes Service DNS nội bộ. Dùng release
name trùng tên chart để khớp các URL mặc định.

## Production hiện tại

Branch `qlnt-deploy:deploy/production` hiện có chart `core` và `web`, khớp
pipeline `main`. Dùng hướng dẫn và Secret của chính branch production; không
cài danh sách 8 chart microservice lên production theo runbook development
này.

## Giới hạn và cutover

Repo không có Argo CD hay manifest hạ tầng; chart được áp dụng bằng Helm theo
môi trường. Trạng thái của cluster, database, Secret và dữ liệu không thể suy
ra chỉ từ Git. Trước khi triển khai hoặc chuyển traffic, dùng
[checklist triển khai](implementation-gaps.md); nếu chuyển khỏi `core`, xem
[trạng thái migrate](microservice-migration.md) để lập kế hoạch dữ liệu và
rollback.
