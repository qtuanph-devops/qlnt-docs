# Danh muc API hien co

> Trang thai 2026-12-05: `services/property` va `services/billing` da co Go
> service v1 voi public path tuong thich core. Core van la runtime chinh;
> frontend chua route sang service moi. Billing cung cap them internal API
> duoi `/internal/v1/**` (xem `services/billing/api/internal-openapi.yaml`).

Danh sach duoi day duoc rut tu annotation mapping trong
`services/core/src/main/java/com/example/demo/controller`. Day la route duoc
khai bao trong source, khong phai bao dam rang moi flow frontend dang hoat dong.

## Authentication

| Method | Path | Muc dich |
|---|---|---|
| POST | `/api/auth/login` | Dang nhap; tra JWT |
| POST | `/api/auth/register` | Luu thong tin dang ky vao session |
| GET | `/api/auth/send-otp` | Gui OTP dang ky |
| POST | `/api/auth/verify-otp` | Xac minh OTP va tao user |
| POST | `/api/auth/resend-otp` | Gui lai OTP dang ky |
| POST | `/api/auth/forgot-password` | Gui OTP reset password |
| POST | `/api/auth/reset-password` | Xac minh OTP va doi password |

## Can ho va cu dan

| Method | Path | Muc dich |
|---|---|---|
| GET | `/api/apartments/list` | Danh sach can ho |
| GET | `/api/apartments/filter` | Loc can ho |
| GET | `/api/apartments/floors` | Danh sach tang |
| POST | `/api/apartments/batch-update-status` | Cap nhat trang thai hang loat |
| GET | `/api/admin/apartment-list` | Danh sach can ho admin |
| POST | `/api/admin/apartment-list/add-apartment` | Tao can ho |
| GET | `/api/admin/apartment-list/residents/{apartmentId}` | Cư dan cua can ho |
| GET | `/api/admin/apartment-list/edit-apartment/{id}` | Lay can ho de sua |
| POST | `/api/admin/apartment-list/edit-apartment` | Cap nhat can ho |
| DELETE | `/api/admin/apartment-list/delete/{id}` | Xoa can ho |
| POST | `/api/residents/a5e324/update/apartment` | Chay cap nhat lien ket cu dan/can ho |
| GET | `/api/residents/filter` | Loc cu dan |
| GET | `/api/residents/admin/filter` | Loc cu dan kem thong tin user |
| GET | `/api/user/apartment-detail?apartmentNumber=...` | Chi tiet can ho, bill va resident |

## Hoa don

| Method | Path | Muc dich |
|---|---|---|
| GET | `/api/bills/list` | Danh sach bill |
| GET | `/api/bills/filter` | Loc bill |
| GET | `/api/bills/{id}` | Chi tiet bill |
| POST | `/api/bills/{id}/mark-paid` | Danh dau da thanh toan |
| DELETE | `/api/bills/{id}` | Xoa bill |
| GET | `/api/admin/bills` | Danh sach bill admin |
| POST | `/api/admin/bills` | Tao bill |
| GET | `/api/admin/bills/{id}` | Chi tiet bill admin |
| PUT | `/api/admin/bills/edit/{id}` | Sua bill |
| DELETE | `/api/admin/bills/{id}` | Xoa bill admin |
| POST | `/api/admin/bills/{id}/confirm-payment` | Admin xac nhan thanh toan |

## User va thong bao

| Method | Path | Muc dich |
|---|---|---|
| GET | `/api/admin/users` | Danh sach user |
| POST | `/api/admin/users/add` | Tao user thu cong |
| POST | `/api/admin/users/delete/{id}` | Xoa user |
| POST | `/api/admin/users/deactivate/{id}` | Vo hieu hoa |
| POST | `/api/admin/users/edit/{id}` | Sua user/resident |
| GET | `/api/admin/users/edit/{id}` | Lay user de sua |
| POST | `/api/admin/users/activate/{id}` | Kich hoat user |
| GET | `/api/admin/users/resident-info/{userId}` | Thong tin resident |
| POST | `/api/admin/users/batch/delete` | Xoa hang loat |
| POST | `/api/admin/users/batch/activate` | Kich hoat hang loat |
| GET | `/api/user/home` | Thong tin user dang dang nhap |
| GET/POST | `/api/user/change-password` | Lay user ID / doi password |
| GET | `/admin/home` | Danh sach user |
| GET/POST | `/admin/change-password` | Lay user ID / doi password admin |
| POST | `/api/admin/send-noti` | Gui thong bao thu cong |
| GET | `/api/admin/notifications/manual` | Danh sach thong bao thu cong |
| POST | `/api/admin/notifications/prepare-batch` | Luu danh sach user vao session |
| POST | `/api/admin/notifications/batch/send` | Gui thong bao theo session |

## Quy tac xac thuc dang code

- `/api/admin/**` yeu cau authority `ROLE_ADMIN`.
- `/api/auth/**` va `/user/**` duoc permitAll.
- `/api/user/**` khong khop voi `/user/**`, nen theo rule `anyRequest()` phai co
  xac thuc.
- `/admin/**` khong co rule admin rieng; hien chi ap dung `authenticated`.
- Cac pattern `/api/parking-rentals/**`, `/api/contribution-types/**`,
  `/api/contributions/**`, `/api/webhook/sepay` duoc permitAll trong security
  config. Chua tim thay controller mapping tuong ung trong source core hien tai.

## Frontend/API contract chua khop

Frontend co request den mot so path khong co mapping Spring tuong ung trong
source core hien tai, gom:

- `/api/utility-bills/**`, `/api/fee-units/**`, `/api/bills/batch`
- `/api/admin/export/bills`, `/api/export/apartments`, `/api/export/users`
- `/api/notifications/**`

Kiem tra lai tung man hinh va quyet dinh endpoint nao can implement, endpoint nao
la code cu can bo truoc khi tach service. Danh sach nay duoc tim bang doi chieu
request trong `apps/web/src` voi controller mappings, khong phai API contract
da duoc phe duyet.

## Billing service (Go) — implemented v1

`services/billing` da implement cac path sau, giu nguyen contract core:

```text
GET    /api/bills/list
GET    /api/bills/filter
GET    /api/bills/{id}
POST   /api/bills/{id}/mark-paid
DELETE /api/bills/{id}
GET    /api/admin/bills
POST   /api/admin/bills
GET    /api/admin/bills/{id}
PUT    /api/admin/bills/edit/{id}
DELETE /api/admin/bills/{id}
POST   /api/admin/bills/{id}/confirm-payment
```

Internal API:

```text
POST /internal/v1/bills/first-occupancy
GET  /internal/v1/bills?apartmentNumber=&status=
GET  /internal/v1/bills/{id}
GET  /internal/v1/bills/by-reference/{code}
POST /internal/v1/bills/{id}/payments/manual
GET  /internal/v1/fee-units
```

Deviation da chot: `mark-paid` yeu cau `ROLE_ADMIN` va tra 404 JSON khi
missing; auth error dung 401/403 JSON. Chi tiet trong
`services/billing/docs/decisions.md`.

Frontend gap endpoints `/api/bills/batch-update-status`, `/api/bills/batch`,
`/api/fee-units`, `/api/utility-bills/**` van chua implement.
