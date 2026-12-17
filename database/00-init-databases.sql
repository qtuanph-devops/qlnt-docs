-- Tạo 4 PostgreSQL role và 4 database riêng cho các Go microservices.
-- Chạy file này bằng tài khoản superuser (ví dụ `postgres`) trên PostgreSQL 17.
-- Thay đổi toàn bộ mật khẩu placeholder trước khi chạy trên staging/production.

CREATE ROLE qlnt_identity LOGIN PASSWORD 'CHANGE_ME_IDENTITY_PASSWORD';
CREATE ROLE qlnt_property LOGIN PASSWORD 'CHANGE_ME_PROPERTY_PASSWORD';
CREATE ROLE qlnt_billing LOGIN PASSWORD 'CHANGE_ME_BILLING_PASSWORD';
CREATE ROLE qlnt_notification LOGIN PASSWORD 'CHANGE_ME_NOTIFICATION_PASSWORD';

CREATE DATABASE qlnt_identity OWNER qlnt_identity ENCODING 'UTF8' TEMPLATE template0;
CREATE DATABASE qlnt_property OWNER qlnt_property ENCODING 'UTF8' TEMPLATE template0;
CREATE DATABASE qlnt_billing OWNER qlnt_billing ENCODING 'UTF8' TEMPLATE template0;
CREATE DATABASE qlnt_notification OWNER qlnt_notification ENCODING 'UTF8' TEMPLATE template0;
