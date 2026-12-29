# QuanLyPhongTro documentation

Tài liệu kỹ thuật và runbook cho hệ thống **Quản Lý Nhà Trọ (QLNT)**. Bắt đầu
từ [tổng quan hiện trạng](current-state.md), sau đó dùng
[runbook build/deploy](deployment.md) khi phát hành hoặc triển khai.

## Mục lục

### Vận hành và kiến trúc

1. [Tổng quan hiện trạng và ánh xạ nhánh](current-state.md)
2. [Build, CI và Deploy](deployment.md) — nguồn chuẩn cho quy trình phát hành
3. [Trạng thái migrate microservice](microservice-migration.md)
4. [Checklist trước khi triển khai/cutover](implementation-gaps.md)

### Tham khảo kỹ thuật

5. [Database SQL thủ công](database/README.md)
6. [Cấu hình, hạ tầng và bảo mật](configuration-security.md)
7. [Mô hình dữ liệu và miền nghiệp vụ](domain-model.md)
8. [Danh mục API](api-catalog.md)
9. [Ảnh chụp giao diện quản trị (Staging)](screenshots/README.md)

## Repo nào là nguồn sự thật?

- **Code và pipeline:** `qlnt-platform`, theo đúng branch đang phát hành.
- **Helm chart và image tag:** `qlnt-deploy`, theo branch đích được ghi trong
  [deployment.md](deployment.md).
- **Hướng dẫn và SQL khởi tạo:** repo này. Các tài liệu API, cấu hình và domain
  tập trung vào stack Go microservice; trạng thái production theo branch được
  ghi riêng trong [current-state.md](current-state.md).

Khi tài liệu và repo khác nhau, ưu tiên workflow của branch nguồn cùng
`values.yaml` của branch deploy tương ứng. Chỉ cập nhật tài liệu tổng quan và
runbook khi các branch này đổi; không sao chép lại toàn bộ danh sách biến/API
vào nhiều tài liệu.

## Ba repo

- [qlnt-platform](https://github.com/qtuanph-devops/qlnt-platform) — source ứng dụng.
- [qlnt-deploy](https://github.com/qtuanph-devops/qlnt-deploy) — Helm charts.
- Repo hiện tại — tài liệu và SQL.
