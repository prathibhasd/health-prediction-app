/**
 * ─────────────────────────────────────────────────────────────────────────────
 * Entitlement Service
 *
 * Calculates and returns travel entitlements based on:
 * - Designation
 * - Travel distance (one-way, in km)
 * - City type (Metro or Non-Metro)
 * - Flags: is_meeting, is_team_engagement, is_plasma_transport, is_multi_city
 *
 * Returns a structured JSON with zone, allowances, fuel rates, and rules.
 * ─────────────────────────────────────────────────────────────────────────────
 */

// ─────────────────────────────────────────────────────────────────────────────
// Constants & Mappings
// ─────────────────────────────────────────────────────────────────────────────

const METRO_CITIES = [
  'Bangalore',
  'Chennai',
  'Delhi NCR',
  'Hyderabad',
  'Kolkata',
  'Mumbai',
];

// Designation hierarchy for rate lookups
const DESIGNATION_RATES = {
  'RM+': { level: 4, label: 'RM+' },
  'Regional Manager': { level: 4, label: 'RM+' },
  'Manager': { level: 3, label: 'Manager' },
  'Deputy Manager': { level: 2, label: 'Deputy' },
  'Assistant Manager': { level: 2, label: 'Assistant' },
  'Assistant': { level: 2, label: 'Assistant' },
  'Executive': { level: 1, label: 'Executive' },
  'Exec': { level: 1, label: 'Executive' },
};

// ─────────────────────────────────────────────────────────────────────────────
// Helper functions
// ─────────────────────────────────────────────────────────────────────────────

/**
 * Get normalized designation level and label
 */
function getNormalizedDesignation(designation) {
  const des = designation?.trim().toLowerCase();
  if (!des) return { level: 1, label: 'Executive' };

  for (const [key, value] of Object.entries(DESIGNATION_RATES)) {
    if (des.includes(key.toLowerCase())) {
      return value;
    }
  }

  // Default to Executive if not found
  return { level: 1, label: 'Executive' };
}

/**
 * Determine if city is Metro
 */
function isMetroCity(cityType, cityName) {
  if (cityType === 'Metro') return true;
  if (cityName && METRO_CITIES.includes(cityName)) return true;
  return false;
}

/**
 * Determine travel zone based on distance
 */
function determineZone(distance) {
  if (distance <= 50) return 'HQ';
  if (distance <= 150) return 'EX_HQ';
  return 'OUTSTATION';
}

// ─────────────────────────────────────────────────────────────────────────────
// Zone calculations
// ─────────────────────────────────────────────────────────────────────────────

/**
 * HQ Zone (0–50 KM)
 */
function getHQEntitlement(designation) {
  const des = getNormalizedDesignation(designation);
  const rates = {
    1: 400,   // Executive
    2: 475,   // Deputy/Assistant
    3: 550,   // Manager
    4: 600,   // RM+
  };

  return {
    zone: 'HQ',
    daily_allowance: rates[des.level] || 400,
    fuel_rate: null,
    lodging_limit: null,
    boarding_limit: null,
    flat_rate: null,
    rules: [
      'No overnight stay allowed',
      'PGB entry mandatory',
      'Same day visit expected',
      'Submission within 48 hours',
    ],
  };
}

/**
 * Ex HQ Zone (50–150 KM)
 */
function getExHQEntitlement(designation) {
  const des = getNormalizedDesignation(designation);
  const rates = {
    1: 350,   // Executive
    2: 425,   // Deputy/Assistant
    3: 500,   // Manager
    4: 550,   // RM+
  };

  return {
    zone: 'EX_HQ',
    daily_allowance: rates[des.level] || 350,
    fuel_rate: 6,
    lodging_limit: null,
    boarding_limit: null,
    flat_rate: null,
    rules: [
      'Same-day return strongly preferred',
      'Overnight stay requires advance approval',
      'PGB or receipt submission required',
      'Fuel reimbursement at ₹6/km',
    ],
  };
}

/**
 * Outstation Zone (>150 KM)
 */
