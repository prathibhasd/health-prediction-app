-- Migration 039: Expanded Air Ticket Request System
-- Enhancing air_travel_requests Table

ALTER TABLE air_travel_requests 
  ADD COLUMN trip_type VARCHAR(20) DEFAULT 'one-way',
  ADD COLUMN purpose VARCHAR(50),
  ADD COLUMN purpose_other TEXT,
  ADD COLUMN from_city VARCHAR(100),
  ADD COLUMN to_city VARCHAR(100),
  ADD COLUMN departure_time_preference VARCHAR(50),
  ADD COLUMN return_time_preference VARCHAR(50),
  ADD COLUMN preferred_airline VARCHAR(100),
  ADD COLUMN seat_preference VARCHAR(50),
  ADD COLUMN meal_preference VARCHAR(50),
  ADD COLUMN extra_baggage BOOLEAN DEFAULT FALSE,
  ADD COLUMN hotel_required BOOLEAN DEFAULT FALSE,
  ADD COLUMN transport_required BOOLEAN DEFAULT FALSE,
  ADD COLUMN justification TEXT,
  ADD COLUMN attachment_url TEXT,
  ADD COLUMN airline_name VARCHAR(100),
  ADD COLUMN pnr_number VARCHAR(50),
  ADD COLUMN ticket_cost NUMERIC(12,2),
  ADD COLUMN manager_id INTEGER REFERENCES users(id),
  ADD COLUMN manager_approved_at TIMESTAMPTZ,
  ADD COLUMN manager_remarks TEXT;

-- Drop old status check and add new one
ALTER TABLE air_travel_requests DROP CONSTRAINT IF EXISTS air_travel_requests_status_check;
ALTER TABLE air_travel_requests ADD CONSTRAINT air_travel_requests_status_check 
  CHECK (status IN ('Pending Manager Approval', 'Pending Admin Booking', 'Booked', 'Rejected', 'Cancelled'));

-- Create segments table for multi-city trips
CREATE TABLE IF NOT EXISTS air_travel_segments (
  id           SERIAL PRIMARY KEY,
  request_id   INTEGER NOT NULL REFERENCES air_travel_requests(id) ON DELETE CASCADE,
  from_city    VARCHAR(100) NOT NULL,
  to_city      VARCHAR(100) NOT NULL,
  travel_date  DATE NOT NULL,
  time_preference VARCHAR(50),
  sequence     INTEGER NOT NULL,
  created_at   TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_air_segment_request ON air_travel_segments(request_id);

SELECT 'Migration 039 applied OK' AS result;
