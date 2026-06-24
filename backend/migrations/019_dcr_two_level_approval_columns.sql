-- Migration 019: Add two-level approval columns to dcr_submissions.
-- These columns (manager_status, ca_status, visit_date, etc.) are required
-- by the DCR approvals workflow (RBE level-1, CA level-2).
-- Safe to run multiple times — all statements use IF NOT EXISTS.

ALTER TABLE dcr_submissions
  ADD COLUMN IF NOT EXISTS manager_status    VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (manager_status IN ('pending', 'approved', 'rejected')),
  ADD COLUMN IF NOT EXISTS manager_remarks   TEXT,
  ADD COLUMN IF NOT EXISTS manager_status_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS manager_status_at TIMESTAMPTZ;

ALTER TABLE dcr_submissions
  ADD COLUMN IF NOT EXISTS ca_status         VARCHAR(20) NOT NULL DEFAULT 'pending'
    CHECK (ca_status IN ('pending', 'approved', 'rejected')),
  ADD COLUMN IF NOT EXISTS ca_remarks        TEXT,
  ADD COLUMN IF NOT EXISTS ca_status_by      INTEGER REFERENCES users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS ca_status_at      TIMESTAMPTZ;

ALTER TABLE dcr_submissions
  ADD COLUMN IF NOT EXISTS visit_date        DATE;

-- Back-fill visit_date from submission_date for existing rows
UPDATE dcr_submissions
   SET visit_date = submission_date
 WHERE visit_date IS NULL;

-- Sync manager_status with existing overall status for already-approved/rejected rows
UPDATE dcr_submissions
   SET manager_status    = status,
       manager_status_at = reviewed_at,
       manager_status_by = reviewed_by
 WHERE status IN ('approved', 'rejected')
   AND manager_status = 'pending';

CREATE INDEX IF NOT EXISTS idx_dcr_mgr_status_by ON dcr_submissions (manager_status_by);
CREATE INDEX IF NOT EXISTS idx_dcr_ca_status_by  ON dcr_submissions (ca_status_by);
CREATE INDEX IF NOT EXISTS idx_dcr_visit_date     ON dcr_submissions (visit_date);
