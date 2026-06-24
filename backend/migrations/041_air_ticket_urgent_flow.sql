-- Migration 041: Add Urgent Travel Approval Flow to Air Ticket Requests
-- Adds urgent travel support with COO approval stage

-- Modify air_ticket_requests table to support urgent flow
ALTER TABLE air_ticket_requests
ADD COLUMN IF NOT EXISTS is_urgent BOOLEAN DEFAULT FALSE,
ADD COLUMN IF NOT EXISTS urgent_justification TEXT,
ADD COLUMN IF NOT EXISTS coo_approved BOOLEAN DEFAULT FALSE,
ADD COLUMN IF NOT EXISTS coo_id INTEGER REFERENCES users(id),
ADD COLUMN IF NOT EXISTS coo_approval_date TIMESTAMPTZ,
ADD COLUMN IF NOT EXISTS coo_remarks TEXT;

-- Update status CHECK constraint to include pending_coo
ALTER TABLE air_ticket_requests 
DROP CONSTRAINT IF EXISTS air_ticket_requests_status_check;

ALTER TABLE air_ticket_requests 
ADD CONSTRAINT air_ticket_requests_status_check 
CHECK (status IN ('pending_manager','pending_coo','pending_admin','booked','rejected','cancelled'));

-- Create index for urgent requests lookup
CREATE INDEX IF NOT EXISTS idx_ticket_urgent ON air_ticket_requests(is_urgent, status);

-- Create index for COO pending approvals
CREATE INDEX IF NOT EXISTS idx_ticket_coo_pending ON air_ticket_requests(status) 
WHERE status = 'pending_coo' AND is_urgent = TRUE;

-- Add coo_approval_required flag to make urgent requests visible in COO dashboard
-- This helps integrate with existing COO approval system
ALTER TABLE air_ticket_requests
ADD COLUMN IF NOT EXISTS coo_approval_required BOOLEAN DEFAULT FALSE;

-- Trigger to auto-set coo_approval_required when is_urgent is true
CREATE OR REPLACE FUNCTION set_coo_approval_required()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.is_urgent = TRUE THEN
        NEW.coo_approval_required := TRUE;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_coo_approval_required ON air_ticket_requests;

CREATE TRIGGER trigger_coo_approval_required
BEFORE INSERT OR UPDATE ON air_ticket_requests
FOR EACH ROW
EXECUTE FUNCTION set_coo_approval_required();

SELECT 'Migration 041 applied OK' AS result;
