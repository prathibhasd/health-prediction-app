-- Migration 047: Prevent duplicate reports for the same tour plan on the same day.
-- This ensures that multiple saves for the same visit don't inflate the visit count.

-- 1. Clean up existing duplicates in collection_reports (keep only the most recent updated_at)
DELETE FROM collection_reports cr
USING (
  SELECT id,
         ROW_NUMBER() OVER (PARTITION BY user_id, report_date, tour_plan_id ORDER BY updated_at DESC, id DESC) as rn
  FROM collection_reports
  WHERE tour_plan_id IS NOT NULL
) sub
WHERE cr.id = sub.id AND sub.rn > 1;

-- 2. Add unique constraint to collection_reports
-- This will cause INSERT ... ON CONFLICT to work for tour-plan-linked reports.
ALTER TABLE collection_reports
  ADD CONSTRAINT uq_collection_report_plan UNIQUE (user_id, report_date, tour_plan_id);

-- 3. Update dcr_visits snapshots for already submitted DCRs (clean up duplicates there too)
DELETE FROM dcr_visits dv
USING (
  SELECT id,
         ROW_NUMBER() OVER (PARTITION BY dcr_submission_id, tour_plan_id ORDER BY id DESC) as rn
  FROM dcr_visits
  WHERE tour_plan_id IS NOT NULL
) sub
WHERE dv.id = sub.id AND sub.rn > 1;

-- 4. Re-calculate total_visits in dcr_submissions for consistency
UPDATE dcr_submissions ds
SET total_visits = (
  SELECT COUNT(*)
  FROM dcr_visits dv
  WHERE dv.dcr_submission_id = ds.id
);
