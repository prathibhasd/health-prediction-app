-- Migration 026: Add zone + tour_plan_verified to tp_expenses.
-- Also fixes the status CHECK constraint to include statuses used in practice.

-- ── New columns ───────────────────────────────────────────────────────────────

ALTER TABLE tp_expenses
  ADD COLUMN IF NOT EXISTS zone               VARCHAR(20) DEFAULT 'hq',
  ADD COLUMN IF NOT EXISTS tour_plan_verified BOOLEAN     NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS allowance_amount   NUMERIC(10,2) NOT NULL DEFAULT 0;

-- ── Fix status CHECK constraint ───────────────────────────────────────────────
-- Drop the old constraint (name comes from PostgreSQL default naming).

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.table_constraints
     WHERE table_name = 'tp_expenses'
       AND constraint_name = 'tp_expenses_status_check'
  ) THEN
    ALTER TABLE tp_expenses DROP CONSTRAINT tp_expenses_status_check;
  END IF;
END $$;

ALTER TABLE tp_expenses
  ADD CONSTRAINT tp_expenses_status_check
    CHECK (status IN (
      'pending', 'approved', 'rejected',
      'processed', 'sunday_pending'
    ));

-- ── Index ──────────────────────────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_tp_expenses_zone ON tp_expenses (zone);
