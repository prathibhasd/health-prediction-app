-- Migration 023: Create non_field_work table.
-- Stores non-field work records submitted by agents (office work, training,
-- meetings, admin work, etc.) on days they are not visiting blood banks.
-- Safe to run multiple times — all statements use IF NOT EXISTS.

CREATE TABLE IF NOT EXISTS non_field_work (
  id          SERIAL       PRIMARY KEY,
  user_id     INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  work_date   DATE         NOT NULL,
  work_type   VARCHAR(80)  NOT NULL DEFAULT 'Office Work',
  description TEXT,
  remarks     TEXT,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_non_field_work_user_id   ON non_field_work (user_id);
CREATE INDEX IF NOT EXISTS idx_non_field_work_work_date ON non_field_work (work_date);
