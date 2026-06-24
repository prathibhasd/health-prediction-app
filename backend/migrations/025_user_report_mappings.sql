-- Migration 025: Create user_report_mappings table.
-- Stores manager→employee reporting relationships per entity.
-- Safe to run multiple times — all statements use IF NOT EXISTS.

CREATE TABLE IF NOT EXISTS user_report_mappings (
  id               SERIAL      PRIMARY KEY,
  entity_id        INTEGER     REFERENCES entities(id) ON DELETE SET NULL,
  manager_role_id  INTEGER     NOT NULL REFERENCES roles(id),
  manager_user_id  INTEGER     NOT NULL REFERENCES users(id),
  employee_role_id INTEGER     NOT NULL REFERENCES roles(id),
  employee_user_id INTEGER     NOT NULL REFERENCES users(id),
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_urm_manager_user  ON user_report_mappings (manager_user_id);
CREATE INDEX IF NOT EXISTS idx_urm_employee_user ON user_report_mappings (employee_user_id);
CREATE INDEX IF NOT EXISTS idx_urm_entity        ON user_report_mappings (entity_id);
