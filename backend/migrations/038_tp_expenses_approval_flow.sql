-- Migration 038: Expense Approval Flags
-- Adds support for flagging individual line items and status tracking.

ALTER TABLE tp_expenses 
  ADD COLUMN IF NOT EXISTS line_item_statuses JSONB DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS manager_status    VARCHAR(20) DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS ca_status         VARCHAR(20) DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS manager_remarks    TEXT,
  ADD COLUMN IF NOT EXISTS ca_remarks         TEXT;

-- Update status check to include 'flagged' and 'partially_approved'
ALTER TABLE tp_expenses 
  DROP CONSTRAINT IF EXISTS tp_expenses_status_check;

ALTER TABLE tp_expenses 
  ADD CONSTRAINT tp_expenses_status_check 
  CHECK (status IN ('pending', 'approved', 'rejected', 'flagged', 'partially_approved', 'processed'));
