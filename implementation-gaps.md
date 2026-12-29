# Checklist triển khai và cutover

Checklist này dùng để xác minh **từng môi trường** trước khi triển khai hoặc
chuyển traffic. Các mục chưa đánh dấu không khẳng định là chưa làm; trạng thái
cluster phải được kiểm tra trực tiếp. Runbook chuẩn nằm ở
[deployment.md](deployment.md).

## Hạ tầng và dữ liệu (stack Go)

- [ ] PostgreSQL 17 sẵn sàng; bốn database/role và schema đúng phiên bản đã
  được tạo theo [database/README.md](database/README.md).
- [ ] Redis 7 sẵn sàng cho `identity`; SMTP được cấu hình nếu bật OTP email.
- [ ] Backfill và đối soát được kiểm thử nếu giữ dữ liệu từ `bluemoon_db`; kế
  hoạch chuyển user/resident sang `identity` đã được xác nhận.

## Cấu hình và phát hành

- [ ] Secret/ConfigMap đúng namespace; JWT secret và internal token khớp giữa
  service theo [configuration-security.md](configuration-security.md).
- [ ] Image tag trong `values.yaml` khớp môi trường và branch nguồn.
- [ ] Chart được lint/render; release name khớp DNS mà service sử dụng.
- [ ] Ingress/TLS trỏ `/` tới web và `/api`, `/admin` tới gateway.
- [ ] Pod ready; kiểm thử đăng nhập, API chính, thanh toán/thông báo và export
  qua Ingress.

## Cutover và rollback

- [ ] Có kế hoạch rollback về image/chart và bảo toàn dữ liệu trước cutover.
- [ ] Xác nhận cluster đã nhận cấu hình mới; CI chỉ cập nhật image tag trong
  repo deploy, không tự chạy Helm hoặc triển khai vào cluster.

Repo không thể xác nhận trạng thái thực của database, Secret, cluster hoặc dữ
liệu production; cần đối chiếu Rancher/Kubernetes và runbook vận hành.
