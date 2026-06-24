// Non-Field Work — Company Admin view of agent non-field work records
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2, 3];
const canView = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/non-field-work/today ─────────────────────────────────────────────
// Returns whether the current user has a non-field-work entry for today.
// Must be registered before GET /:id so 'today' isn't caught as an id.
router.get('/today', async (req, res) => {
  const userId = req.user.userId;
  try {
    const result = await pool.query(
      `SELECT id, work_date, work_type, description
         FROM non_field_work
        WHERE user_id = $1 AND work_date = CURRENT_DATE
        LIMIT 1`,
      [userId]
    );
    res.json({
      success: true,
      data: {
        non_field_work_exists: result.rows.length > 0,
        record: result.rows[0] ?? null,
      },
    });
  } catch (err) {
    console.error('[NonFieldWork] GET /today error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to check today status' });
  }
});

// ── POST /api/non-field-work ──────────────────────────────────────────────────
// Field agent marks today (or a given date) as non-field work.
// Blocked if a tour plan exists for that date.
router.post('/', async (req, res) => {
  const userId = req.user.userId;
  const { work_type = 'office', description = '', date } = req.body;

  // Default to today if no date supplied.
  const workDate = date || new Date().toISOString().split('T')[0];

  try {
    // 1. Already marked?
    const existing = await pool.query(
      `SELECT id FROM non_field_work WHERE user_id = $1 AND work_date = $2`,
      [userId, workDate]
    );
    if (existing.rows.length > 0) {
      return res.json({
        success: true,
        already_marked: true,
        message: 'Non-field work already marked for this date',
        data: existing.rows[0],
      });
    }

    // 2. Tour plan conflict — block if agent has a tour plan for this date.
    const tourRes = await pool.query(
      `SELECT id FROM tour_plans WHERE user_id = $1 AND plan_date = $2 LIMIT 1`,
      [userId, workDate]
    );
    if (tourRes.rows.length > 0) {
      return res.status(409).json({
        success: false,
        error: 'Tour plan conflict: Your Tour plan is already created for that date. To mark as Non-Field Work, delete your Tour Plan first.',
      });
    }

    // 3. Insert new record.
    const result = await pool.query(
      `INSERT INTO non_field_work (user_id, work_date, work_type, description)
       VALUES ($1, $2, $3, $4)
       RETURNING *`,
      [userId, workDate, work_type, description]
    );

    res.json({
      success: true,
      message: 'Non-field work recorded successfully',
      data: result.rows[0],
    });
  } catch (err) {
    console.error('[NonFieldWork] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to record non-field work' });
  }
});

// ── GET /api/non-field-work ───────────────────────────────────────────────────
// Paginated list. Supports: userId, month (YYYY-MM), page, limit.
router.get('/', async (req, res) => {
  if (!canView(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }

  const {
    userId: queryUserId,
    month,
    page  = '1',
    limit = '10',
  } = req.query;

  const pageNum  = Math.max(1, parseInt(page)  || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 10));
  const offset   = (pageNum - 1) * limitNum;

  const conditions = [];
  const params     = [];
  let   idx        = 1;

  if (queryUserId) {
    conditions.push(`nfw.user_id = $${idx++}`);
    params.push(queryUserId);
  }
  if (month) {
    conditions.push(`TO_CHAR(nfw.work_date, 'YYYY-MM') = $${idx++}`);
    params.push(month);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

  try {
    const [dataRes, countRes] = await Promise.all([
      pool.query(
        `SELECT
            nfw.id,
            nfw.work_date,
            nfw.work_type,
            nfw.description,
            nfw.remarks,
            nfw.created_at,
            nfw.updated_at,
            u.id          AS user_id,
            u.full_name   AS employee_name,
            u.employee_id AS employee_code,
            COALESCE(r.name, u.role_name) AS employee_role
           FROM non_field_work nfw
           JOIN users u      ON u.id  = nfw.user_id
           LEFT JOIN roles r ON r.id  = u.role_id
           ${where}
           ORDER BY nfw.work_date DESC, nfw.created_at DESC
           LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COUNT(*)
           FROM non_field_work nfw
           JOIN users u ON u.id = nfw.user_id
           ${where}`,
        params
      ),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: {
        records: dataRes.rows,
        pagination: {
          page: pageNum, limit: limitNum, total,
          pages: Math.ceil(total / limitNum),
        },
      },
    });
  } catch (err) {
    console.error('[NonFieldWork] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch non-field work records' });
  }
});

// ── GET /api/non-field-work/:id ───────────────────────────────────────────────
// Full detail for one record.
router.get('/:id', async (req, res) => {
  if (!canView(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      `SELECT
          nfw.*,
          u.full_name   AS employee_name,
          u.employee_id AS employee_code,
          u.email       AS employee_email,
          COALESCE(r.name, u.role_name) AS employee_role
         FROM non_field_work nfw
         JOIN users u      ON u.id  = nfw.user_id
         LEFT JOIN roles r ON r.id  = u.role_id
        WHERE nfw.id = $1`,
      [req.params.id]
    );

    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Record not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[NonFieldWork] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch record' });
  }
});

module.exports = router;
