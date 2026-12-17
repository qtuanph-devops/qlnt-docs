-- Schema cho Notification service (chạy trên database: qlnt_notification).
-- Tổng hợp từ:
--   - services/notification/migrations/000001_init.up.sql
--   - services/notification/migrations/000002_dead_letters.up.sql

CREATE TABLE notifications (
  id BIGSERIAL PRIMARY KEY,
  resident_id BIGINT NOT NULL,
  message TEXT NOT NULL,
  link_header TEXT,
  link_api TEXT,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  source_event_id TEXT
);

CREATE UNIQUE INDEX uq_notifications_source_event_id
  ON notifications(source_event_id)
  WHERE source_event_id IS NOT NULL;

CREATE INDEX idx_notifications_resident_created
  ON notifications(resident_id, created_at DESC, id DESC);

CREATE INDEX idx_notifications_resident_unread
  ON notifications(resident_id)
  WHERE is_read = false;

CREATE TABLE manual_notifications (
  id BIGSERIAL PRIMARY KEY,
  message TEXT NOT NULL,
  resident_ids JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_manual_notifications_created_at
  ON manual_notifications(created_at DESC, id DESC);

CREATE TABLE notification_batches (
  admin_username TEXT PRIMARY KEY,
  user_ids JSONB NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX idx_notification_batches_expires_at
  ON notification_batches(expires_at);

CREATE TABLE notification_dead_letters (
  id BIGSERIAL PRIMARY KEY,
  event_id BIGINT NOT NULL,
  payload JSONB NOT NULL,
  last_error TEXT NOT NULL,
  attempts INTEGER NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX uq_notification_dead_letters_event_id
  ON notification_dead_letters(event_id);

CREATE INDEX idx_notification_dead_letters_created_at
  ON notification_dead_letters(created_at DESC, id DESC);
