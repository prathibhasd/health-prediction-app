-- ============================================================
-- Migration 031 — COO Approval Infrastructure
-- • late_submission_requests table
-- • coo_remarks column on air_travel_requests
-- • dismissed_flags JSONB on tp_expenses + team_engagement_pre_approvals
-- ============================================================

-- Late submission requests: agent asks COO to unlock a past month
CREATE TABLE IF NOT EXISTS late_submission_requests (
  id               SERIAL PRIMARY KEY,
  employee_id      INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  company_id       INTEGER REFERENCES entities(id),
  month            VARCHAR(7)  NOT NULL,   -- 'YYYY-MM'
  reason           TEXT        NOT NULL,
  status           VARCHAR(20) NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending','approved','rejected')),
  approved_by      INTEGER REFERENCES users(id),
  approved_at      TIMESTAMPTZ,
  rejection_reason TEXT,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (employee_id, month)              -- one request per employee per month
);

CREATE INDEX IF NOT EXISTS idx_late_sub_status
  ON late_submission_requests(status);

-- Store dismissed flag reasons on air_travel_requests
ALTER TABLE air_travel_requests
  ADD COLUMN IF NOT EXISTS coo_remarks       TEXT,
  ADD COLUMN IF NOT EXISTS dismissed_flags   JSONB;

-- Store dismissed flag reasons on team_engagement_pre_approvals
ALTER TABLE team_engagement_pre_approvals
  ADD COLUMN IF NOT EXISTS dismissed_flags   JSONB;

-- Store dismissed flag reasons on tp_expenses (also used for Sunday travel)
-- metadata JSONB already exists — dismissed_flags stored inside it

-- Store dismissed flag reasons on late_submission_requests
ALTER TABLE late_submission_requests
  ADD COLUMN IF NOT EXISTS dismissed_flags   JSONB;
