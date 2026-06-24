-- Migration 046: Add travel information to dcr_submissions and missing pricing fields to dcr_visits
-- Safe to run multiple times.

-- 1. Add travel info to dcr_submissions for easy visibility in approval cards
ALTER TABLE dcr_submissions
  ADD COLUMN IF NOT EXISTS travel_mode VARCHAR(50),
  ADD COLUMN IF NOT EXISTS km_travelled NUMERIC(8,2),
  ADD COLUMN IF NOT EXISTS travel_remarks TEXT;

-- 2. Add missing pricing fields to dcr_visits for full data parity
ALTER TABLE dcr_visits
  ADD COLUMN IF NOT EXISTS part_a_invoice_price NUMERIC(10,2) DEFAULT 0,
  ADD COLUMN IF NOT EXISTS part_b_invoice_price NUMERIC(10,2) DEFAULT 0,
  ADD COLUMN IF NOT EXISTS part_c_invoice_price NUMERIC(10,2) DEFAULT 0,
  ADD COLUMN IF NOT EXISTS include_gst BOOLEAN DEFAULT FALSE;
