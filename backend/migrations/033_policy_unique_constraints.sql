-- Migration 033: Add missing UNIQUE constraints for policy tables
-- Allows ON CONFLICT DO UPDATE to work properly in policy configuration updates

-- Add UNIQUE constraint on company_profile (one profile per policy version)
ALTER TABLE IF EXISTS company_profile
  ADD CONSTRAINT uq_company_profile_policy_version
    UNIQUE (policy_version_id);

-- Add UNIQUE constraints for other policy tables that use ON CONFLICT
ALTER TABLE IF EXISTS travel_zones
  ADD CONSTRAINT uq_travel_zones_policy_code
    UNIQUE (policy_version_id, zone_code);

ALTER TABLE IF EXISTS city_classification
  ADD CONSTRAINT uq_city_classification_policy_city
    UNIQUE (policy_version_id, city_id);

-- Create indexes for policy lookup performance
CREATE INDEX IF NOT EXISTS idx_company_profile_policy
  ON company_profile(policy_version_id);

CREATE INDEX IF NOT EXISTS idx_travel_zones_policy
  ON travel_zones(policy_version_id);

CREATE INDEX IF NOT EXISTS idx_city_classification_policy
  ON city_classification(policy_version_id);

CREATE INDEX IF NOT EXISTS idx_allowance_rules_policy
  ON allowance_rules(policy_version_id);

CREATE INDEX IF NOT EXISTS idx_lodging_rules_policy
  ON lodging_rules(policy_version_id);

CREATE INDEX IF NOT EXISTS idx_boarding_rules_policy
  ON boarding_rules(policy_version_id);

CREATE INDEX IF NOT EXISTS idx_transport_rules_policy
  ON transport_rules(policy_version_id);
