-- Migration 021: Add location-tracking report columns to agent_attendance.
-- Required by the Check In-Check Out Summary report (Phase 10+).
-- Safe to run multiple times — all statements use IF NOT EXISTS.
--
-- Run once:
--   psql -U postgres -d plasmagen_2026 -f migrations/021_agent_attendance_tracking_columns.sql

ALTER TABLE agent_attendance
  ADD COLUMN IF NOT EXISTS total_km_travelled  NUMERIC(10,2) DEFAULT 0,
  ADD COLUMN IF NOT EXISTS total_pings         INTEGER       DEFAULT 0,
  ADD COLUMN IF NOT EXISTS reporting_pings     INTEGER       DEFAULT 0,
  ADD COLUMN IF NOT EXISTS non_reporting_pings INTEGER       DEFAULT 0;

-- Ensure zeros are stored instead of NULLs for existing rows
UPDATE agent_attendance
SET
  total_km_travelled  = COALESCE(total_km_travelled,  0),
  total_pings         = COALESCE(total_pings,         0),
  reporting_pings     = COALESCE(reporting_pings,     0),
  non_reporting_pings = COALESCE(non_reporting_pings, 0)
WHERE
  total_km_travelled  IS NULL
  OR total_pings         IS NULL
  OR reporting_pings     IS NULL
  OR non_reporting_pings IS NULL;
