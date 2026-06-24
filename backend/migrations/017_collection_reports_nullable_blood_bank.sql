-- Migration 017: Allow collection_reports without a blood_bank_id
-- (sourcing tour plans may have a city only, no blood bank selected)
ALTER TABLE collection_reports ALTER COLUMN blood_bank_id DROP NOT NULL;
