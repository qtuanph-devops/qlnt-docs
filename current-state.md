# Tong quan hien trang

## Trang thai kien truc

He thong hien la **monolith trong mot monorepo**, khong phai tap hop cac
microservice doc lap:

```text
Trinh duyet
  └── React web (apps/web)
       └── HTTP API /api
            └── Spring Boot core (services/core, port 9090)
                 └── PostgreSQL
```

`services/identity`, `notification`, `reporting` va `gateway` trong
`qlnt-platform` hien chi co README mo ta huong tuong lai. `services/property`
va `services/billing` da co code Go/Gin v1, migration, test va backfill,
nhung **chua cutover traffic**: core Spring van la runtime chinh. Kien truc
dich va ranh gioi domain de xuat duoc trinh bay rieng trong
[lo trinh migration](microservice-migration.md).

## Trang thai migration (2026-12-05)

- **Property**: Go/Gin v1, PostgreSQL rieng `qlnt_property`, internal API,
  backfill/reconcile, REA parity pass. Nhanh `feat/property-service-go`.
- **Billing**: Go/Gin v1, PostgreSQL rieng `qlnt_billing`, internal API,
  payment ledger, outbox, backfill/reconcile, REA parity pass. Nhanh
  `feat/billing-service-go`.
- **Identity**: teammate phu trach, chua co code trong nhanh hien tai.
- Core van so huu write path va notification; cac service moi chay parallel.
- Chua co gateway/BFF, chua route public traffic sang service moi.

## Thanh phan

### Web

- React 18, Create React App (`react-scripts` 5), Node.js 26 LTS, React Router 6
  va Chakra UI.
- `src/routes.js` khai bao cac man hinh auth, admin va user.
- Man hinh nghiep vu gom quan ly can ho, cu dan, hoa don, thanh toan va profile.
- Frontend dung Axios/fetch; goi `/api` cung origin. `REACT_APP_API_BASE_URL`
  mac dinh rong; luc dev, CRA proxy `/api` sang `http://localhost:9090`.
- Token duoc luu trong `localStorage`, gui qua `Authorization: Bearer ...`.

### Backend

- Java 17, Spring Boot 3.4.3, Maven; ung dung khoi dong tai port 9090.
- Code Java nam trong package `com.example.demo`, gom controller, DTO, entity,
  repository, service, security, validation va util.
- Persistence dung Spring Data JPA/Hibernate va PostgreSQL 17. Schema duoc cap nhat
  bang `spring.jpa.hibernate.ddl-auto=update`; chua co migration Flyway/Liquibase
  trong repo.
- Email OTP dung SMTP. OTP/cache hien tai nam trong Caffeine trong bo nho; Redis
  dependency co mat nhung cau hinh va luong su dung Redis dang comment/khong
  duoc bat trong config hien tai.
- Backend co mot test `contextLoads`; CI chay test nay voi PostgreSQL service tam.

## Khoi tao du lieu

- `ApartmentConfig` tao du lieu can ho mau neu bang `apartments` dang rong. Vong
  lap hien tai chay 10 tang x 5 can = 50 can; comment trong code ghi 150. Nhanh
  xu ly penthouse cho tang 15 khong the chay vi vong lap chi toi tang 10.
- `AdminUserInitializer` tao tai khoan `admin` neu chua ton tai. Mat khau phai
  duoc cap qua `APP_ADMIN_PASSWORD`; khong con fallback mat khau trong source.
- `ApartmentFeeUnitService` tao don gia mac dinh khi duoc goi lan dau. Don gia
  chi tiet va noi su dung nam trong source code.

Du lieu mau va hanh vi khoi dong khong nen duoc nham voi migration du lieu
production.

## Build va phat hanh

- GitHub Actions workflow `platform-ci` chay verify tren `dev`, `staging`,
  `main` va pull request vao cac nhanh nay.
- Web chay test (chap nhan chua co test) va production build.
- Core chay `mvnw verify` voi PostgreSQL 17.
- `dev` chi build image CI-local; `staging` va `main` publish image GHCR voi tag
  `sha-<commit>` sau khi verify thanh cong.
- `staging` cap nhat tag trong `qlnt-deploy:deploy/development`; `main` cap
  nhat `qlnt-deploy:deploy/production` qua PR tu dong.
- Docker image backend chay user khong-phai-root. Web image dung nginx
  unprivileged.
- `qlnt-deploy` co Helm chart cho core/web va chart mau. Ingress mac dinh tat.

## Nguon tham chieu

- [README monorepo](https://github.com/qtuanph-devops/qlnt-platform/blob/main/README.md)
- [Spring Boot core](https://github.com/qtuanph-devops/qlnt-platform/tree/main/services/core)
- [React web](https://github.com/qtuanph-devops/qlnt-platform/tree/main/apps/web)
- [CI workflow](https://github.com/qtuanph-devops/qlnt-platform/blob/main/.github/workflows/ci.yml)
- [Helm charts](https://github.com/qtuanph-devops/qlnt-deploy/tree/main/helm-charts)
