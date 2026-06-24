-- Migration 018: unique constraint so ON CONFLICT upsert works when
-- bridging daily_visit_reports → dcr_submissions on DCR submit.
ALTER TABLE dcr_submissions
  ADD CONSTRAINT uq_dcr_agent_date UNIQUE (agent_id, submission_date);
