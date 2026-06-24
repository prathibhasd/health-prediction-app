-- Migration 024: Create entity_feature_settings table.
-- Stores per-role configuration for KM limits and location tracking.
-- Safe to run multiple times — all statements use IF NOT EXISTS.

CREATE TABLE IF NOT EXISTS entity_feature_settings (
  id                    SERIAL       PRIMARY KEY,
  role_id               INTEGER      NOT NULL UNIQUE,
  kms_collection_limit  NUMERIC(10,2) NOT NULL DEFAULT 2.00,
  kms_sourcing_limit    NUMERIC(10,2) NOT NULL DEFAULT 10.00,
  location_enabled      BOOLEAN      NOT NULL DEFAULT TRUE,
  created_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_entity_feature_settings_role_id
  ON entity_feature_settings (role_id);

-- Seed default settings for Company Admin (role_id = 2)
INSERT INTO entity_feature_settings (role_id, kms_collection_limit, kms_sourcing_limit, location_enabled)
VALUES (2, 2.00, 10.00, TRUE)
ON CONFLICT (role_id) DO NOTHING;
