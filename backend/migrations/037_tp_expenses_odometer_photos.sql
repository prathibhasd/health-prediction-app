-- Migration 037: Add odometer photos support to tp_expenses
-- Stores odometer photos (start and end) for fuel claim tracking

ALTER TABLE IF EXISTS tp_expenses
  ADD COLUMN IF NOT EXISTS fuel_claim_enabled BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS odometer_start_photo_url TEXT,
  ADD COLUMN IF NOT EXISTS odometer_end_photo_url TEXT;

-- Create indexes for faster queries
CREATE INDEX IF NOT EXISTS idx_tp_expenses_fuel_claim
  ON tp_expenses(fuel_claim_enabled);

-- Add a constraint to ensure both photos are provided if fuel claim is enabled
ALTER TABLE IF EXISTS tp_expenses
  ADD CONSTRAINT chk_fuel_claim_photos
    CHECK (
      fuel_claim_enabled = FALSE 
      OR (odometer_start_photo_url IS NOT NULL AND odometer_end_photo_url IS NOT NULL)
    );
