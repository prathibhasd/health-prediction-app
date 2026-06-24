-- Migration 035: Lodging & Boarding Assignments
-- Company arranges lodging & boarding for employees at meetings/events
-- Only Company Admins (role 1, 2) can create these records

CREATE TABLE IF NOT EXISTS lodging_boarding_assignments (
  id                    SERIAL       PRIMARY KEY,
  user_id               INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  assigned_by_user_id   INTEGER      NOT NULL REFERENCES users(id) ON DELETE SET NULL,
  event_name            VARCHAR(255) NOT NULL,
  event_date            DATE         NOT NULL,
  location              VARCHAR(200) NOT NULL,
  lodging_arrangement   TEXT,
  lodging_details       JSONB,  -- {hotel_name, check_in, check_out, room_type, cost, etc}
  boarding_arrangement  TEXT,
  boarding_details      JSONB,  -- {meal_type, location, timing, cost, etc}
  travel_arrangement    TEXT,
  travel_details        JSONB,  -- {mode, booking_ref, pickup_point, etc}
  status                VARCHAR(20) NOT NULL DEFAULT 'assigned'
    CHECK (status IN ('assigned', 'confirmed', 'completed', 'cancelled')),
  notes                 TEXT,
  created_by            INTEGER      REFERENCES users(id),
  created_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_by            INTEGER      REFERENCES users(id)
);

-- Indexes for efficient querying
CREATE INDEX IF NOT EXISTS idx_lba_user_id
  ON lodging_boarding_assignments(user_id);

CREATE INDEX IF NOT EXISTS idx_lba_assigned_by
  ON lodging_boarding_assignments(assigned_by_user_id);

CREATE INDEX IF NOT EXISTS idx_lba_event_date
  ON lodging_boarding_assignments(event_date);

CREATE INDEX IF NOT EXISTS idx_lba_status
  ON lodging_boarding_assignments(status);

CREATE INDEX IF NOT EXISTS idx_lba_user_event
  ON lodging_boarding_assignments(user_id, event_date);
