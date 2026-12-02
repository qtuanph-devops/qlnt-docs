# Mo hinh du lieu va mien nghiep vu

## Mien dang co trong `core`

| Mien | Entity/luong chinh | Ghi chu hien tai |
|---|---|---|
| Identity | `User`, `Resident`, login, registration OTP, reset password | `User` tham chieu `residentId` bang ID scalar, khong co JPA relation. |
| Property | `Apartment`, trang thai can ho, cu dan gan voi can ho | Can ho giu tap ID cu dan va ID hoa don; `Resident` giu tap chuoi `apartmentNumber`. |
| Billing | `Bill`, `ApartmentFeeUnit`, xac nhan thanh toan, QR/payment metadata | Chua co entity rieng cho payment transaction; mot so truong payment nam truc tiep tren `Bill`. |
| Notification | `Notification`, `ManualNotification`, email OTP | Notification co quan he JPA den `Resident`; manual notification co quan he nhieu-nhieu. |
| Reporting | `ExcelExportUtil` va cac view/dashboard frontend | Chua thay controller reporting/export trong danh sach mapping backend hien tai. |

Day la cach chia mien de doc code monolith, khong phai cac service da tach.

## Bang va quan he

- `users`: ten dang nhap, BCrypt password, role, activation, `residentId`.
- `residents`: ho ten, email unique, dien thoai, tuoi, gioi tinh, status, role;
  danh sach apartment number duoc luu qua element collection
  `resident_apartment_numbers`.
- `apartments`: apartment number unique, `roomNumber` dang chuoi, tang, dien
  tich, type/status; tap ID hoa don va cu dan luu qua
  `apartment_bills` / `apartment_residents`.
- `bills`: apartment number dang chuoi, bill type, amount (`Double`), han thanh
  toan, status va cac truong QR/transaction/payment reference.
- `apartment_fee_units`: don gia theo m2, dien, nuoc, bai xe.
- `notifications`: FK den `residents`, noi dung, link, trang thai da doc, thoi
  diem tao.
- `manualNotifications`: thong bao thu cong, noi dung va danh sach resident qua
  bang lien ket nhieu-nhieu.

## Lien ket va gioi han can luu y khi tach

1. Lien ket `User`–`Resident` la `residentId`, chua duoc khai bao nhu FK/entity
   relation. Xac dinh ro owner va chinh sach xoa truoc khi tach identity.
2. Lien ket can ho–cu dan ton tai theo ca ID va apartment number; cap nhat
   chuyen tiep giua hai cach nay hien do service thuc hien. Can chuan hoa ID va
   quy tac dong bo truoc khi tach property.
3. Hoa don tham chieu can ho bang `apartmentNumber`; `Apartment.billIds` la tap
   scalar. Chua co `Rental`, `Lease`, `Room`, `Payment` hoac `PaymentTransaction`
   entity trong model hien tai.
4. `Bill.amount` la floating-point. Truoc khi tach billing/bao cao, can chot
   don vi tien, decimal precision, rounding va idempotency cho giao dich.
5. Hibernate `ddl-auto=update` khong thay the migration co version. Can tao
   migration va kiem thu chuyen schema truoc khi phan tach database.

## Luong nghiep vu nhin thay trong code

- Dang ky: POST thong tin user tam vao HTTP session, gui OTP qua email, xac minh
  OTP roi tao Resident va User.
- Quan ly can ho: admin tao/sua/xoa can ho; viec gan cu dan cap nhat cac tap ID
  va co the tao cac bill chi phi khi day la cu dan dau tien.
- Hoa don: admin tao/sua/xoa bill; resident xem bill qua cac man hinh web; admin
  co endpoint xac nhan thanh toan.
- Thong bao: tao notification cho resident va luu thong bao thu cong.

Chi tiet route da khai bao nam trong [API catalog](api-catalog.md).
