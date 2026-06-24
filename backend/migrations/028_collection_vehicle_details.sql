-- Migration 028: Collection Vehicle Details
-- Stores vehicle/transport info assigned by Logistic Admin per tour plan.
-- References tour_plans(id) — collection requests are tour_plans in this system.
-- Safe to run multiple times.

CREATE TABLE IF NOT EXISTS collection_vehicle_details (
  id                      SERIAL       PRIMARY KEY,
  tour_plan_id            INTEGER      NOT NULL REFERENCES tour_plans(id) ON DELETE CASCADE,
  collection_warehouse_id INTEGER      REFERENCES collection_warehouses(id),
  transport_partner_id    INTEGER      REFERENCES transport_partners(id),
  vehicle_number          VARCHAR(50)  NOT NULL,
  driver_name             VARCHAR(100) NOT NULL,
  contact_number          VARCHAR(20)  NOT NULL,
  email_id                VARCHAR(100),
  alternate_mobile_no     VARCHAR(20),
  remarks                 TEXT,
  created_at              TIMESTAMP    NOT NULL DEFAULT NOW(),
  updated_at              TIMESTAMP    NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cvd_tour_plan_id ON collection_vehicle_details(tour_plan_id);
