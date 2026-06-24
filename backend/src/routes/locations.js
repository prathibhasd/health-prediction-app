// ─────────────────────────────────────────────────────────────────────────────
// User Locations — GPS location history for field executives
// Mounted at: /api/user-locations  (requires authentication, set in app.js)
// ─────────────────────────────────────────────────────────────────────────────
const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/user-locations?user_id=1&date=2026-03-26
//
// Returns all GPS location points captured for a specific executive on a
// given date, ordered chronologically (oldest first).
//
// Query params:
//   user_id  — integer, required
//   date     — "YYYY-MM-DD", required
//
// Response:
//   { success: true, data: [{ id, user_id, latitude, longitude,
//                             address, captured_at }] }
// ─────────────────────────────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  const { user_id, date } = req.query;

  if (!user_id || !date) {
    return res.status(400).json({
      success: false,
      error:   'user_id and date are required query parameters',
    });
  }

  const uid = parseInt(user_id, 10);
  if (isNaN(uid)) {
    return res.status(400).json({ success: false, error: 'user_id must be an integer' });
  }

  try {
    const result = await pool.query(
      `SELECT
         id,
         user_id,
         latitude::float         AS latitude,
         longitude::float        AS longitude,
         COALESCE(address, '')   AS address,
         captured_at
       FROM user_locations
       WHERE user_id = $1
         AND DATE(captured_at AT TIME ZONE 'UTC') = $2::date
       ORDER BY captured_at ASC`,
      [uid, date]
    );

    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Locations] GET / error:', err.message);
    res.json({ success: true, data: [] }); // return empty rather than 500
  }
});

module.exports = router;
