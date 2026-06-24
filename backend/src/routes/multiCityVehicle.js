// Multi-City Personal Vehicle Claim routes — /api/expenses/multi-city
//
// Manager+ only (roleId in [1,2,3,18,19])
// Limit: 1 claim per employee per calendar month.
//
//   GET  /eligibility?month=YYYY-MM
//   POST /submit

const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const MANAGER_ROLES = [1, 2, 3, 18, 19];
const FUEL_RATE     = 6.0; // ₹ per km

function currentMonth() {
  const now = new Date();
  const mm  = String(now.getMonth() + 1).padStart(2, '0');
  return `${now.getFullYear()}-${mm}`;
}

// ── GET /api/expenses/multi-city/eligibility ──────────────────────────────────
router.get('/eligibility', async (req, res) => {
  const userId = req.user.userId;
  const roleId = req.user.roleId ?? 0;

  if (!MANAGER_ROLES.includes(roleId)) {
    return res.json({
      success: true,
      data: {
        eligible:   false,
        used_count: 0,
        limit:      1,
        reason:     'Multi-city personal vehicle claims require Manager designation or above.',
      },
    });
  }

  const month = req.query.month || currentMonth();
  const [year, mon] = month.split('-').map(Number);

  try {
    const result = await pool.query(
      `SELECT COUNT(*) AS used
         FROM tp_expenses
        WHERE user_id = $1
          AND zone    = 'multi_city'
          AND status  NOT IN ('rejected')
          AND EXTRACT(YEAR  FROM start_date) = $2
          AND EXTRACT(MONTH FROM start_date) = $3`,
      [userId, year, mon]
    );
    const used = parseInt(result.rows[0].used);
    res.json({
      success: true,
      data: {
        eligible:   used < 1,
        used_count: used,
        limit:      1,
        reason:     used >= 1 ? 'You have already submitted a multi-city claim this month.' : null,
        month,
      },
    });
  } catch (err) {
    console.error('[MultiCity] GET /eligibility error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to check eligibility' });
  }
});

// ── POST /api/expenses/multi-city/submit ──────────────────────────────────────
router.post('/submit', async (req, res) => {
  const userId = req.user.userId;
  const roleId = req.user.roleId ?? 0;

  if (!MANAGER_ROLES.includes(roleId)) {
    return res.status(403).json({
      success: false,
      error: 'Multi-city personal vehicle claims require Manager designation or above.',
    });
  }

  const {
    start_date,
    end_date,
    cities_visited,
    odometer_start,
    odometer_start_photo_url,
    odometer_end,
    odometer_end_photo_url,
    computed_km,
    fuel_bill_urls,
    fastag_bill_urls,
    purpose,
  } = req.body;

  // ── Validate required fields ──────────────────────────────────────────────
  if (!start_date || !end_date || !cities_visited || !odometer_start ||
      !odometer_end || !computed_km || !purpose) {
    return res.status(400).json({ success: false, error: 'Missing required fields' });
  }

  if (!Array.isArray(cities_visited) || cities_visited.length < 2) {
    return res.status(400).json({ success: false, error: 'At least 2 cities are required' });
  }

  const startDt = new Date(start_date);
  const endDt   = new Date(end_date);
  const nights  = Math.floor((endDt - startDt) / (1000 * 60 * 60 * 24));

  if (nights > 3) {
    return res.status(400).json({ success: false, error: 'Trip duration cannot exceed 3 nights' });
  }

  const oStart = parseInt(odometer_start);
  const oEnd   = parseInt(odometer_end);
  const km     = parseInt(computed_km);

  if (oEnd <= oStart) {
    return res.status(400).json({
      success: false,
      error: 'End odometer must be greater than start odometer',
    });
  }

  if (km > 1000) {
    return res.status(400).json({
      success: false,
      error: 'Total distance cannot exceed 1,000 km',
    });
  }

  if (!Array.isArray(fuel_bill_urls) || fuel_bill_urls.length < 1) {
    return res.status(400).json({ success: false, error: 'At least one fuel bill is required' });
  }

  if (!Array.isArray(fastag_bill_urls) || fastag_bill_urls.length < 1) {
    return res.status(400).json({ success: false, error: 'At least one FASTag bill is required' });
  }

  if (typeof purpose !== 'string' || purpose.trim().length < 20) {
    return res.status(400).json({ success: false, error: 'Purpose must be at least 20 characters' });
  }

  // ── Monthly eligibility check ─────────────────────────────────────────────
  const year = startDt.getFullYear();
  const mon  = startDt.getMonth() + 1;

  try {
    const quota = await pool.query(
      `SELECT COUNT(*) AS used
         FROM tp_expenses
        WHERE user_id = $1
          AND zone    = 'multi_city'
          AND status  NOT IN ('rejected')
          AND EXTRACT(YEAR  FROM start_date) = $2
          AND EXTRACT(MONTH FROM start_date) = $3`,
      [userId, year, mon]
    );
    if (parseInt(quota.rows[0].used) >= 1) {
      return res.status(400).json({
        success: false,
        error: 'You have already submitted a multi-city claim this month.',
      });
    }

    const fuelAmount = Math.round(km * FUEL_RATE * 100) / 100;

    const metadata = {
      claim_type:             'multi_city_vehicle',
      cities_visited,
      odometer_start:         oStart,
      odometer_end:           oEnd,
      odometer_start_photo:   odometer_start_photo_url || null,
      odometer_end_photo:     odometer_end_photo_url   || null,
      computed_km:            km,
      fuel_rate:              FUEL_RATE,
      fuel_amount:            fuelAmount,
      fuel_bill_urls:         fuel_bill_urls,
      fastag_bill_urls:       fastag_bill_urls,
      nights,
    };

    const ins = await pool.query(
      `INSERT INTO tp_expenses
         (user_id, expense_date, start_date, end_date,
          zone, travel_mode, description,
          sundry, status, metadata)
       VALUES ($1, $2, $3::date, $4::date,
               'multi_city', 'personal_vehicle', $5,
               $6, 'pending', $7)
       RETURNING id, status, created_at`,
      [
        userId,
        start_date,           // expense_date = trip start
        start_date,
        end_date,
        purpose.trim(),
        fuelAmount,           // store fuel reimbursement in sundry column
        JSON.stringify(metadata),
      ]
    );

    res.status(201).json({ success: true, data: ins.rows[0] });
  } catch (err) {
    console.error('[MultiCity] POST /submit error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit claim' });
  }
});

module.exports = router;
