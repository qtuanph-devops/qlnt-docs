-- Dữ liệu mẫu (Seed) cho 4 database PostgreSQL của hệ thống QLNT.
--
-- Yêu cầu: Đã chạy 00-init-databases.sql và 01..04 tạo bảng trước khi chạy file này.
-- Idempotent: Có thể chạy lại nhiều lần mà không trùng dữ liệu (ON CONFLICT DO NOTHING).
--
-- Cách chạy nhanh qua psql (psql tự chuyển DB nhờ lệnh \c):
--   psql -h <pg-host> -U postgres -v ON_ERROR_STOP=1 -f 05-seed-sample-data.sql
-- Nếu chạy bằng DBeaver / pgAdmin: tách và chạy từng phần theo đúng database ghi chú ở dưới.
--
-- CẢNH BÁO PRODUCTION:
--   Service `identity` KHÔNG còn tự tạo tài khoản admin khi khởi động nữa.
--   Tài khoản dưới đây chỉ dành cho môi trường dev/staging để kiểm thử.
--   Khi triển khai production, HÃY TẠO HASH BCRYPT MỚI (không dùng mật khẩu mẫu này)
--   và đổi password ngay sau khi đăng nhập.
--
-- Tài khoản mẫu:
--   admin      / Admin@123456   (ROLE ADMIN - chỉ dùng dev/staging)
--   an.nguyen  / User@123456    (căn A0002)
--   binh.tran  / User@123456    (căn A0003)
--   cuong.le   / User@123456    (căn A0003)

-- ============================================================================
-- PHẦN 1: Database qlnt_identity
-- ============================================================================
\c qlnt_identity

BEGIN;

INSERT INTO residents (id, full_name, email, phone, age, gender, role, status) VALUES
  (1,   'Admin User',    'admin@example.com',     '0123456789', 30, 'MALE',   'RESIDENT', 'THUONGTRU'),
  (101, 'Nguyễn Văn An', 'an.nguyen@example.com', '0901000001', 35, 'MALE',   'RESIDENT', 'THUONGTRU'),
  (102, 'Trần Thị Bình', 'binh.tran@example.com', '0901000002', 29, 'FEMALE', 'RESIDENT', 'THUONGTRU'),
  (103, 'Lê Văn Cường',  'cuong.le@example.com',  '0901000003', 41, 'MALE',   'RESIDENT', 'TAMTRU')
ON CONFLICT (id) DO NOTHING;

-- Hash BCrypt ($2a$10$) của mật khẩu demo:
--   admin:     Admin@123456
--   residents: User@123456
INSERT INTO users (id, name, password_hash, role, activation, resident_id, date_created) VALUES
  (1,   'admin',     '$2a$10$Bx/aYsYmvGHcU2fSN4Dh9OMmVja8.N9DTpG8EJ3W5BZfkgGqPtLQe', 'ADMIN', true, 1,   '2026-01-01'),
  (101, 'an.nguyen', '$2a$10$iIrfs.91L.Vmz679xup10Ozuf2GZ2gOglqhQjqAhe57TE7ZmYNLm6', 'USER',  true, 101, '2026-01-15'),
  (102, 'binh.tran', '$2a$10$iIrfs.91L.Vmz679xup10Ozuf2GZ2gOglqhQjqAhe57TE7ZmYNLm6', 'USER',  true, 102, '2026-02-01'),
  (103, 'cuong.le',  '$2a$10$iIrfs.91L.Vmz679xup10Ozuf2GZ2gOglqhQjqAhe57TE7ZmYNLm6', 'USER',  true, 103, '2026-03-10')
ON CONFLICT (id) DO NOTHING;

INSERT INTO resident_apartment_numbers (resident_id, apartment_number) VALUES
  (101, 'A0002'),
  (102, 'A0003'),
  (103, 'A0003')
ON CONFLICT DO NOTHING;

