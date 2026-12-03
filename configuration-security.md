# Cau hinh va bao mat

## Bien moi truong

| Bien | Bat buoc | Noi khai bao | Ghi chu |
|---|---:|---|---|
| `APP_JWT_SECRET` | Co | Secret | Base64 cua key ngau nhien; sau decode toi thieu 32 bytes de dung HS256. |
| `APP_ADMIN_PASSWORD` | Co | Secret | Mat khau dung khi khoi tao user `admin` lan dau. |
| `SPRING_DATASOURCE_URL` | Co khi deploy | ConfigMap/values | JDBC URL PostgreSQL, vi du `jdbc:postgresql://host:5432/bluemoon_db?sslmode=require`. |
| `SPRING_DATASOURCE_USERNAME` | Co khi deploy | Secret | User PostgreSQL; nen la role rieng, khong dung `postgres`. |
| `SPRING_DATASOURCE_PASSWORD` | Co khi deploy | Secret | Password cua role do. |
| `SPRING_MAIL_HOST` / `SPRING_MAIL_PORT` | Khong | ConfigMap/values | Mac dinh Gmail SMTP, port 587. |
| `SPRING_MAIL_USERNAME` / `SPRING_MAIL_PASSWORD` | Khi gui email | Secret | SMTP credentials. |
| `APP_JWT_EXPIRATION` | Khong | ConfigMap/values | Mac dinh 36,000,000 ms (10 gio). |
| `APP_CORS_ALLOWED_ORIGINS` | Khong | ConfigMap/values | Danh sach origin, phan cach dau phay. |
| `REACT_APP_API_BASE_URL` | Khong | Build-time public | Mac dinh rong = goi `/api` cung origin; khong phai secret. |

## Database PostgreSQL

- `bluemoon_db` trong JDBC URL la ten **database**, khong phai schema.
- Phai tao database truoc khi app start; PostgreSQL khong tu tao database.
- Schema mac dinh la `public`; Hibernate `ddl-auto=update` tu tao bang trong do.
- Du lieu mau do `ApartmentConfig` va `AdminUserInitializer` seed khi bang rong.
- PostgreSQL so sanh chuoi phan biet hoa/thuong. Can chuan hoa email ve lowercase
  khi dang ky/dang nhap, hoac dung `LOWER(email)` trong query.

Tao database va role rieng:

```sql
CREATE ROLE qlnt LOGIN PASSWORD 'mat-khau-manh';
CREATE DATABASE bluemoon_db OWNER qlnt ENCODING 'UTF8' TEMPLATE template0;
```

Khong dung user `postgres` cho ung dung. Role so huu database la du de tao bang
trong schema `public` (PostgreSQL 15+).

JDBC URL cho moi truong that:

```text
jdbc:postgresql://<host>:5432/bluemoon_db?sslmode=require
```

`APP_JWT_SECRET` va `APP_ADMIN_PASSWORD` khong co fallback trong
`application.properties`. Khong commit gia tri that. `.env` local trong web
duoc ignore boi `qlnt-platform/.gitignore`; file `.env.example` chi nen chua
gia tri mau khong nhay cam.

Vi du tao key cho moi truong local tu shell:

```bash
export APP_JWT_SECRET="$(openssl rand -base64 48)"
read -r -s -p "APP_ADMIN_PASSWORD: " APP_ADMIN_PASSWORD
export APP_ADMIN_PASSWORD
cd services/core
./mvnw spring-boot:run
```

Luu key on dinh trong secret manager cho moi truong can duy tri token qua cac lan
restart; khong tao key moi moi lan khoi dong staging/production.

## Authentication

- Password user duoc ma hoa bang BCrypt.
- Backend phat hanh JWT HS256; filter doc `Authorization: Bearer ...`.
- Frontend luu token trong `localStorage`.
- OTP duoc hash truoc khi luu trong Caffeine cache va het han sau 5 phut.
- CORS lay origin tu `APP_CORS_ALLOWED_ORIGINS`.

## Cau hinh can than trong

- `AdminUserInitializer` tao username `admin` neu chua co user; secret chi dung
  tai thoi diem tao tai khoan dau tien. Thay doi env sau do khong doi password
  hien tai.
- OTP cache va dem attempt nam trong memory cua tung instance; khong chia se
  giua cac replica.
- Redis config trong `application.properties` dang comment. Khong xem Redis la
  backend OTP/cache dang hoat dong.
- Chi route `/api/admin/**` co rule role admin tong quat. Kiem tra lai cac API
  user/admin va cac `@PreAuthorize` khi thay doi security config.
- Khong dua credential vao Helm `values.yaml`; chart core tham chieu Secret
  `qlnt-runtime-secrets` theo huong dan trong qlnt-deploy.

## Public repository checklist

- Khong add `.env`, private key, credential, dump database hoac du lieu nguoi
  dung.
- Kiem tra lai Git index truoc push, khong chi dua vao `.gitignore`.
- Rotate credential neu tung duoc commit/truyen qua log; xoa file trong commit
  moi khong xoa credential khoi Git history cu.
- Cac fallback secret da duoc bo khoi config core truoc khi publish repo.
