# Ảnh chụp giao diện quản trị (Staging)

Bộ ảnh chụp màn hình thực tế tại môi trường Staging (`https://do2606-qtuanph-qlnt.do2606.click`, bundle `main.c2566eb8.js`, tag `staging-338e63f8c1e2`) sau khi hoàn tất tích hợp Redis trên cả 7 Go microservices và kiểm thử toàn bộ luồng Admin.

## 1. Tổng quan quản trị (`Admin Main Dashboard`)

![Admin Main Dashboard](admin-01-dashboard.png)

Hiển thị số liệu thời gian thực từ `reporting`, `property`, `identity` và `billing`: 50 căn hộ (`2` đang ở, `48` trống), `4` tài khoản, doanh thu đã thu/chưa thanh toán bằng VND và bảng phân tích theo từng loại hóa đơn tiếng Việt.

## 2. Hồ sơ quản trị viên (`Admin Profile`)

![Admin Profile](admin-02-profile.png)

Bố cục lưới 2 hàng cân đối, không chồng lấn (`Banner`, `Your Information`, `Your Apartments`). Chỉ gọi `GET /api/user/home` đúng 1 lần khi mở trang.

## 3. Quản lý căn hộ (`Apartment Management`)

![Apartment Management](admin-03-apartments.png)

Danh sách 50 căn hộ phân trang kèm đầy đủ thanh công cụ (`New Apartment`, `Select All`, `Set Status`, `Filter`, `Export`) và modal xem danh sách cư dân theo từng căn.

## 4. Quản lý cư dân & thông báo (`Resident Management`)

![Resident Management](admin-04-residents.png)

Danh sách tài khoản cư dân với thanh công cụ `New Account`, `Select All`, `Activate`, `Delete`, `Notify`, `Filter`, `Export`. Tài khoản `admin` được khóa thao tác chọn/sửa/xóa để tránh vô hiệu hóa nhầm.

## 5. Quản lý hóa đơn (`Bill Management`)

![Bill Management](admin-05-bills.png)

Bảng hóa đơn định dạng chuẩn Việt Nam (`1.500.000 ₫`, `25/12/2026`, `01/12/2026 01:00`), hỗ trợ tìm kiếm trực tiếp, bộ lọc, xuất Excel, xác nhận thanh toán và chặn xóa hóa đơn đã thanh toán (`409 Conflict`).
