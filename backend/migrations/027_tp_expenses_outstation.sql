-- Migration 027: Outstation expense fields for tp_expenses
-- Adds multi-day trip columns, flat-rate flag, and JSON metadata blob.

ALTER TABLE tp_expenses
  ADD COLUMN IF NOT EXISTS use_flat_rate      BOOLEAN   DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS start_date         DATE,
  ADD COLUMN IF NOT EXISTS end_date           DATE,
  ADD COLUMN IF NOT EXISTS destination_city   VARCHAR(100),
  ADD COLUMN IF NOT EXISTS city_id            INTEGER   REFERENCES cities(id),
  ADD COLUMN IF NOT EXISTS city_classification VARCHAR(20),
  ADD COLUMN IF NOT EXISTS travel_mode        VARCHAR(40),
  ADD COLUMN IF NOT EXISTS travel_ticket_url  TEXT,
  ADD COLUMN IF NOT EXISTS metadata           JSONB;

-- Backfill start_date = expense_date for existing rows
UPDATE tp_expenses SET start_date = expense_date WHERE start_date IS NULL;

SELECT 'Migration 027 applied OK' AS result;
