-- Migration 029: Collection Warehouses Transfers
-- Adds totals to collection_warehouses, creates plant_warehouses and warehouse_transfers.
-- Uses collection_warehouses (not warehouses — that table does not exist).
-- Safe to run multiple times.

-- Add total columns to collection_warehouses
ALTER TABLE collection_warehouses
  ADD COLUMN IF NOT EXISTS total_boxes   INTEGER      DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_units   INTEGER      DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_litres  NUMERIC(10,2) DEFAULT 0.00;

-- Plant Warehouses
CREATE TABLE IF NOT EXISTS plant_warehouses (
  id         SERIAL        PRIMARY KEY,
  name       VARCHAR(200)  NOT NULL,
  city       VARCHAR(100),
  state      VARCHAR(100),
  pincode    VARCHAR(10),
  mobile     VARCHAR(20),
  email      VARCHAR(100),
  created_at TIMESTAMP     NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP     NOT NULL DEFAULT NOW()
);

INSERT INTO plant_warehouses (name, city, state, pincode) VALUES
  ('Snowman Logistics Limited', 'BANGALORE', 'KARNATAKA', '576105'),
  ('Yalahanka Warehouse',       'BANGALORE', 'KARNATAKA', '576105')
ON CONFLICT DO NOTHING;

-- Warehouse Transfers
CREATE TABLE IF NOT EXISTS warehouse_transfers (
  id                      SERIAL        PRIMARY KEY,
  collection_warehouse_id INTEGER       NOT NULL REFERENCES collection_warehouses(id) ON DELETE CASCADE,
  plant_warehouse_id      INTEGER       NOT NULL REFERENCES plant_warehouses(id),
  total_boxes             INTEGER       DEFAULT 0,
  total_units             INTEGER       DEFAULT 0,
  total_litres            NUMERIC(10,2) DEFAULT 0.00,
  transfer_date           TIMESTAMP     NOT NULL DEFAULT NOW(),
  created_at              TIMESTAMP     NOT NULL DEFAULT NOW(),
  updated_at              TIMESTAMP     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_wt_collection_warehouse_id ON warehouse_transfers(collection_warehouse_id);
CREATE INDEX IF NOT EXISTS idx_wt_plant_warehouse_id      ON warehouse_transfers(plant_warehouse_id);
