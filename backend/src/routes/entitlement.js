/**
 * ─────────────────────────────────────────────────────────────────────────────
 * Entitlement API Routes
 *
 * POST /api/entitlement — Calculate travel entitlements
 *
 * Calculates and returns travel entitlements based on:
 * - designation (string)
 * - distance (number, one-way in km)
 * - city_type (string: "Metro" or "Non-Metro")
 * - city_name (string, optional)
 * - flags (object with is_meeting, is_team_engagement, etc.)
 * ─────────────────────────────────────────────────────────────────────────────
 */

const express = require('express');
const router = express.Router();
const { getEntitlement } = require('../services/entitlementService');
const authenticate = require('../middleware/auth');

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/entitlement
// ─────────────────────────────────────────────────────────────────────────────
// Calculate entitlements based on parameters
//
// Request Body:
// {
//   "designation": "Manager",
//   "distance": 120,
//   "city_type": "Metro",
//   "city_name": "Bangalore",  // optional for context
//   "flags": {
//     "is_meeting": false,
//     "is_team_engagement": false,
//     "is_plasma_transport": false,
//     "is_multi_city": false
//   }
// }
//
// Response:
// {
//   "success": true,
//   "data": {
//     "zone": "EX_HQ",
//     "daily_allowance": 500,
//     "fuel_rate": 6,
//     "lodging_limit": null,
//     "boarding_limit": null,
//     "flat_rate": null,
//     "rules": [...]
//   }
// }

router.post('/', authenticate, async (req, res) => {
  try {
    const {
      designation,
      distance,
      city_type,
      city_name,
      flags = {},
    } = req.body;

    // Validate required fields
    if (!designation || distance === undefined || distance === null) {
      return res.status(400).json({
        success: false,
        error: 'Missing required fields: designation, distance',
      });
    }

    // Ensure distance is a number
    const d = parseFloat(distance);
    if (isNaN(d)) {
      return res.status(400).json({
        success: false,
        error: 'Invalid distance value',
      });
    }

    // Calculate entitlement
    const entitlement = getEntitlement({
      designation: designation.trim(),
      distance: d,
      city_type: city_type?.trim() || '',
      city_name: city_name?.trim() || '',
      flags: {
        is_meeting: flags.is_meeting === true,
        is_team_engagement: flags.is_team_engagement === true,
        is_plasma_transport: flags.is_plasma_transport === true,
        is_multi_city: flags.is_multi_city === true,
      },
    });

    res.json({
      success: true,
      data: entitlement,
    });
  } catch (error) {
    console.error('[Entitlement] POST error:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to calculate entitlement',
      details: error.message || 'Unknown error',
    });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/entitlement/metro-cities
// ─────────────────────────────────────────────────────────────────────────────
// List all metros (for reference in UI)

router.get('/metro-cities', (req, res) => {
  try {
    const { METRO_CITIES } = require('../services/entitlementService');
    res.json({
      success: true,
      data: {
        metro_cities: METRO_CITIES,
      },
    });
  } catch (error) {
    console.error('[Entitlement] GET /metro-cities error:', error);
    res.status(500).json({
      success: false,
      error: 'Failed to fetch metro cities',
    });
  }
});

module.exports = router;
