// Blood Banks — read-only reference data
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// GET /api/blood-banks
// Returns active blood banks (optionally filtered by city).
router.get('/', async (req, res) => {
  const { city, search } = req.query;
  const conditions = ['is_active = TRUE'];
  const params     = [];
  let   idx        = 1;

  if (city) {
    conditions.push(`LOWER(city) = LOWER($${idx++})`);
    params.push(city);
  }
  if (search) {
    conditions.push(`(name ILIKE $${idx++} OR city ILIKE $${idx})`);
    params.push(`%${search}%`, `%${search}%`);
    idx++;
  }

  try {
    const result = await pool.query(
      `SELECT id, name, city, address, phone
         FROM blood_banks
        WHERE ${conditions.join(' AND ')}
        ORDER BY city, name`,
      params
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[BloodBanks] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch blood banks' });
  }
});

module.exports = router;
