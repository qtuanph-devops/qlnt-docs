# Build va deploy

## Dependencies runtime

- MySQL 8 cho backend.
- SMTP neu dung OTP/email.
- Redis la tuy chon trong phu thuoc, nhung config Redis hien dang comment.
- Kubernetes/Rancher va ingress controller neu deploy qua Helm.

Khong tim thay Docker Compose, Argo CD Application hay manifest tao MySQL trong
hai repo hien tai. MySQL/Redis/Ingress duoc xem la ha tang ben ngoai.

## Chay local

Tao database:

```sql
CREATE DATABASE bluemoon_db;
```

Backend can `APP_JWT_SECRET` va `APP_ADMIN_PASSWORD`; xem
[cau hinh va bao mat](configuration-security.md), sau do:

```bash
cd services/core
./mvnw spring-boot:run
```

Frontend:

```bash
cd apps/web
cp .env.example .env
npm install
npm start
```

Web mac dinh chay tai `http://localhost:3000`, backend tai
`http://localhost:9090`.

## Docker va CI

- Core Dockerfile build bang Maven va chay tren Java 17 JRE voi user khong-root,
  port 9090.
- Web Dockerfile build React bang Node 20; nginx unprivileged phuc vu port 8080.
- Workflow `.github/workflows/ci.yml` dung Java 17 va Node 20.
- Maven job bo qua tests vi test context can MySQL; web job chay tests voi
  `--passWithNoTests`, sau do build.
- Image du kien: `ghcr.io/<owner>/qlnt-core` va `ghcr.io/<owner>/qlnt-web`.
  Workflow push image khi event la push vao `main`.

## Helm

`qlnt-deploy/helm-charts` co:

| Chart | Image mac dinh | Service/Container port |
|---|---|---|
| `core` | `ghcr.io/qtuanph-devops/qlnt-core` | 9090 |
| `web` | `ghcr.io/qtuanph-devops/qlnt-web` | 80 / 8080 |
| `sample-service` | Chart mau | 80 |

Ingress va autoscaling mac dinh tat. Core doc runtime credentials tu
`qlnt-runtime-secrets`; chi URL datasource va CORS origin duoc dat trong values
mac dinh.

Lenh kiem tra chart:

```bash
helm lint ./helm-charts/core
helm lint ./helm-charts/web
helm template core ./helm-charts/core -n qlnt-stage
helm template web ./helm-charts/web -n qlnt-stage
```

Lenh cai chart mau:

```bash
helm upgrade --install core ./helm-charts/core -n qlnt-stage --set image.tag=sha-<commit>
helm upgrade --install web ./helm-charts/web -n qlnt-stage --set image.tag=sha-<commit>
```

Can tao Secret va namespace truoc. Khong dung command tren production truoc khi
doi host, CORS, image tag va secret theo moi truong.
