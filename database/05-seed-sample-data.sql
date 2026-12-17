-- Dữ liệu mẫu (Seed) cho 4 database PostgreSQL của hệ thống QLNT.
--
-- Yêu cầu: Đã chạy 00-init-databases.sql và 01..04 tạo bảng trước khi chạy file này.
-- Idempotent: Có thể chạy lại nhiều lần mà không trùng dữ liệu (ON CONFLICT DO NOTHING).
--
-- Cách chạy nhanh qua psql (psql tự chuyển DB nhờ lệnh \c):
--   psql -h <pg-host> -U postgres -v ON_ERROR_STOP=1 -f 05-seed-sample-data.sql
-- Nếu chạy bằng DBeaver / pgAdmin: tách và chạy từng phần theo đúng database ghi chú ở dưới.
--
-- Tài khoản mẫu (password chung: User@123456):
--   an.nguyen  (căn A0002)
--   binh.tran  (căn A0003)
--   cuong.le   (căn A0003)
-- (Tài khoản admin được identity service tự tạo lần đầu từ biến APP_ADMIN_PASSWORD.)

-- ============================================================================
-- PHẦN 1: Database qlnt_identity
-- ============================================================================
\c qlnt_identity

BEGIN;

INSERT INTO residents (id, full_name, email, phone, age, gender, role, status) VALUES
  (1, 'Nguyễn Văn An',  'an.nguyen@example.com',  '0901000001', 35, 'MALE',   'RESIDENT', 'THUONGTRU'),
  (2, 'Trần Thị Bình',  'binh.tran@example.com',  '0901000002', 29, 'FEMALE', 'RESIDENT', 'THUONGTRU'),
  (3, 'Lê Văn Cường',   'cuong.le@example.com',   '0901000003', 41, 'MALE',   'RESIDENT', 'TAMTRU')
ON CONFLICT (id) DO NOTHING;

-- Hash BCrypt ($2a$10$) của mật khẩu demo: User@123456
INSERT INTO users (id, name, password_hash, role, activation, resident_id, date_created) VALUES
  (1, 'an.nguyen', '$2a$10$iIrfs.91L.Vmz679xup10Ozuf2GZ2gOglqhQjqAhe57TE7ZmYNLm6', 'USER', true, 1, '2026-01-15'),
  (2, 'binh.tran', '$2a$10$iIrfs.91L.Vmz679xup10Ozuf2GZ2gOglqhQjqAhe57TE7ZmYNLm6', 'USER', true, 2, '2026-02-01'),
  (3, 'cuong.le',  '$2a$10$iIrfs.91L.Vmz679xup10Ozuf2GZ2gOglqhQjqAhe57TE7ZmYNLm6', 'USER', true, 3, '2026-03-10')
ON CONFLICT (id) DO NOTHING;

