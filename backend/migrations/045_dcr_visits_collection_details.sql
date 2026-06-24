-- Migration: Add collection details to dcr_visits table
-- Purpose: Store complete collection report details in DCR visits for approval workflow visibility

ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS blood_bank_id INTEGER;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS tour_plan_id INTEGER;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS user_id INTEGER;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS report_date DATE;

-- Collection units
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS whole_blood_units INTEGER DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS platelets_units INTEGER DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS plasma_units INTEGER DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS packed_rbc_units INTEGER DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS total_units INTEGER DEFAULT 0;

-- Invoice/Pricing
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS invoice_price_per_unit NUMERIC(10,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS gst_percent NUMERIC(5,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS total_invoice_price NUMERIC(12,2) DEFAULT 0;

-- Transport & Logistics
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS boxes_count INTEGER DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS transport_mode VARCHAR(50);
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS courier_name VARCHAR(200);
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS warehouse_name VARCHAR(200);
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS collection_time TIME;

-- Donor Activity
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS new_donors_registered INTEGER DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS repeat_donors INTEGER DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS donor_followups INTEGER DEFAULT 0;

-- Sourcing (Plasma)
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS contact_person_sourcing VARCHAR(100);
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS contact_phone_sourcing VARCHAR(20);
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS plasma_price NUMERIC(10,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS sourcing_gst_percent NUMERIC(5,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS litres_collected NUMERIC(10,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS total_plasma_value NUMERIC(12,2) DEFAULT 0;

-- GPS & Additional Info
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS gps_lat NUMERIC(10,7);
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS gps_lng NUMERIC(10,7);
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS remarks TEXT;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS status VARCHAR(20) DEFAULT 'draft';
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

-- Add foreign key references
ALTER TABLE dcr_visits DROP CONSTRAINT IF EXISTS fk_dcr_visits_blood_bank;
ALTER TABLE dcr_visits ADD CONSTRAINT fk_dcr_visits_blood_bank
  FOREIGN KEY (blood_bank_id) REFERENCES blood_banks(id) ON DELETE SET NULL;

ALTER TABLE dcr_visits DROP CONSTRAINT IF EXISTS fk_dcr_visits_tour_plan;
ALTER TABLE dcr_visits ADD CONSTRAINT fk_dcr_visits_tour_plan
  FOREIGN KEY (tour_plan_id) REFERENCES tour_plans(id) ON DELETE SET NULL;

ALTER TABLE dcr_visits DROP CONSTRAINT IF EXISTS fk_dcr_visits_user;
ALTER TABLE dcr_visits ADD CONSTRAINT fk_dcr_visits_user
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL;

-- Update trigger to handle updated_at for new columns
CREATE OR REPLACE FUNCTION update_dcr_visits_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_dcr_visits_updated_at ON dcr_visits;
CREATE TRIGGER trg_dcr_visits_updated_at
  BEFORE UPDATE ON dcr_visits
  FOR EACH ROW EXECUTE FUNCTION update_dcr_visits_updated_at();
