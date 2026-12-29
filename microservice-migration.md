# Trạng thái migrate Microservice

## Trạng thái theo repo

- `qlnt-platform/dev` và `qlnt-platform/staging` có 7 Go/Gin service cùng web.
- `qlnt-deploy/deploy/development` có chart cho 7 service và web; CI trên
  `staging` publish image rồi cập nhật tag ở branch này.
- `qlnt-platform/main` vẫn phát hành Spring Boot `core` cùng web.
  `qlnt-deploy/deploy/production` hiện vẫn chỉ có chart `core` và web.

Vì vậy code và chart microservice đã có trong luồng staging, nhưng **không thể
kết luận production đã cutover**. Git không chứng minh trạng thái workload
đang chạy trong cluster. Branch mapping và quy trình phát hành được mô tả một
lần tại [deployment.md](deployment.md).

## Trước khi chuyển production

1. Xác minh staging thực tế: image tag, chart, Secret/ConfigMap, readiness,
   Ingress và luồng end-to-end.
2. Chuẩn bị PostgreSQL 17, bốn database/role, schema SQL và Redis 7 theo
   [database/README.md](database/README.md).
3. Nếu giữ dữ liệu từ `bluemoon_db`, lập và kiểm thử kế hoạch backfill. Có công
   cụ backfill/reconcile cho `property` và `billing`; cách chuyển user/resident
   sang `identity` cần xác nhận riêng.
4. Lập kế hoạch cutover, rollback và bảo toàn dữ liệu; không chỉ đổi image tag
   hoặc Ingress.

Checklist xác minh theo môi trường nằm trong
[implementation-gaps.md](implementation-gaps.md). Chi tiết service/API/domain
nằm trong [api-catalog.md](api-catalog.md) và [domain-model.md](domain-model.md).
