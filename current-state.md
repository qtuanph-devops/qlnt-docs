# Tổng quan hiện trạng

## Ánh xạ branch giữa code và deploy

Các branch là các luồng phát hành khác nhau; không nên hiểu `main` và
`staging` là cùng một kiến trúc.

| `qlnt-platform` | Stack trong branch | Build/publish hiện tại | Branch/chart trong `qlnt-deploy` |
|---|---|---|---|
| `dev` | React web + 7 Go/Gin services | Verify và build image CI-local (`sha-*`); không push GHCR | Chưa có deploy branch tự động |
| `staging` | React web + 7 Go/Gin services | Push image `staging-*` lên GHCR | `deploy/development`: 7 service + web |
| `main` | React web + Spring Boot `core` | Push image `production-*` cho `core`/web | `deploy/production`: `core` + web |

Đây là trạng thái repo/workflow, **không chứng minh cluster đã được cập nhật
hoặc đang chạy đúng các image đó**. Kiểm tra cluster riêng theo runbook
[Build, CI và Deploy](deployment.md). Workflow và `values.yaml` trên đúng
branch là căn cứ khi branch thay đổi.

## Kiến trúc microservice (`dev` và `staging`)

```text
Browser
  └── Ingress: / -> web (Nginx:8080)
               /api, /admin -> gateway (9090)
                                  ├── identity (8082)
                                  ├── property (8080)
                                  ├── billing (8081)
                                  ├── notification (8084)
                                  ├── bff (8085)
                                  └── reporting (8083)
```

`gateway` định tuyến API; `bff` điều phối thao tác cần nhiều domain. `identity`,
`property`, `billing` và `notification` sở hữu bốn PostgreSQL database riêng;
`identity` còn cần Redis. `billing` phát outbox; `notification` poll outbox qua
HTTP. Các service gọi API nội bộ bằng `X-Internal-Token`. Không cần Kafka hay
RabbitMQ trong luồng này.

Go services không tạo schema khi start. PostgreSQL/schema phải được chuẩn bị
theo [database README](database/README.md); biến runtime và Secret/ConfigMap
được mô tả trong [configuration-security.md](configuration-security.md).

## Production hiện tại

`qlnt-platform/main` vẫn có luồng build cho Spring Boot `services/core` cùng
web; `qlnt-deploy/deploy/production` chỉ có chart `core` và `web`. Vì vậy việc
chuyển code microservice lên `staging` chưa đồng nghĩa production đã cutover.
Các bước cần kiểm tra trước khi cutover được gom trong
[microservice-migration.md](microservice-migration.md) và
[implementation-gaps.md](implementation-gaps.md).

## Tài liệu chi tiết

- Route/API: [api-catalog.md](api-catalog.md)
- Database/domain: [domain-model.md](domain-model.md)
- Build, publish image và cài Helm: [deployment.md](deployment.md)
