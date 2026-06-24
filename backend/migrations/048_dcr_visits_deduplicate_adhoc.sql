-- Migration 048: Deduplicate dcr_visits even when tour_plan_id is NULL.
-- This handles ad-hoc visits that were saved multiple times.

-- 1. Deduplicate dcr_visits for ad-hoc visits (based on facility_name/blood_bank_id)
DELETE FROM dcr_visits dv
USING (
  SELECT id,
         ROW_NUMBER() OVER (
           PARTITION BY dcr_submission_id, 
                        COALESCE(tour_plan_id, 0), 
                        COALESCE(blood_bank_id, 0), 
                        COALESCE(facility_name, '')
           ORDER BY id DESC
         ) as rn
  FROM dcr_visits
) sub
WHERE dv.id = sub.id AND sub.rn > 1;

-- 2. Re-calculate total_visits in dcr_submissions
UPDATE dcr_submissions ds
SET total_visits = (
  SELECT COUNT(*)
  FROM dcr_visits dv
  WHERE dv.dcr_submission_id = ds.id
);
