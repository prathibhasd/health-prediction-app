-- Migration 022: Create tp_expenses and tp_expense_documents tables.
-- Stores flat per-tour-plan expense claims submitted by field agents/RBEs.
-- Safe to run multiple times — all statements use IF NOT EXISTS.

CREATE TABLE IF NOT EXISTS tp_expenses (
  id                 SERIAL       PRIMARY KEY,
  tour_plan_id       INTEGER      REFERENCES tour_plans(id)      ON DELETE SET NULL,
  dcr_submission_id  INTEGER      REFERENCES dcr_submissions(id) ON DELETE SET NULL,
  user_id            INTEGER      NOT NULL REFERENCES users(id)  ON DELETE CASCADE,
  expense_date       DATE         NOT NULL,
  description        TEXT,
  food               NUMERIC(10,2) NOT NULL DEFAULT 0,
  convention         NUMERIC(10,2) NOT NULL DEFAULT 0,
  tel_fax            NUMERIC(10,2) NOT NULL DEFAULT 0,
  lodging            NUMERIC(10,2) NOT NULL DEFAULT 0,
  sundry             NUMERIC(10,2) NOT NULL DEFAULT 0,
  total_price        NUMERIC(10,2) GENERATED ALWAYS AS
                       (food + convention + tel_fax + lodging + sundry) STORED,
  remarks            TEXT,
  bill_available     BOOLEAN      NOT NULL DEFAULT FALSE,
  status             VARCHAR(20)  NOT NULL DEFAULT 'pending'
                       CHECK (status IN ('pending', 'approved', 'rejected')),
  approved_by        INTEGER      REFERENCES users(id) ON DELETE SET NULL,
  approved_at        TIMESTAMPTZ,
  rejection_remarks  TEXT,
  created_at         TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at         TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tp_expense_documents (
  id               SERIAL      PRIMARY KEY,
  tp_expense_id    INTEGER     NOT NULL REFERENCES tp_expenses(id) ON DELETE CASCADE,
  attachment_type  INTEGER     NOT NULL DEFAULT 1,
  attachment_url   TEXT        NOT NULL,
  file_name        TEXT,
  uploaded_by      INTEGER     REFERENCES users(id) ON DELETE SET NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_tp_expenses_user_id      ON tp_expenses (user_id);
CREATE INDEX IF NOT EXISTS idx_tp_expenses_tour_plan_id ON tp_expenses (tour_plan_id);
CREATE INDEX IF NOT EXISTS idx_tp_expenses_expense_date ON tp_expenses (expense_date);
CREATE INDEX IF NOT EXISTS idx_tp_expenses_status       ON tp_expenses (status);
CREATE INDEX IF NOT EXISTS idx_tp_exp_docs_expense_id   ON tp_expense_documents (tp_expense_id);
