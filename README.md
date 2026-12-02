# QuanLyPhongTro documentation

Tai lieu nay ghi lai trang thai hien tai cua he thong va tach ro phan da co trong
source code voi phan kien truc microservice moi la de xuat. Cap nhat tai lieu
khi thay doi code hoac quy trinh deploy.

## Bat dau tu dau

1. [Tong quan hien trang](current-state.md)
2. [Mo hinh du lieu va mien nghiep vu](domain-model.md)
3. [Danh muc API hien co](api-catalog.md)
4. [Cau hinh va bao mat](configuration-security.md)
5. [Build va deploy](deployment.md)
6. [Khoang trong va sai lech hien tai](implementation-gaps.md)
7. [Lo trinh tach microservice de xuat](microservice-migration.md)

## Bien gioi source of truth

- `qlnt-platform` la source code ung dung; `services/core` hien la backend dang
  chay.
- `qlnt-deploy` chua Helm chart cho `core`, `web` va chart mau.
- `qlnt-docs` mo ta hanh vi da doi chieu voi code. Cac muc ghi "de xuat" khong
  phai la tinh nang da duoc implement.

## Repo lien quan

- [qlnt-platform](https://github.com/qtuanph-devops/qlnt-platform)
- [qlnt-deploy](https://github.com/qtuanph-devops/qlnt-deploy)

Tai lieu duoc tao tu viec doc README, manifest, controller, entity, service,
security config, workflow, Helm values va cau truc source hien co. Cac thu muc
asset vendored va file media khong duoc xem la logic nghiep vu.
