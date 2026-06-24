// Phase 9 — Profile & Polish (Attendance / Check-in)
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');

// authenticate applied at mount point in app.js — req.user.userId is available.

// ── POST /api/attendance/checkin ─────────────────────────────────────────────
// Also handles legacy POST /api/checkin from dashboard.
const handleCheckIn = async (req, res) => {
  const userId = req.user.userId;
  const { lat, lng, address, note, selfie, device } = req.body;

  try {
    // 1. Already checked in today?
    const existing = await pool.query(
      `SELECT id, checked_in_at, checked_out_at
       FROM agent_attendance
       WHERE user_id = $1 AND attendance_date = CURRENT_DATE`,
      [userId]
    );

    if (existing.rows.length > 0 && existing.rows[0].checked_in_at !== null) {
      return res.status(409).json({
        success: false,
        error:   'Already checked in today',
      });
    }

    // 2. Find today's tour plan if one exists (optional link)
    const tourRes = await pool.query(
      `SELECT id FROM tour_plans
       WHERE user_id = $1 AND plan_date = CURRENT_DATE
       LIMIT 1`,
      [userId]
    );
    const tourPlanId = tourRes.rows[0]?.id ?? null;

    // 3. Upsert attendance record with check-in data
    const result = await pool.query(
      `INSERT INTO agent_attendance
         (user_id, attendance_date, checked_in_at,
          checkin_lat, checkin_lng, checkin_address,
          checkin_selfie, checkin_device, checkin_note,
          tour_plan_id, status)
       VALUES
         ($1, CURRENT_DATE, NOW(),
          $2, $3, $4,
          $5, $6, $7,
          $8, 'present')
       ON CONFLICT (user_id, attendance_date) DO UPDATE
         SET checked_in_at   = NOW(),
             checkin_lat     = EXCLUDED.checkin_lat,
             checkin_lng     = EXCLUDED.checkin_lng,
             checkin_address = EXCLUDED.checkin_address,
             checkin_selfie  = EXCLUDED.checkin_selfie,
             checkin_device  = EXCLUDED.checkin_device,
             checkin_note    = EXCLUDED.checkin_note,
             tour_plan_id    = EXCLUDED.tour_plan_id,
             status          = 'present'
       RETURNING *`,
      [
        userId,
        lat    ?? null,
        lng    ?? null,
        address ?? null,
        selfie  ?? null,
        device  ?? null,
        note    ?? null,
        tourPlanId,
      ]
    );

    return res.status(201).json({
      success: true,
      data:    result.rows[0],
      message: 'Checked in successfully',
    });
  } catch (err) {
    console.error('[Phase9] POST /attendance/checkin error:', err.message);
    return res.status(500).json({ success: false, error: 'Failed to check in' });
  }
};

// ── POST /api/attendance/checkout ────────────────────────────────────────────
// Also handles legacy POST /api/checkout from dashboard.
const handleCheckOut = async (req, res) => {
  const userId = req.user.userId;
  const { lat, lng, address, note, selfie } = req.body;

  try {
    // 1. Must have checked in today
    const existing = await pool.query(
      `SELECT id, checked_in_at, checked_out_at
       FROM agent_attendance
       WHERE user_id = $1 AND attendance_date = CURRENT_DATE`,
      [userId]
    );

    if (existing.rows.length === 0 || existing.rows[0].checked_in_at === null) {
      return res.status(400).json({
        success: false,
        error:   'Not checked in today',
      });
    }

    // 2. Already checked out?
    if (existing.rows[0].checked_out_at !== null) {
      return res.status(409).json({
        success: false,
        error:   'Already checked out today',
      });
    }

    const checkInTime = new Date(existing.rows[0].checked_in_at);
    const checkOutTime = new Date();
    const durationMins = Math.round((checkOutTime - checkInTime) / 60000);

    // 3. Update record with check-out data
    const result = await pool.query(
      `UPDATE agent_attendance
       SET checked_out_at        = NOW(),
           checkout_lat          = $1,
           checkout_lng          = $2,
           checkout_address      = $3,
           checkout_selfie       = $4,
           checkout_note         = $5,
           work_duration_minutes = $6
       WHERE user_id = $7 AND attendance_date = CURRENT_DATE
       RETURNING *`,
      [
        lat    ?? null,
        lng    ?? null,
        address ?? null,
        selfie  ?? null,
        note    ?? null,
        durationMins,
        userId,
      ]
    );

    const hrs  = Math.floor(durationMins / 60);
    const mins = durationMins % 60;
    const durationLabel = `${hrs} hr${hrs !== 1 ? 's' : ''} ${mins} min${mins !== 1 ? 's' : ''}`;

    return res.json({
      success: true,
      data:    result.rows[0],
      message: `Checked out. Work duration: ${durationLabel}`,
    });
  } catch (err) {
    console.error('[Phase9] POST /attendance/checkout error:', err.message);
    return res.status(500).json({ success: false, error: 'Failed to check out' });
  }
};

