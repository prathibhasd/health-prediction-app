-- ============================================================
-- Migration 029 — Team Engagement Claims
-- Tables: team_engagement_pre_approvals, team_engagement_claims
-- Eligibility: Manager+ roles (1, 2, 3, 18, 19)
-- Quota: 1 pre-approval per employee per calendar quarter
-- ============================================================

CREATE TABLE IF NOT EXISTS team_engagement_pre_approvals (
  id               SERIAL PRIMARY KEY,
  employee_id      INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  company_id       INTEGER REFERENCES entities(id),
  quarter          VARCHAR(10)    NOT NULL,        -- e.g. '2026-Q2'
  engagement_date  DATE           NOT NULL,
  purpose          TEXT           NOT NULL,
  members          TEXT[]         NOT NULL DEFAULT '{}',
  estimated_amount NUMERIC(10,2)  NOT NULL,
  status           VARCHAR(20)    NOT NULL DEFAULT 'pending'
                     CHECK (status IN ('pending','approved','rejected','claimed')),
  engagement_code  VARCHAR(50)    UNIQUE,
  approver_notes   TEXT,
  approved_by      INTEGER REFERENCES users(id),
  approved_at      TIMESTAMPTZ,
  rejected_at      TIMESTAMPTZ,
  rejection_reason TEXT,
  created_at       TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_te_preapproval_employee_quarter
  ON team_engagement_pre_approvals(employee_id, quarter);

CREATE TABLE IF NOT EXISTS team_engagement_claims (
  id                         SERIAL PRIMARY KEY,
  pre_approval_id            INTEGER NOT NULL
                               REFERENCES team_engagement_pre_approvals(id) ON DELETE CASCADE,
  employee_id                INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  engagement_code            VARCHAR(50) NOT NULL,
  bill_url                   TEXT        NOT NULL,
  members_on_bill_confirmed  BOOLEAN     NOT NULL DEFAULT FALSE,
  final_amount               NUMERIC(10,2) NOT NULL,
  status                     VARCHAR(20) NOT NULL DEFAULT 'pending'
                               CHECK (status IN ('pending','approved','rejected')),
  submitted_at               TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at                 TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at                 TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_te_claims_employee
  ON team_engagement_claims(employee_id);
