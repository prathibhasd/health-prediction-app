-- Migration 040: Finalized Air Ticket Request Schema (User Specific)
-- Adapting MySQL-style request to PostgreSQL

-- Drop old tables if they exist to start fresh as per user request
DROP TABLE IF EXISTS air_travel_segments;
DROP TABLE IF EXISTS air_travel_requests;

-- 1. Main Table: air_ticket_requests
CREATE TABLE air_ticket_requests (
    id SERIAL PRIMARY KEY,
    employee_id INTEGER NOT NULL REFERENCES users(id),
    trip_type VARCHAR(20) CHECK (trip_type IN ('one-way','round-trip','multi-city')),
    purpose VARCHAR(255),
    justification TEXT,
    preferred_airline VARCHAR(100),
    seat_preference VARCHAR(50),
    meal_preference VARCHAR(50),
    extra_baggage BOOLEAN DEFAULT FALSE,
    hotel_required BOOLEAN DEFAULT FALSE,
    transport_required BOOLEAN DEFAULT FALSE,
    status VARCHAR(30) DEFAULT 'pending_manager' 
        CHECK (status IN ('pending_manager','pending_admin','booked','rejected','cancelled')),
    manager_approved BOOLEAN DEFAULT FALSE,
    admin_id INTEGER REFERENCES users(id),
    airline_name VARCHAR(100),
    pnr_number VARCHAR(50),
    ticket_cost DECIMAL(10,2),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 2. Journey Segments
CREATE TABLE journey_segments (
    id SERIAL PRIMARY KEY,
    request_id INTEGER NOT NULL REFERENCES air_ticket_requests(id) ON DELETE CASCADE,
    from_city VARCHAR(100),
    to_city VARCHAR(100),
    journey_date DATE,
    time_preference VARCHAR(50),
    segment_order INTEGER,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 3. Attachments
CREATE TABLE attachments (
    id SERIAL PRIMARY KEY,
    request_id INTEGER NOT NULL REFERENCES air_ticket_requests(id) ON DELETE CASCADE,
    file_path VARCHAR(255),
    uploaded_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 4. Approvals Log
CREATE TABLE approvals_log (
    id SERIAL PRIMARY KEY,
    request_id INTEGER NOT NULL REFERENCES air_ticket_requests(id) ON DELETE CASCADE,
    action_by INTEGER REFERENCES users(id),
    action_type VARCHAR(50),
    remarks TEXT,
    action_date TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Indices for performance
CREATE INDEX idx_ticket_employee ON air_ticket_requests(employee_id);
CREATE INDEX idx_ticket_status   ON air_ticket_requests(status);
CREATE INDEX idx_segment_request ON journey_segments(request_id);
CREATE INDEX idx_attach_request  ON attachments(request_id);
CREATE INDEX idx_log_request     ON approvals_log(request_id);

SELECT 'Migration 040 applied OK' AS result;
