-- ============================================================
-- Migration 025 — T&E Policy Configuration Engine
-- Tables: policy_versions, company_profile, designation_master,
--         travel_zones, city_classification, allowance_rules,
--         lodging_rules, boarding_rules, transport_rules,
--         approval_workflows, expense_types, submission_rules,
--         policy_exceptions_log
-- ============================================================

-- ── policy_versions ───────────────────────────────────────────────────────────
-- Top-level versioned policy document per company.
-- Once status = 'active', the row is immutable — edits create a new draft.
CREATE TABLE IF NOT EXISTS policy_versions (
  id               SERIAL PRIMARY KEY,
  company_id       INTEGER NOT NULL REFERENCES entities(id) ON DELETE CASCADE,
  version_number   INTEGER NOT NULL DEFAULT 1,
  status           VARCHAR(20) NOT NULL DEFAULT 'draft'
                     CHECK (status IN ('draft','active','archived')),
  policy_name      VARCHAR(200) NOT NULL DEFAULT 'Default T&E Policy',
  description      TEXT,
  effective_from   DATE,
  effective_to     DATE,
  created_by       INTEGER REFERENCES users(id),
  activated_by     INTEGER REFERENCES users(id),
  activated_at     TIMESTAMPTZ,
  archived_by      INTEGER REFERENCES users(id),
  archived_at      TIMESTAMPTZ,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (company_id, version_number)
);

CREATE INDEX IF NOT EXISTS idx_policy_versions_company_status
  ON policy_versions(company_id, status);