SELECT setval(pg_get_serial_sequence('residents', 'id'), GREATEST((SELECT COALESCE(MAX(id), 1) FROM residents), 1), true);
SELECT setval(pg_get_serial_sequence('users', 'id'),     GREATEST((SELECT COALESCE(MAX(id), 1) FROM users), 1), true);

COMMIT;

-- ============================================================================
-- PHẦN 2: Database qlnt_property
-- ============================================================================
\c qlnt_property

BEGIN;

-- 50 căn hộ A0001..A0050 (10 tầng x 5 căn/tầng: tầng 1 KIOT, tầng 2..9 STANDARD, tầng 10 PENHOUSE)
INSERT INTO apartments (id, apartment_number, room_number, floor, area, status, type)
SELECT
  g AS id,
  'A' || lpad(g::text, 4, '0') AS apartment_number,
  (((g - 1) / 5 + 1) * 100 + ((g - 1) % 5 + 1))::text AS room_number,
  ((g - 1) / 5 + 1) AS floor,
  CASE
    WHEN g <= 5 THEN (25 + (g * 2))::numeric(10,2)
    WHEN g >= 46 THEN (105 + ((g - 45) * 5))::numeric(10,2)
    ELSE (50 + (((g - 1) % 5 + 1) * 5))::numeric(10,2)
  END AS area,
  CASE
    WHEN g = 2 THEN 'RENT'
    WHEN g = 3 THEN 'OCCUPIED'
    ELSE 'VACANT'
  END AS status,
  CASE
    WHEN g <= 5 THEN 'KIOT'
    WHEN g >= 46 THEN 'PENHOUSE'
    ELSE 'STANDARD'
  END AS type
FROM generate_series(1, 50) AS g
ON CONFLICT (id) DO NOTHING;

INSERT INTO resident_projection (resident_id, full_name, email, phone, age, gender, role, status) VALUES
  (101, 'Nguyễn Văn An', 'an.nguyen@example.com', '0901000001', 35, 'MALE',   'RESIDENT', 'THUONGTRU'),
  (102, 'Trần Thị Bình', 'binh.tran@example.com', '0901000002', 29, 'FEMALE', 'RESIDENT', 'THUONGTRU'),
  (103, 'Lê Văn Cường',  'cuong.le@example.com',  '0901000003', 41, 'MALE',   'RESIDENT', 'TAMTRU')
ON CONFLICT (resident_id) DO NOTHING;

INSERT INTO apartment_occupancies (apartment_id, resident_id, status, billing_status, start_date) VALUES
  (2, 101, 'ACTIVE', 'DONE', '2026-01-15'),
  (3, 102, 'ACTIVE', 'DONE', '2026-02-01'),
  (3, 103, 'ACTIVE', 'DONE', '2026-03-10')
ON CONFLICT DO NOTHING;

SELECT setval(pg_get_serial_sequence('apartments', 'id'),            GREATEST((SELECT COALESCE(MAX(id), 1) FROM apartments), 1), true);
SELECT setval(pg_get_serial_sequence('apartment_occupancies', 'id'), GREATEST((SELECT COALESCE(MAX(id), 1) FROM apartment_occupancies), 1), true);

COMMIT;

-- ============================================================================
-- PHẦN 3: Database qlnt_billing
-- ============================================================================
\c qlnt_billing

BEGIN;

INSERT INTO apartment_fee_units (
  id,
  apartment_price_per_m2,
  service_fee_per_m2,
  motorbike_parking_fee_by_month,
  motorbike_parking_fee_by_hour,
  car_parking_fee_by_month,
  car_parking_fee_by_hour,
  water_fee_per_m3,
  electricity_fee_per_kwh
) VALUES (1, 300000, 15000, 100000, 5000, 1500000, 15000, 15000, 3500)
ON CONFLICT (id) DO NOTHING;

