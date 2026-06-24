-- Migration 038: Add unique constraint for DCR travel expenses
-- Allows one travel expense record per DCR submission per user

-- Create partial unique index to allow only one travel expense per DCR
-- Uses partial index to handle NULL values properly
CREATE UNIQUE INDEX IF NOT EXISTS uq_tp_expenses_user_dcr_date
  ON tp_expenses (user_id, dcr_submission_id, expense_date)
  WHERE dcr_submission_id IS NOT NULL AND expense_date IS NOT NULL;

-- Index for faster lookups of travel expenses by DCR
CREATE INDEX IF NOT EXISTS idx_tp_expenses_dcr_submission_id
  ON tp_expenses (dcr_submission_id) WHERE dcr_submission_id IS NOT NULL;

-- Ensure tp_expenses accepts NULL travel_mode
ALTER TABLE IF EXISTS tp_expenses
  DROP CONSTRAINT IF EXISTS chk_travel_mode,
  ADD CONSTRAINT chk_travel_mode CHECK (
    travel_mode IS NULL OR 
    travel_mode IN ('public', 'private', 'personal_vehicle', 'bike', 'bus', 'train', 'flight')
  );

SELECT 'Migration 038 applied OK' AS result;
