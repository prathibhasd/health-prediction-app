-- Migration 032: Add performance indexes for approval queue queries
-- Adds composite indexes on (status, created_at) for faster filtering and sorting
-- in the /api/approvals/pending endpoint

-- Index for tp_expenses (regular, multi_city, sunday travel)
CREATE INDEX IF NOT EXISTS idx_tp_expenses_status_created_at
  ON tp_expenses(status, created_at);

-- Index for air_travel_requests
CREATE INDEX IF NOT EXISTS idx_air_travel_requests_status_created_at
  ON air_travel_requests(status, created_at);

-- Index for team_engagement_pre_approvals
CREATE INDEX IF NOT EXISTS idx_team_engagement_pre_approvals_status_created_at
  ON team_engagement_pre_approvals(status, created_at);

-- Index for team_engagement_claims
CREATE INDEX IF NOT EXISTS idx_team_engagement_claims_status_created_at
  ON team_engagement_claims(status, created_at);