function getOutstationEntitlement(designation, isMetro) {
  const des = getNormalizedDesignation(designation);

  const rates = {
    1: { lodging: isMetro ? 2500 : 2000, boarding: 450, flat: 800 },       // Executive
    2: { lodging: isMetro ? 2500 : 2000, boarding: 500, flat: 900 },       // Assistant/Deputy
    3: { lodging: isMetro ? 3500 : 3000, boarding: 600, flat: 1000 },      // Manager
    4: { lodging: isMetro ? 3500 : 3000, boarding: 650, flat: 1100 },      // RM+
  };

  const rate = rates[des.level] || rates[1];

  return {
    zone: 'OUTSTATION',
    daily_allowance: null,
    fuel_rate: null,
    lodging_limit: rate.lodging,
    boarding_limit: rate.boarding,
    flat_rate: rate.flat,
    rules: [
      'Hotel bills submission required',
      'Boarding amount per day',
      'Multi-day trip allowed with approval',
      `Lodging limit: ₹${rate.lodging}/night`,
      `Boarding limit: ₹${rate.boarding}/day`,
      `Flat rate option: ₹${rate.flat}/day (alternative to actuals)`,
    ],
  };
}

/**
 * Meeting Travel (overrides standard zone)
 */
function getMeetingEntitlement() {
  return {
    zone: 'MEETING',
    daily_allowance: null,
    fuel_rate: null,
    lodging_limit: null,
    boarding_limit: null,
    flat_rate: null,
    rules: [
      'Company arranged stay',
      'Travel as per eligibility',
      'No separate boarding claim',
      'Submit attendance proof',
    ],
  };
}

/**
 * Team Engagement
 */
function getTeamEngagementEntitlement() {
  return {
    zone: 'TEAM_ENGAGEMENT',
    daily_allowance: null,
    fuel_rate: null,
    lodging_limit: null,
    boarding_limit: 500,
    flat_rate: null,
    rules: [
      '₹500 per head team engagement allowance',
      'Once per quarter per team',
      'Pre-approval required',
      'Requires: Photographs, participant list, agenda',
      'Submit within 5 days',
    ],
  };
}

/**
 * Plasma Transport (special actuals case)
 */
function getPlasmaTransportEntitlement() {
  return {
    zone: 'PLASMA_TRANSPORT',
    daily_allowance: null,
    fuel_rate: null,
    lodging_limit: null,
    boarding_limit: null,
    flat_rate: null,
    rules: [
      'Actuals reimbursement',
      'RM approval required',
      'Cool-chain certification mandatory',
      'Temperature logs required',
      'Direct invoice to company account',
    ],
  };
}

/**
 * Multi-City Travel
 */
function getMultiCityEntitlement() {
  return {
    zone: 'MULTI_CITY',
    daily_allowance: null,
    fuel_rate: 6,
    lodging_limit: null,
    boarding_limit: null,
    flat_rate: null,
    rules: [
      'Fuel reimbursement at ₹6/km',
      'Maximum 1000 km per trip',
      'Once per month per employee',
      'Billing documentation required',
      'Route optimization mandatory',
      'Pre-planned itinerary submission',
    ],
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Entitlement Calculator
// ─────────────────────────────────────────────────────────────────────────────

/**
 * Calculate entitlement based on parameters
 *
 * @param {Object} params
 * @param {string} params.designation - Job title
 * @param {number} params.distance - One-way distance in KM
 * @param {string} params.city_type - "Metro" or "Non-Metro"
 * @param {Object} params.flags
 * @param {boolean} params.flags.is_meeting - Meeting travel
 * @param {boolean} params.flags.is_team_engagement - Team engagement
 * @param {boolean} params.flags.is_plasma_transport - Plasma transport
 * @param {boolean} params.flags.is_multi_city - Multi-city travel
 *
 * @returns {Object} Entitlement object with zone, allowances, and rules
 */
function getEntitlement({
  designation,
  distance,
  city_type,
  city_name,
  flags = {},
}) {
  // Validate distance
  const d = Math.max(0, distance || 0);

  // Check special cases first (they override zones)
  if (flags.is_meeting) {
    return getMeetingEntitlement();
  }

  if (flags.is_team_engagement) {
    return getTeamEngagementEntitlement();
  }

  if (flags.is_plasma_transport) {
    return getPlasmaTransportEntitlement();
  }

  if (flags.is_multi_city) {
    return getMultiCityEntitlement();
  }

  // Standard zone-based entitlement
  const zone = determineZone(d);
  const metro = isMetroCity(city_type, city_name);

  let entitlement;
  if (zone === 'HQ') {
    entitlement = getHQEntitlement(designation);
  } else if (zone === 'EX_HQ') {
    entitlement = getExHQEntitlement(designation);
  } else {
    entitlement = getOutstationEntitlement(designation, metro);
  }

  return entitlement;
}

// ─────────────────────────────────────────────────────────────────────────────
// Exports
// ─────────────────────────────────────────────────────────────────────────────

module.exports = {
  getEntitlement,
  getNormalizedDesignation,
  isMetroCity,
  determineZone,
  METRO_CITIES,
};
