-- Migration 030: Plant Warehouse totals + triggers for warehouse_transfers

-- Add accumulated-total columns to plant_warehouses
ALTER TABLE plant_warehouses
  ADD COLUMN IF NOT EXISTS total_boxes  INTEGER        DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_units  INTEGER        DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_litres NUMERIC(10,2)  DEFAULT 0.00;

-- Ensure updated_at column exists (may already be present)
ALTER TABLE plant_warehouses
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP DEFAULT NOW();

-- Update seeded warehouse data with full contact details
UPDATE plant_warehouses SET
  city    = 'BANGALORE',
  state   = 'KARNATAKA',
  pincode = '576105',
  mobile  = '1234345654',
  email   = 'snowman@gmail.com'
WHERE name = 'Snowman Logistics Limited';

UPDATE plant_warehouses SET
  city    = 'BANGALORE',
  state   = 'ANDHRA PRADESH',
  pincode = '576105',
  mobile  = '1234546787',
  email   = 'yalahankawh@gmail.com'
WHERE name = 'Yalahanka Warehouse';

-- ── Trigger: add totals when a transfer is inserted ───────────────────────────

CREATE OR REPLACE FUNCTION update_plant_warehouse_totals()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE plant_warehouses
  SET
    total_boxes  = total_boxes  + NEW.total_boxes,
    total_units  = total_units  + NEW.total_units,
    total_litres = total_litres + NEW.total_litres,
    updated_at   = NOW()
  WHERE id = NEW.plant_warehouse_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_plant_totals ON warehouse_transfers;
CREATE TRIGGER trigger_update_plant_totals
  AFTER INSERT ON warehouse_transfers
  FOR EACH ROW EXECUTE FUNCTION update_plant_warehouse_totals();

-- ── Trigger: subtract totals when a transfer is deleted ───────────────────────

CREATE OR REPLACE FUNCTION subtract_plant_warehouse_totals()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE plant_warehouses
  SET
    total_boxes  = GREATEST(total_boxes  - OLD.total_boxes,  0),
    total_units  = GREATEST(total_units  - OLD.total_units,  0),
    total_litres = GREATEST(total_litres - OLD.total_litres, 0.00),
    updated_at   = NOW()
  WHERE id = OLD.plant_warehouse_id;
  RETURN OLD;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_subtract_plant_totals ON warehouse_transfers;
CREATE TRIGGER trigger_subtract_plant_totals
  AFTER DELETE ON warehouse_transfers
  FOR EACH ROW EXECUTE FUNCTION subtract_plant_warehouse_totals();
