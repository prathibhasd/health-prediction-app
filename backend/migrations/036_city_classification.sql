-- Add classification column to cities table (metro/non-metro)
-- This allows filtering cities by type in the UI

ALTER TABLE cities
  ADD COLUMN IF NOT EXISTS classification VARCHAR(50) DEFAULT 'tier2';

-- Classify metro cities (Top tier 1 cities)
UPDATE cities 
SET classification = 'metro'
WHERE LOWER(name) IN (
  'bangalore',
  'mumbai',
  'delhi',
  'new delhi',
  'delhi ncr',
  'ncr',
  'gurgaon',
  'noida',
  'faridabad',
  'chennai',
  'hyderabad',
  'kolkata',
  'pune',
  'ahmedabad',
  'jaipur',
  'lucknow',
  'chandigarh',
  'indore',
  'bhopal',
  'visakhapatnam'
);

-- Ensure all other cities are marked as non-metro (tier2)
UPDATE cities 
SET classification = 'tier2'
WHERE classification IS NULL OR classification = '';

-- Create index for faster filtering
CREATE INDEX IF NOT EXISTS idx_cities_classification ON cities(classification);