-- ── company_profile ───────────────────────────────────────────────────────────
-- Company-wide T&E policy settings tied to a policy version.
CREATE TABLE IF NOT EXISTS company_profile (
  id                       SERIAL PRIMARY KEY,
  policy_version_id        INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id               INTEGER NOT NULL REFERENCES entities(id),
  currency                 VARCHAR(10)  NOT NULL DEFAULT 'INR',
  fiscal_year_start_month  INTEGER      NOT NULL DEFAULT 4
                             CHECK (fiscal_year_start_month BETWEEN 1 AND 12),
  advance_request_allowed  BOOLEAN      NOT NULL DEFAULT TRUE,
  receipt_required_above   NUMERIC(12,2) NOT NULL DEFAULT 500.00,
  max_claim_period_days    INTEGER      NOT NULL DEFAULT 30,
  auto_approve_below       NUMERIC(12,2) NOT NULL DEFAULT 0.00,
  notes                    TEXT,
  created_at               TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at               TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── designation_master ────────────────────────────────────────────────────────
-- Job grades / titles entitlements are mapped against.
CREATE TABLE IF NOT EXISTS designation_master (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  code              VARCHAR(50)  NOT NULL,
  name              VARCHAR(200) NOT NULL,
  grade_level       INTEGER      NOT NULL DEFAULT 1,
  is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── travel_zones ─────────────────────────────────────────────────────────────
-- Geographic groupings (North / South / East / West / etc.)
CREATE TABLE IF NOT EXISTS travel_zones (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  zone_code         VARCHAR(50)  NOT NULL,
  zone_name         VARCHAR(200) NOT NULL,
  states            TEXT[]       NOT NULL DEFAULT '{}',
  is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── city_classification ───────────────────────────────────────────────────────
-- Maps cities to Metro / Tier-1 / Tier-2 / Tier-3 / Special
CREATE TABLE IF NOT EXISTS city_classification (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  city_id           INTEGER REFERENCES cities(id),
  city_name         VARCHAR(200) NOT NULL,
  classification    VARCHAR(20)  NOT NULL DEFAULT 'tier2'
                      CHECK (classification IN ('metro','tier1','tier2','tier3','special')),
  zone_id           INTEGER REFERENCES travel_zones(id),
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── allowance_rules ───────────────────────────────────────────────────────────
-- Daily allowance per designation × zone or city classification.
CREATE TABLE IF NOT EXISTS allowance_rules (
  id                  SERIAL PRIMARY KEY,
  policy_version_id   INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id          INTEGER NOT NULL REFERENCES entities(id),
  designation_id      INTEGER NOT NULL REFERENCES designation_master(id),
  zone_id             INTEGER REFERENCES travel_zones(id),
  city_class          VARCHAR(20) CHECK (city_class IN ('metro','tier1','tier2','tier3','special')),
  da_per_day          NUMERIC(12,2) NOT NULL DEFAULT 0.00,
  da_half_day         NUMERIC(12,2) NOT NULL DEFAULT 0.00,
  incidental_per_day  NUMERIC(12,2) NOT NULL DEFAULT 0.00,
  is_active           BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at          TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at          TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── lodging_rules ─────────────────────────────────────────────────────────────
-- Hotel/accommodation per-night limits per designation × city class.
CREATE TABLE IF NOT EXISTS lodging_rules (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  designation_id    INTEGER NOT NULL REFERENCES designation_master(id),
  city_class        VARCHAR(20)  NOT NULL DEFAULT 'tier2'
                      CHECK (city_class IN ('metro','tier1','tier2','tier3','special')),
  max_per_night     NUMERIC(12,2) NOT NULL DEFAULT 0.00,
  receipt_required  BOOLEAN      NOT NULL DEFAULT TRUE,
  gst_claimable     BOOLEAN      NOT NULL DEFAULT TRUE,
  notes             TEXT,
  is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── boarding_rules ────────────────────────────────────────────────────────────
-- Meal / food allowances per designation.
CREATE TABLE IF NOT EXISTS boarding_rules (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  designation_id    INTEGER NOT NULL REFERENCES designation_master(id),
  meal_type         VARCHAR(20) NOT NULL
                      CHECK (meal_type IN ('breakfast','lunch','dinner','all_meals')),
  max_amount        NUMERIC(12,2) NOT NULL DEFAULT 0.00,
  receipt_required  BOOLEAN      NOT NULL DEFAULT FALSE,
  is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── transport_rules ───────────────────────────────────────────────────────────
-- Transport modes, rates per km, class entitlements.
CREATE TABLE IF NOT EXISTS transport_rules (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  designation_id    INTEGER NOT NULL REFERENCES designation_master(id),
  transport_mode    VARCHAR(50)  NOT NULL
                      CHECK (transport_mode IN ('own_vehicle','public','cab','train','flight','auto','other')),
  rate_per_km       NUMERIC(8,4),
  max_per_trip      NUMERIC(12,2),
  entitle_class     VARCHAR(50),
  receipt_required  BOOLEAN      NOT NULL DEFAULT FALSE,
  is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
  notes             TEXT,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── approval_workflows ────────────────────────────────────────────────────────
-- Multi-level approval chains keyed by amount band.
CREATE TABLE IF NOT EXISTS approval_workflows (
  id                  SERIAL PRIMARY KEY,
  policy_version_id   INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id          INTEGER NOT NULL REFERENCES entities(id),
  workflow_name       VARCHAR(200) NOT NULL,
  expense_type_code   VARCHAR(50),
  amount_from         NUMERIC(12,2) NOT NULL DEFAULT 0.00,
  amount_to           NUMERIC(12,2),
  level               INTEGER      NOT NULL DEFAULT 1,
  approver_role_id    INTEGER REFERENCES roles(id),
  auto_approve        BOOLEAN      NOT NULL DEFAULT FALSE,
  escalation_days     INTEGER      NOT NULL DEFAULT 3,
  is_active           BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at          TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at          TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── expense_types ─────────────────────────────────────────────────────────────
-- Custom T&E expense categories tied to this policy version.
CREATE TABLE IF NOT EXISTS expense_types (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  code              VARCHAR(50)  NOT NULL,
  name              VARCHAR(200) NOT NULL,
  description       TEXT,
  gl_code           VARCHAR(50),
  max_per_claim     NUMERIC(12,2),
  max_per_month     NUMERIC(12,2),
  receipt_required  BOOLEAN      NOT NULL DEFAULT TRUE,
  taxable           BOOLEAN      NOT NULL DEFAULT FALSE,
  is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
  sort_order        INTEGER      NOT NULL DEFAULT 0,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── submission_rules ──────────────────────────────────────────────────────────
-- Claim deadlines, advance settlement windows, monthly cut-offs.
CREATE TABLE IF NOT EXISTS submission_rules (
  id                SERIAL PRIMARY KEY,
  policy_version_id INTEGER NOT NULL REFERENCES policy_versions(id) ON DELETE CASCADE,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  rule_type         VARCHAR(50) NOT NULL
                      CHECK (rule_type IN ('claim_deadline','advance_settlement',
                                           'monthly_cutoff','amendment_period')),
  days_limit        INTEGER      NOT NULL DEFAULT 30,
  reference_event   VARCHAR(100),
  grace_days        INTEGER      NOT NULL DEFAULT 0,
  penalty_type      VARCHAR(50)
                      CHECK (penalty_type IN ('reject','flag','notify','none')),
  description       TEXT,
  is_active         BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ── policy_exceptions_log ─────────────────────────────────────────────────────
-- Full, append-only audit trail for every config change.
CREATE TABLE IF NOT EXISTS policy_exceptions_log (
  id                SERIAL PRIMARY KEY,
  company_id        INTEGER NOT NULL REFERENCES entities(id),
  policy_version_id INTEGER REFERENCES policy_versions(id),
  table_name        VARCHAR(100) NOT NULL,
  record_id         INTEGER,
  action            VARCHAR(30)  NOT NULL
                      CHECK (action IN ('INSERT','UPDATE','DELETE',
                                        'ACTIVATE','ARCHIVE','EXCEPTION_GRANT')),
  field_name        VARCHAR(100),
  old_value         TEXT,
  new_value         TEXT,
  changed_by        INTEGER REFERENCES users(id),
  changed_at        TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  ip_address        INET,
  reason            TEXT,
  metadata          JSONB
);

CREATE INDEX IF NOT EXISTS idx_policy_exc_company_at
  ON policy_exceptions_log(company_id, changed_at DESC);

CREATE INDEX IF NOT EXISTS idx_policy_exc_version
  ON policy_exceptions_log(policy_version_id, changed_at DESC);
