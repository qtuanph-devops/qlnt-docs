# Build va deploy

## Dependencies runtime

- PostgreSQL 17 cho backend; co the dat ngoai cluster.
- SMTP neu dung OTP/email.
- Redis la tuy chon trong phu thuoc, nhung config Redis hien dang comment.
- Kubernetes/Rancher va ingress controller neu deploy qua Helm.

Khong tim thay Docker Compose, Argo CD Application hay manifest tao PostgreSQL
trong hai repo hien tai. PostgreSQL/Redis/Ingress duoc xem la ha tang ben ngoai.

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
npm ci --legacy-peer-deps
npm start
```

Web mac dinh chay tai `http://localhost:3000`, backend tai
`http://localhost:9090`.

## Docker va CI

- Core Dockerfile build bang Maven 3.10.2, chay tren Java 17 JRE voi user
  khong-root, port 9090.
- Web Dockerfile build React bang Node 26 LTS; nginx unprivileged 1.30 phuc vu
  port 8080.
- Workflow `.github/workflows/ci.yml` dung Java 17 va Node 26 LTS.
- Maven job chay `verify` voi PostgreSQL service tam; web job chay tests voi
  `--passWithNoTests`, sau do build.
- Core Docker image duoc dong goi tu JAR da verify, tranh tai dependency Maven
  lan thu hai trong image build.
- Branch `dev` chay verify va build image CI-local, khong publish.
- Push `staging` hoac `main` sau khi verify thanh cong se push image len GHCR
  voi tag theo commit `sha-<commit>`.
- `staging` cap nhat tag trong `qlnt-deploy:deploy/development`; `main` cap
  nhat `qlnt-deploy:deploy/production`. Workflow tao va merge PR de cap nhat hai
  file values.
- Workflow can repository secret `DEPLOY_REPO_TOKEN`: fine-grained PAT chi cap
  quyen Contents va Pull requests read/write tren `qlnt-deploy`. Publish GHCR
  dung `GITHUB_TOKEN` voi `packages: write`.
- `staging`, `main` va hai nhanh `deploy/*` duoc bao ve bang PR; `dev` cho phep
  push truc tiep.

## Helm

`qlnt-deploy/helm-charts` co:

| Chart | Image mac dinh | Service/Container port |
|---|---|---|
| `core` | `ghcr.io/qtuanph-devops/qlnt-core` | 9090 |
| `web` | `ghcr.io/qtuanph-devops/qlnt-web` | 80 / 8080 |
| `sample-service` | Chart mau | 80 |

Ingress va autoscaling mac dinh tat. Core doc runtime credentials tu
`qlnt-runtime-secrets` qua `envFrom`; `SPRING_DATASOURCE_URL` va
`APP_CORS_ALLOWED_ORIGINS` nam trong `env:` cua `values.yaml`.

PostgreSQL nam ngoai cluster. Truoc khi cai chart:

1. Tao database `bluemoon_db` va role rieng (xem
   [cau hinh va bao mat](configuration-security.md)).
2. Tro `SPRING_DATASOURCE_URL` toi host Postgres, vi du
   `jdbc:postgresql://<host>:5432/bluemoon_db?sslmode=require`.
3. Tao Secret `qlnt-runtime-secrets` voi username/password cua role do.

Hibernate `ddl-auto=update` tao bang khi core start; khong can chay SQL tao bang.

Lenh kiem tra chart:

```bash
helm lint ./helm-charts/core
helm lint ./helm-charts/web
helm template core ./helm-charts/core -n qlnt-stage
helm template web ./helm-charts/web -n qlnt-stage
```

`deploy/development` theo doi image tu `staging`; `deploy/production` theo doi
image tu `main`. Moi nhanh luu `sha-<commit>` rieng trong
`helm-charts/core/values.yaml` va `helm-charts/web/values.yaml`.

Lenh cai chart mau:

```bash
helm upgrade --install core ./helm-charts/core -n qlnt-stage --set image.tag=sha-<commit>
helm upgrade --install web ./helm-charts/web -n qlnt-stage --set image.tag=sha-<commit>
```

Can tao Secret va namespace truoc. Khong dung command tren production truoc khi
doi host, CORS, image tag va secret theo moi truong.
