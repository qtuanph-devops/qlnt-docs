# Lo trinh tach microservice de xuat

> Day la de xuat dua tren code hien co; khong phai trang thai da trien khai.

## Nguyen tac

- Bat dau bang modular monolith trong `core`: package/domain boundary truoc khi
  tach deployable.
- Moi service sau nay so huu schema/data cua minh; khong doc/ghi truc tiep DB
  cua service khac.
- Chot API/event contract va owner cho moi data truoc khi tach.
- Khong tach service chi dua tren ten folder README; tach khi co nhu cau deploy,
  scale, ownership va kha nang van hanh doc lap.

## Trang thai implement (2026-12-05)

| Service | Trang thai | Ghi chu |
|---|---|---|
| Property | v1 implemented, chua cutover | Go/Gin, DB `qlnt_property`, internal API, backfill, REA parity |
| Billing | v1 implemented, chua cutover | Go/Gin, DB `qlnt_billing`, payment ledger, outbox, internal API, backfill, REA parity |
| Identity | teammate, chua co code | — |
| Notification/Reporting/Gateway | chua implement | — |

Core Spring van la runtime chinh. Chua route frontend traffic sang service moi.

## Bounded contexts ung vien

| Context ung vien | Code hien tai | Viec can lam truoc khi tach |
|---|---|---|
| Identity | `UserService`, auth controllers, `User`, password/OTP | Quyet dinh Resident la profile identity hay domain property; hoan thien auth/API contract. |
| Property | `ApartmentService`, resident/apartment logic, `Apartment`, `Resident` membership | Chuan hoa relation, ownership resident fields, rental/lease state neu la yeu cau that. |
| Billing | `BillService`, `ApartmentFeeUnit`, `Bill` | Chuan hoa money, payment transaction model, idempotency/webhook, apartment reference. |
| Notification | `NotificationService`, `ManualNotificationService`, `MailService`, `OTPService` | Tach OTP identity flow khoi notification delivery; chon durable queue/retry/storage. |
| Reporting | `ExcelExportUtil` va dashboard queries | Xac nhan nhu cau/export API; chon read model/event strategy, khong ghi vao domain DB. |
| Gateway/BFF | Chua co implementation | Chi them khi can policy/routing/aggregation tap trung; Ingress van xu ly TLS/host. |

## Trinh tu migration

### 0. Chuan hoa monolith

- Chuyen controller/service/entity theo bounded context, giam phu thuoc cheo.
- Tao migration schema co version; thay `ddl-auto=update` bang quy trinh co kiem
  soat.
- Them contract/integration tests cho auth, apartment membership, bill lifecycle
  va notification.
- Doi chieu frontend calls voi controller mappings; xoa code cu hoac implement
  contract con thieu.

### 1. Identity (ung vien dau tien)

- Chot owner cua `User`, `Resident`, email va apartment membership.
- Tach credential/OTP persistence va token key rotation strategy.
- Chuyen API theo backward-compatible path/proxy; do not copy database tables
  blindly.

### 2. Property va Billing

- Tieu chuan hoa apartment IDs va membership truoc, roi chuyen property data.
- Billing nhan apartment snapshots/contracts qua API/event, khong join truc tiep
  database property.
- Xay payment ledger/idempotency truoc khi nhan webhook/payment callback.

### 3. Notification, Reporting, Gateway

- Notification tieu thu event co retry va idempotency; khong de OTP memory-cache
  phu thuoc vao mot pod.
- Reporting xay read model tu API/event co consistency expectation ro rang.
- Them gateway khi can auth/rate-limit/routing tap trung; khong phai dieu kien
  bat buoc de bat dau tach.

### 4. Deploy doc lap

Moi service chi nhan chart/CI/release rieng sau khi co service code, health
check, resource limits, secrets, dashboards, runbook va owner ro rang. `qlnt-deploy`
hien da co chart core/web va chart mau, chua co chart da xac nhan cho cac
placeholder services.

## Quy tac cap nhat tai lieu

- Ghi ro moi muc la **implemented**, **planned** hay **proposed**.
- Khi API/data thay doi, cap nhat API catalog/domain model cung PR thay doi code.
- Dung migration PR/ADR rieng cho thay doi ownership/schema co anh huong nhieu
  service.
