-- ============================================================
-- Migration 030 — Multi-City Personal Vehicle Claims
-- Adds 'multi_city' to tp_expenses.zone allowed values.
-- All claim data stored in tp_expenses with zone='multi_city'
-- and structured JSON in the metadata column.
-- ============================================================

-- Widen zone column to accept multi_city
ALTER TABLE tp_expenses
  ALTER COLUMN zone TYPE VARCHAR(30);

-- No zone constraint exists, so no DROP CONSTRAINT needed.

-- Add an index for fast eligibility queries
CREATE INDEX IF NOT EXISTS idx_tp_expenses_zone_user_date
  ON tp_expenses(zone, user_id, start_date);
