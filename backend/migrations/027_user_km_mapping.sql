-- Migration 027: User KM Mapping table.
-- Assigns max KM allocation and price per KM per employee.
-- Safe to run multiple times — uses IF NOT EXISTS.

CREATE TABLE IF NOT EXISTS user_km_mapping (
  id                SERIAL      PRIMARY KEY,
  user_id           INTEGER     NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role_id           INTEGER     NOT NULL REFERENCES roles(id),
  max_km_allocated  NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
  price_per_km      NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
  created_at        TIMESTAMP   NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMP   NOT NULL DEFAULT NOW(),
  UNIQUE(user_id)
);

CREATE INDEX IF NOT EXISTS idx_user_km_mapping_user_id ON user_km_mapping(user_id);
CREATE INDEX IF NOT EXISTS idx_user_km_mapping_role_id ON user_km_mapping(role_id);
