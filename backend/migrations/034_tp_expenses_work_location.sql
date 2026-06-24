-- Migration 034: Add work location type and KM tracking to tp_expenses
-- Supports HQ Allowance, Ex-HQ Allowance, and Outstation Allowance workflows

ALTER TABLE IF EXISTS tp_expenses
  ADD COLUMN IF NOT EXISTS work_location_type VARCHAR(30)
    CHECK (work_location_type IN ('hq_allowance', 'ex_hq_allowance', 'outstation_allowance')),
  ADD COLUMN IF NOT EXISTS km_travelled NUMERIC(8,2);

-- Add indexes for filtering by work location type
CREATE INDEX IF NOT EXISTS idx_tp_expenses_work_location_type
  ON tp_expenses(work_location_type);

CREATE INDEX IF NOT EXISTS idx_tp_expenses_km_travelled
  ON tp_expenses(km_travelled);

-- Add check constraint to ensure KM matches work location type
ALTER TABLE IF EXISTS tp_expenses
  ADD CONSTRAINT chk_km_matches_location
    CHECK (
      work_location_type IS NULL OR
      (work_location_type = 'hq_allowance' AND km_travelled BETWEEN 0 AND 50) OR
      (work_location_type = 'ex_hq_allowance' AND km_travelled > 50 AND km_travelled <= 150) OR
      (work_location_type = 'outstation_allowance' AND km_travelled > 150)
    );