INSERT INTO bills (
  id, apartment_number, apartment_id, bill_type, amount, due_date, description,
  status, created_at, qr_code_url, transaction_id, last_check_time,
  payment_error, payment_reference_code, invoice_id
) VALUES
  (1, 'A0002', 2, 'FIXED_COST',   1500000.00, '2026-12-25', 'Phí thuê căn hộ A0002 tháng 12',   'UNPAID', '2026-12-01 08:00:00+07', 'https://qr.randompay.vn/', NULL, NULL, NULL, 'RF120261201080000', NULL),
  (2, 'A0002', 2, 'SERVICE_COST',  300000.00, '2026-12-25', 'Phí dịch vụ căn hộ A0002 tháng 12', 'UNPAID', '2026-12-01 08:05:00+07', 'https://qr.randompay.vn/', NULL, NULL, NULL, 'RF220261201080500', NULL),
  (3, 'A0002', 2, 'SERVICE_COST',   75000.00, '2026-11-30', 'Phí dịch vụ tháng 11',              'PAID',   '2026-11-20 09:00:00+07', 'https://qr.randompay.vn/', 'TX-LEGACY-3', '2026-11-25 10:30:00+07', NULL, 'RF320261120090000', NULL),
  (4, 'A0003', 3, 'ELECTRICITY',   123456.50, '2026-12-25', 'Tiền điện tháng 12 căn A0003',      'UNPAID', '2026-12-02 10:00:00+07', 'https://qr.randompay.vn/', NULL, NULL, NULL, 'RF420261202100000', NULL),
  (5, 'A0003', 3, 'WATER',          45000.00, '2026-12-25', 'Tiền nước tháng 12 căn A0003',      'UNPAID', '2026-12-02 11:00:00+07', 'https://qr.randompay.vn/', NULL, NULL, NULL, 'RF520261202110000', NULL),
  (6, 'A0003', 3, 'CONTRIBUTION',  200000.00, NULL,         'Đóng góp quỹ cộng đồng',            'UNPAID', '2026-12-05 12:00:00+07', 'https://qr.randompay.vn/', NULL, NULL, NULL, 'RF620261205120000', NULL)
ON CONFLICT (id) DO NOTHING;

INSERT INTO payments (id, bill_id, provider, provider_transaction_id, amount, status, paid_at, confirmed_by) VALUES
  (1, 3, 'MANUAL', 'TX-LEGACY-3', 75000.00, 'SUCCEEDED', '2026-11-25 10:30:00+07', 'admin')
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('bills', 'id'),    GREATEST((SELECT COALESCE(MAX(id), 1) FROM bills), 1), true);
SELECT setval(pg_get_serial_sequence('payments', 'id'), GREATEST((SELECT COALESCE(MAX(id), 1) FROM payments), 1), true);

COMMIT;

-- ============================================================================
-- PHẦN 4: Database qlnt_notification
-- ============================================================================
\c qlnt_notification

BEGIN;

INSERT INTO notifications (id, resident_id, message, link_header, link_api, is_read) VALUES
  (1, 101, 'Chào mừng Nguyễn Văn An đến căn hộ A0002.',       'Thông tin căn hộ', '/user/profile-user', false),
  (2, 102, 'Hóa đơn điện/nước tháng 12 căn A0003 đã được tạo.', 'Thanh toán hóa đơn', '/user/payment',   false),
  (3, 103, 'Thông báo bảo trì thang máy tòa nhà cuối tuần này.', NULL,              NULL,                 true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO manual_notifications (id, message, resident_ids) VALUES
  (1, 'Thông báo bảo trì thang máy tòa nhà cuối tuần này.', '[101, 102, 103]'::jsonb)
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('notifications', 'id'),        GREATEST((SELECT COALESCE(MAX(id), 1) FROM notifications), 1), true);
SELECT setval(pg_get_serial_sequence('manual_notifications', 'id'), GREATEST((SELECT COALESCE(MAX(id), 1) FROM manual_notifications), 1), true);

COMMIT;
