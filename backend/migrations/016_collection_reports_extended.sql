-- Migration 016: Extend collection_reports for UpdateVisitReportPage
-- Run once: psql -U postgres -d plasmagen_2026 -f migrations/016_collection_reports_extended.sql

-- 1. Make visit_id nullable (reports can now originate from tour plans, not visits)
ALTER TABLE collection_reports ALTER COLUMN visit_id DROP NOT NULL;

-- 2. Add tour_plan_id reference
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS tour_plan_id INTEGER;

-- 3. Invoice / pricing fields
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS invoice_price_per_unit NUMERIC(12,2) DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS gst_percent            NUMERIC(5,2)  DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS total_invoice_price    NUMERIC(14,2) DEFAULT 0;

-- 4. Transport / logistics fields
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS boxes_count     INTEGER      DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS transport_mode  VARCHAR(60);
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS courier_name    VARCHAR(120);
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS warehouse_name  VARCHAR(120);

-- 5. Sourcing-specific fields
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS contact_person      VARCHAR(120);
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS contact_phone       VARCHAR(30);
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS plasma_price        NUMERIC(12,2) DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS sourcing_gst_percent NUMERIC(5,2)  DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS litres_collected     NUMERIC(10,3) DEFAULT 0;
ALTER TABLE collection_reports ADD COLUMN IF NOT EXISTS total_plasma_value   NUMERIC(14,2) DEFAULT 0;
