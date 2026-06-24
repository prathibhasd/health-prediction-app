-- Migration 020: backfill tour_plan_id on existing dcr_submissions
-- that were created before the DCR submit route was updated to save it.

UPDATE dcr_submissions ds
SET    tour_plan_id = cr.tour_plan_id
FROM  (
  SELECT DISTINCT ON (user_id, report_date)
         user_id, report_date, tour_plan_id
  FROM   collection_reports
  WHERE  tour_plan_id IS NOT NULL
  ORDER  BY user_id, report_date, id
) cr
WHERE  ds.agent_id  = cr.user_id
  AND  ds.visit_date = cr.report_date
  AND  ds.tour_plan_id IS NULL;
