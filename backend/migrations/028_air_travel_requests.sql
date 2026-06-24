-- Migration 028: Air travel request management table

CREATE TABLE IF NOT EXISTS air_travel_requests (
  id                    SERIAL PRIMARY KEY,
  employee_id           INTEGER NOT NULL REFERENCES users(id),
  destination_city_id   INTEGER REFERENCES cities(id),
  destination_city_name VARCHAR(100),
  travel_date           DATE NOT NULL,
  return_date           DATE NOT NULL,
  business_purpose      VARCHAR(100) NOT NULL,
  additional_details    TEXT,
  is_urgent             BOOLEAN DEFAULT FALSE,
  coo_approval_required BOOLEAN DEFAULT FALSE,
  status                VARCHAR(30) DEFAULT 'pending'
    CHECK (status IN (
      'pending','coo_review','approved','booked','completed','rejected','cancelled')),
  request_number        VARCHAR(30) UNIQUE,
  booking_reference     VARCHAR(100),
  ticket_url            TEXT,
  admin_notes           TEXT,
  booked_by             INTEGER REFERENCES users(id),
  booked_at             TIMESTAMPTZ,
  trip_confirmed        BOOLEAN DEFAULT FALSE,
  confirmed_at          TIMESTAMPTZ,
  created_at            TIMESTAMPTZ DEFAULT NOW(),
  updated_at            TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_air_travel_employee ON air_travel_requests(employee_id);
CREATE INDEX IF NOT EXISTS idx_air_travel_status   ON air_travel_requests(status);

SELECT 'Migration 028 applied OK' AS result;
