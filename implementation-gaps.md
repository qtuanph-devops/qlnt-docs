# Khoang trong va sai lech hien tai

Tai lieu nay ghi nhan nhung diem can xac minh/hoan thien truoc khi xem cac README
microservice nhu contract chinh thuc.

## Kien truc va du lieu

- `services/core` dang chua nghiep vu; cac thu muc `identity`, `property`,
  `billing`, `notification`, `reporting`, `gateway` chua co code.
- README placeholder mo ta `rooms`, `rentals`, `parking_lots`, payment
  transactions va nhieu API tuong lai. Cac entity/bang do chua xuat hien trong
  model JPA hien tai.
- Hibernate `ddl-auto=update` dang tu cap nhat schema; chua thay migration co
  version hay data migration.
- Mo hinh can ho/cu dan luu quan he qua nhieu ID scalar/element collection va
  apartment number string; chua co ranh gioi ownership ro cho database rieng.
- Backend hien chi co mot context-load test; CI chay no voi PostgreSQL service tam, nhung
  chua co test nghiep vu/integration cho cac luong quan trong.

## Khop noi frontend/backend

Frontend request den cac route chua tim thay mapping backend:

- Utility bill, fee unit va batch bill: `/api/utility-bills/**`,
  `/api/fee-units/**`, `/api/bills/batch`.
- Export: `/api/admin/export/bills`, `/api/export/apartments`,
  `/api/export/users`.
- Notification feed: `/api/notifications/**`.

Kiem tra endpoint nay tren production/current branch truoc khi dua vao API
contract chinh thuc.

## Seed va README

- `ApartmentConfig` tao 50 can (10 tang x 5), trong khi comment ghi 150.
- Nhanh tao penthouse kiem tra tang 15 nhung vong lap chi toi tang 10.
- Initial seed tao can ho mau trong database trong lan start dau tien; can xac
  nhan co phu hop moi truong production khong.

## Security va runtime

- `APP_JWT_SECRET` va `APP_ADMIN_PASSWORD` hien la required config, nhung deploy
  phai tao Secret day du truoc khi pod start.
- OTP cache nam trong memory moi pod; rate limiting/OTP validation can duoc xem
  lai truoc khi scale ngang.
- Frontend luu JWT trong localStorage; danh gia lai XSS/token lifetime va nhu cau
  refresh token.
- Cac security permitAll cho parking/contribution/SePay co route pattern nhung
  chua thay handler trong core. Xac nhan lai truoc khi them controller.

## CI va test coverage

- Web chua co test files; `--passWithNoTests` giu CI xanh nhung khong cung cap
  test coverage.
- Web build hien cho phep ESLint warnings (`CI=false`); can don warnings cu truoc
  khi chuyen sang che do fail-on-warning.

## Cac quyet dinh can chot

1. Chot domain ownership, nhat la resident/user va apartment membership.
2. Chot API/public contract truoc khi thay doi URL cho React.
3. Chuan hoa amount/currency va luong thanh toan truoc khi tach billing.
4. Them migration co version va quy trinh backfill/chuyen du lieu.
5. Bo sung integration tests cho auth, apartment membership va bill lifecycle.
