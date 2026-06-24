-- Migration 026: Work Location Mapping tables.
-- Adds country_id to states (for country→state filtering).
-- Creates work_location_mappings and mapping_cities tables.
-- Safe to run multiple times — uses IF NOT EXISTS / ADD COLUMN IF NOT EXISTS.

-- Allow states to be associated with a country
ALTER TABLE states ADD COLUMN IF NOT EXISTS country_id INTEGER REFERENCES countries(id) ON DELETE SET NULL;

-- Work Location Mappings (one row per employee)
CREATE TABLE IF NOT EXISTS work_location_mappings (
  id               SERIAL      PRIMARY KEY,
  employee_role_id INTEGER     NOT NULL REFERENCES roles(id),
  employee_id      INTEGER     NOT NULL REFERENCES users(id),
  country_id       INTEGER     REFERENCES countries(id) ON DELETE SET NULL,
  state_id         INTEGER     REFERENCES states(id)   ON DELETE SET NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Many cities per mapping
CREATE TABLE IF NOT EXISTS mapping_cities (
  id         SERIAL  PRIMARY KEY,
  mapping_id INTEGER NOT NULL REFERENCES work_location_mappings(id) ON DELETE CASCADE,
  city_id    INTEGER NOT NULL REFERENCES cities(id) ON DELETE CASCADE,
  UNIQUE (mapping_id, city_id)
);

CREATE INDEX IF NOT EXISTS idx_wlm_employee ON work_location_mappings (employee_id);
CREATE INDEX IF NOT EXISTS idx_wlm_state    ON work_location_mappings (state_id);
CREATE INDEX IF NOT EXISTS idx_mc_mapping   ON mapping_cities (mapping_id);
