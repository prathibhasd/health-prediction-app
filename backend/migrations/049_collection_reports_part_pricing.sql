-- Migration: Add Part-wise pricing and GST toggle to collection_reports and dcr_visits
-- Purpose: Support detailed invoice tracking in both the visit report and manager approval flow

-- Add columns to collection_reports
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS part_a_invoice_price NUMERIC(12,2) DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS part_b_invoice_price NUMERIC(12,2) DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS part_c_invoice_price NUMERIC(12,2) DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS include_gst BOOLEAN DEFAULT FALSE;

-- Add columns to dcr_visits (for manager visibility in snapshots)
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS part_a_invoice_price NUMERIC(12,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS part_b_invoice_price NUMERIC(12,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS part_c_invoice_price NUMERIC(12,2) DEFAULT 0;
ALTER TABLE dcr_visits ADD COLUMN IF NOT EXISTS include_gst BOOLEAN DEFAULT FALSE;
