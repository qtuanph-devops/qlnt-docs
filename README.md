# QuanLyPhongTro documentation

Tài liệu này mô tả kiến trúc, database, biến môi trường, API và quy trình build/deploy của hệ thống **Quản Lý Nhà Trọ (QLNT)** trên cả nhánh đang vận hành (`staging`/`main` với `core`) và nhánh microservice mới (`dev` với 7 Go services độc lập + `web`).

## Bắt đầu từ đâu

1. [Tổng quan hiện trạng](current-state.md)
2. [Database SQL thủ công](database/README.md) (`database/*.sql`)
3. [Cấu hình, Hạ tầng & Biến môi trường K8s (ConfigMap / Secret)](configuration-security.md)
4. [Mô hình dữ liệu và miền nghiệp vụ](domain-model.md)
5. [Danh mục API](api-catalog.md)
6. [Build, CI và Deploy](deployment.md)
7. [Trạng thái migrate microservice](microservice-migration.md)
8. [Khoảng trống và lưu ý vận hành](implementation-gaps.md)

## Ranh giới Source of Truth

- `qlnt-platform`: chứa source code ứng dụng (`apps/web`, 7 Go microservices trong `services/*` trên `dev`, và monolith cũ `services/core` đang chạy trên `staging`/`main`).
- `qlnt-deploy`: chứa Helm chart triển khai lên Kubernetes/Rancher (`deploy/development` và `deploy/production`).
- `qlnt-docs`: chứa tài liệu kỹ thuật đối chiếu trực tiếp từ code và toàn bộ file SQL khởi tạo database thủ công trong [database/](database/README.md).

## Repo liên quan

- [qlnt-platform](https://github.com/qtuanph-devops/qlnt-platform)
- [qlnt-deploy](https://github.com/qtuanph-devops/qlnt-deploy)
