-- Migration: Add Sunday Travel Restriction and Approval Workflow
-- Date: 2026-04-16
-- Description: Adds fields for tracking and approving outstation travel on Sundays

BEGIN TRANSACTION;

-- Add columns to tour_plans table for Sunday travel tracking
ALTER TABLE tour_plans
ADD COLUMN is_sunday_travel BOOLEAN DEFAULT FALSE,
ADD COLUMN approval_status VARCHAR(20) DEFAULT NULL, -- PENDING, APPROVED, REJECTED
ADD COLUMN approved_by_head_ps BOOLEAN DEFAULT FALSE,
ADD COLUMN approved_by_coo BOOLEAN DEFAULT FALSE,
ADD COLUMN exception_request_date TIMESTAMP DEFAULT NULL,
ADD COLUMN head_ps_approval_date TIMESTAMP DEFAULT NULL,
ADD COLUMN coo_approval_date TIMESTAMP DEFAULT NULL,
ADD COLUMN approval_remarks TEXT DEFAULT NULL;

-- Create index for Sunday travel queries
CREATE INDEX idx_tour_plans_is_sunday_travel ON tour_plans(is_sunday_travel);
CREATE INDEX idx_tour_plans_approval_status ON tour_plans(approval_status);

-- Create function to check and set is_sunday_travel flag
CREATE OR REPLACE FUNCTION set_sunday_travel_flag()
RETURNS TRIGGER AS $$
BEGIN
  -- Check if plan_date is a Sunday (0 = Sunday in PostgreSQL)
  IF EXTRACT(DOW FROM NEW.plan_date) = 0 THEN
    NEW.is_sunday_travel := TRUE;
    -- If not already handled, set status to PENDING for approval
    IF NEW.approval_status IS NULL THEN
      NEW.approval_status := 'PENDING';
      NEW.exception_request_date := NOW();
    END IF;
  ELSE
    NEW.is_sunday_travel := FALSE;
    NEW.approval_status := NULL;
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger to automatically set is_sunday_travel flag
DROP TRIGGER IF EXISTS trg_set_sunday_travel ON tour_plans;
CREATE TRIGGER trg_set_sunday_travel
BEFORE INSERT OR UPDATE ON tour_plans
FOR EACH ROW
EXECUTE FUNCTION set_sunday_travel_flag();

-- Create table for Sunday travel approval audit log
CREATE TABLE IF NOT EXISTS sunday_travel_approvals (
  id SERIAL PRIMARY KEY,
  tour_plan_id INTEGER NOT NULL REFERENCES tour_plans(id) ON DELETE CASCADE,
  requester_id INTEGER NOT NULL REFERENCES users(id),
  approval_type VARCHAR(20) NOT NULL, -- HEAD_PS, COO
  status VARCHAR(20) NOT NULL, -- APPROVED, REJECTED
  remarks TEXT,
  approved_by INTEGER REFERENCES users(id),
  approved_at TIMESTAMP DEFAULT NOW(),
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_sunday_travel_approvals_tour_plan ON sunday_travel_approvals(tour_plan_id);
CREATE INDEX idx_sunday_travel_approvals_status ON sunday_travel_approvals(status);

COMMIT;