// ── GET /api/attendance/today ─────────────────────────────────────────────────
router.get('/today', async (req, res) => {
  const userId = req.user.userId;
  try {
    const result = await pool.query(
      `SELECT * FROM agent_attendance
       WHERE user_id = $1 AND attendance_date = CURRENT_DATE`,
      [userId]
    );
    // Return null data (not 404) so the client can distinguish "not found" from errors
    res.json({
      success: true,
      data:    result.rows[0] ?? null,
    });
  } catch (err) {
    console.error('[Phase9] GET /attendance/today error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch today attendance' });
  }
});

// ── GET /api/attendance/summary ───────────────────────────────────────────────
router.get('/summary', async (req, res) => {
  const userId = req.user.userId;
  const { month } = req.query; // YYYY-MM, defaults to current month

  const monthStr = month || new Date().toISOString().slice(0, 7);

  try {
    const result = await pool.query(
      `SELECT
         COUNT(*) FILTER (WHERE status = 'present')   AS present_days,
         COUNT(*) FILTER (WHERE status = 'absent')    AS absent_days,
         COUNT(*) FILTER (WHERE status = 'half_day')  AS half_days,
         COUNT(*) FILTER (WHERE status = 'on_leave')  AS leave_days,
         COUNT(*)                                     AS total_records,
         COALESCE(SUM(work_duration_minutes), 0)      AS total_minutes,
         COALESCE(AVG(work_duration_minutes)
           FILTER (WHERE work_duration_minutes IS NOT NULL), 0)::INTEGER
                                                      AS avg_minutes
       FROM agent_attendance
       WHERE user_id = $1
         AND TO_CHAR(attendance_date, 'YYYY-MM') = $2`,
      [userId, monthStr]
    );

    const row = result.rows[0];
    res.json({
      success: true,
      data: {
        month:       monthStr,
        presentDays: parseInt(row.present_days),
        absentDays:  parseInt(row.absent_days),
        halfDays:    parseInt(row.half_days),
        leaveDays:   parseInt(row.leave_days),
        totalHours:  Math.round(parseInt(row.total_minutes) / 60 * 10) / 10,
        avgHours:    Math.round(parseInt(row.avg_minutes)   / 60 * 10) / 10,
      },
    });
  } catch (err) {
    console.error('[Phase9] GET /attendance/summary error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch attendance summary' });
  }
});

// ── GET /api/attendance/team ──────────────────────────────────────────────────
// Manager view: all agents' attendance for today (or a given date).
router.get('/team', async (req, res) => {
  const { date } = req.query; // YYYY-MM-DD, defaults to today

  // Only managers (roleId 1 or 2) should call this, but we don't hard-block others.
  try {
    const result = await pool.query(
      `SELECT
         u.id           AS user_id,
         u.full_name,
         u.role_name,
         u.employee_id,
         u.department,
         a.id           AS attendance_id,
         a.attendance_date,
         a.checked_in_at,
         a.checked_out_at,
         a.work_duration_minutes,
         a.status,
         a.checkin_address
       FROM users u
       LEFT JOIN agent_attendance a
         ON a.user_id = u.id
        AND a.attendance_date = COALESCE($1::DATE, CURRENT_DATE)
       WHERE u.is_active = true
         AND u.role_name = 'Field Agent'
       ORDER BY u.full_name`,
      [date ?? null]
    );

    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Phase9] GET /attendance/team error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch team attendance' });
  }
});

// ── GET /api/attendance ───────────────────────────────────────────────────────
// Attendance history. Optional ?month=YYYY-MM filter.
router.get('/', async (req, res) => {
  const userId = req.user.userId;
  const { month, page = '1', limit = '31' } = req.query;

  const pageNum  = Math.max(1, parseInt(page)  || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 31));
  const offset   = (pageNum - 1) * limitNum;

  const conditions = ['user_id = $1'];
  const params     = [userId];
  let   idx        = 2;

  if (month) {
    conditions.push(`TO_CHAR(attendance_date, 'YYYY-MM') = $${idx++}`);
    params.push(month);
  }

  const where = conditions.join(' AND ');

  try {
    const [dataRes, countRes] = await Promise.all([
      pool.query(
        `SELECT * FROM agent_attendance
         WHERE ${where}
         ORDER BY attendance_date DESC
         LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COUNT(*) FROM agent_attendance WHERE ${where}`,
        params
      ),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: {
        records:    dataRes.rows,
        pagination: { page: pageNum, limit: limitNum, total, pages: Math.ceil(total / limitNum) },
      },
    });
  } catch (err) {
    console.error('[Phase9] GET /attendance error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch attendance records' });
  }
});

// Register POST handlers on the router
router.post('/checkin',  handleCheckIn);
router.post('/checkout', handleCheckOut);

// Export router + individual handlers for legacy route aliases
module.exports        = router;
module.exports.handleCheckIn  = handleCheckIn;
module.exports.handleCheckOut = handleCheckOut;