INSERT INTO resident_apartment_numbers (resident_id, apartment_number) VALUES
  (1, 'A0002'),
  (2, 'A0003'),
  (3, 'A0003')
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
INSERT INTO apartments (id, apartment_number, room_number, floor, area, status, type) VALUES
  (1,  'A0001', '101',  1,  28.00, 'VACANT',   'KIOT'),
  (2,  'A0002', '102',  1,  32.50, 'RENT',     'KIOT'),
  (3,  'A0003', '103',  1,  45.00, 'OCCUPIED', 'KIOT'),
  (4,  'A0004', '104',  1,  30.00, 'VACANT',   'KIOT'),
  (5,  'A0005', '105',  1,  35.00, 'VACANT',   'KIOT'),
  (6,  'A0006', '201',  2,  55.00, 'VACANT',   'STANDARD'),
  (7,  'A0007', '202',  2,  60.00, 'VACANT',   'STANDARD'),
  (8,  'A0008', '203',  2,  65.00, 'VACANT',   'STANDARD'),
  (9,  'A0009', '204',  2,  70.00, 'VACANT',   'STANDARD'),
  (10, 'A0010', '205',  2,  75.00, 'VACANT',   'STANDARD'),
  (11, 'A0011', '301',  3,  55.00, 'VACANT',   'STANDARD'),
  (12, 'A0012', '302',  3,  60.00, 'VACANT',   'STANDARD'),
  (13, 'A0013', '303',  3,  65.00, 'VACANT',   'STANDARD'),
  (14, 'A0014', '304',  3,  70.00, 'VACANT',   'STANDARD'),
  (15, 'A0015', '305',  3,  75.00, 'VACANT',   'STANDARD'),
  (16, 'A0016', '401',  4,  55.00, 'VACANT',   'STANDARD'),
  (17, 'A0017', '402',  4,  60.00, 'VACANT',   'STANDARD'),
  (18, 'A0018', '403',  4,  65.00, 'VACANT',   'STANDARD'),
  (19, 'A0019', '404',  4,  70.00, 'VACANT',   'STANDARD'),
  (20, 'A0020', '405',  4,  75.00, 'VACANT',   'STANDARD'),
  (21, 'A0021', '501',  5,  55.00, 'VACANT',   'STANDARD'),
  (22, 'A0022', '502',  5,  60.00, 'VACANT',   'STANDARD'),
  (23, 'A0023', '503',  5,  65.00, 'VACANT',   'STANDARD'),
  (24, 'A0024', '504',  5,  70.00, 'VACANT',   'STANDARD'),
  (25, 'A0025', '505',  5,  75.00, 'VACANT',   'STANDARD'),
  (26, 'A0026', '601',  6,  55.00, 'VACANT',   'STANDARD'),
  (27, 'A0027', '602',  6,  60.00, 'VACANT',   'STANDARD'),
  (28, 'A0028', '603',  6,  65.00, 'VACANT',   'STANDARD'),
  (29, 'A0029', '604',  6,  70.00, 'VACANT',   'STANDARD'),
  (30, 'A0030', '605',  6,  75.00, 'VACANT',   'STANDARD'),
  (31, 'A0031', '701',  7,  55.00, 'VACANT',   'STANDARD'),
  (32, 'A0032', '702',  7,  60.00, 'VACANT',   'STANDARD'),
  (33, 'A0033', '703',  7,  65.00, 'VACANT',   'STANDARD'),
  (34, 'A0034', '704',  7,  70.00, 'VACANT',   'STANDARD'),
  (35, 'A0035', '705',  7,  75.00, 'VACANT',   'STANDARD'),
  (36, 'A0036', '801',  8,  55.00, 'VACANT',   'STANDARD'),
  (37, 'A0037', '802',  8,  60.00, 'VACANT',   'STANDARD'),
  (38, 'A0038', '803',  8,  65.00, 'VACANT',   'STANDARD'),
  (39, 'A0039', '804',  8,  70.00, 'VACANT',   'STANDARD'),
  (40, 'A0040', '805',  8,  75.00, 'VACANT',   'STANDARD'),
  (41, 'A0041', '901',  9,  55.00, 'VACANT',   'STANDARD'),
  (42, 'A0042', '902',  9,  60.00, 'VACANT',   'STANDARD'),
  (43, 'A0043', '903',  9,  65.00, 'VACANT',   'STANDARD'),
  (44, 'A0044', '904',  9,  70.00, 'VACANT',   'STANDARD'),
  (45, 'A0045', '905',  9,  75.00, 'VACANT',   'STANDARD'),
  (46, 'A0046', '1001', 10, 110.00, 'VACANT',  'PENHOUSE'),
  (47, 'A0047', '1002', 10, 115.00, 'VACANT',  'PENHOUSE'),
  (48, 'A0048', '1003', 10, 120.00, 'VACANT',  'PENHOUSE'),
  (49, 'A0049', '1004', 10, 125.00, 'VACANT',  'PENHOUSE'),
  (50, 'A0050', '1005', 10, 130.00, 'VACANT',  'PENHOUSE')
ON CONFLICT (id) DO NOTHING;

INSERT INTO resident_projection (resident_id, full_name, email, phone, age, gender, role, status) VALUES
  (1, 'Nguyễn Văn An', 'an.nguyen@example.com', '0901000001', 35, 'MALE',   'RESIDENT', 'THUONGTRU'),
  (2, 'Trần Thị Bình', 'binh.tran@example.com', '0901000002', 29, 'FEMALE', 'RESIDENT', 'THUONGTRU'),
  (3, 'Lê Văn Cường',  'cuong.le@example.com',  '0901000003', 41, 'MALE',   'RESIDENT', 'TAMTRU')
ON CONFLICT (resident_id) DO NOTHING;

INSERT INTO apartment_occupancies (apartment_id, resident_id, status, billing_status, start_date) VALUES
  (2, 1, 'ACTIVE', 'DONE', '2026-01-15'),
  (3, 2, 'ACTIVE', 'DONE', '2026-02-01'),
  (3, 3, 'ACTIVE', 'DONE', '2026-03-10')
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
  (1, 1, 'Chào mừng Nguyễn Văn An đến căn hộ A0002.',           'Chi tiết căn hộ', '/api/user/apartment-detail?apartmentNumber=A0002', false),
  (2, 2, 'Hóa đơn điện/nước tháng 12 căn A0003 đã được tạo.',     'Hóa đơn',         '/api/user/apartment-detail?apartmentNumber=A0003', false),
  (3, 3, 'Thông báo bảo trì thang máy tòa nhà cuối tuần này.',     NULL,              NULL,                                               true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO manual_notifications (id, message, resident_ids) VALUES
  (1, 'Thông báo bảo trì thang máy tòa nhà cuối tuần này.', '[1, 2, 3]'::jsonb)
ON CONFLICT (id) DO NOTHING;

SELECT setval(pg_get_serial_sequence('notifications', 'id'),        GREATEST((SELECT COALESCE(MAX(id), 1) FROM notifications), 1), true);
SELECT setval(pg_get_serial_sequence('manual_notifications', 'id'), GREATEST((SELECT COALESCE(MAX(id), 1) FROM manual_notifications), 1), true);

COMMIT;
