# Cau hinh va bao mat

## Bien moi truong

| Bien | Bat buoc | Ghi chu |
|---|---:|---|
| `APP_JWT_SECRET` | Co | Base64 cua key ngau nhien; sau decode toi thieu 32 bytes de dung HS256. |
| `APP_ADMIN_PASSWORD` | Co | Mat khau dung khi khoi tao user `admin` lan dau. |
| `SPRING_DATASOURCE_URL` | Khong | Mac dinh local tro toi MySQL `bluemoon_db`. |
| `SPRING_DATASOURCE_USERNAME` | Khong | Mac dinh `root`. |
| `SPRING_DATASOURCE_PASSWORD` | Khong | Mac dinh rong; cung cap secret cho moi truong that. |
| `SPRING_MAIL_HOST` / `SPRING_MAIL_PORT` | Khong | Mac dinh Gmail SMTP, port 587. |
| `SPRING_MAIL_USERNAME` / `SPRING_MAIL_PASSWORD` | Khi gui email | SMTP credentials. |
| `APP_JWT_EXPIRATION` | Khong | Mac dinh 36,000,000 ms (10 gio). |
| `APP_CORS_ALLOWED_ORIGINS` | Khong | Danh sach origin, phan cach dau phay. |
| `REACT_APP_API_BASE_URL` | Khi build web | URL cong khai cua API; day la public config, khong phai secret. |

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
