// Lodging & Boarding Assignments API
// Company Admins (role 1, 2) can create records for employees
// Employees can view their assigned lodging & boarding

const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2]; // System Admin, Company Admin

const isAdmin = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/lodging-boarding ──────────────────────────────────────────────────
// Users see their own assignments
// Admins can see all or filter by user
router.get('/', async (req, res) => {
  const { userId: queryUserId, status, eventDate, page = '1', limit = '20' } = req.query;
  const myId   = req.user.userId;
  const roleId = req.user.roleId;
  const admin  = isAdmin(roleId);

  const pageNum  = Math.max(1, parseInt(page) || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 20));
  const offset   = (pageNum - 1) * limitNum;

  const conditions = [];
  const params     = [];
  let   idx        = 1;

  // Non-admins only see their own
  if (!admin) {
    conditions.push(`lba.user_id = $${idx++}`);
    params.push(myId);
  } else if (queryUserId) {
    // Admins can filter by user
    conditions.push(`lba.user_id = $${idx++}`);
    params.push(queryUserId);
  }

  if (status) {
    conditions.push(`lba.status = $${idx++}`);
    params.push(status);
  }

  if (eventDate) {
    conditions.push(`lba.event_date >= $${idx++}::DATE`);
    params.push(eventDate);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

  try {
    const [dataRes, countRes] = await Promise.all([
      pool.query(
        `SELECT lba.id, lba.user_id, lba.event_name, lba.event_date,
                lba.location, lba.lodging_arrangement, lba.lodging_details,
                lba.boarding_arrangement, lba.boarding_details,
                lba.travel_arrangement, lba.travel_details,
                lba.status, lba.notes, lba.created_at, lba.updated_at,
                u.full_name AS user_name, u.email,
                admin.full_name AS assigned_by_name
           FROM lodging_boarding_assignments lba
           LEFT JOIN users u ON u.id = lba.user_id
           LEFT JOIN users admin ON admin.id = lba.assigned_by_user_id
           ${where}
           ORDER BY lba.event_date DESC, lba.created_at DESC
           LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COUNT(*) FROM lodging_boarding_assignments lba ${where}`,
        params
      ),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: {
        assignments: dataRes.rows,
        pagination: { page: pageNum, limit: limitNum, total, pages: Math.ceil(total / limitNum) },
      },
    });
  } catch (err) {
    console.error('[LodgingBoarding] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch lodging & boarding assignments' });
  }
});

// ── GET /api/lodging-boarding/users ────────────────────────────────────────────
// Admin only: Get list of employees for dropdown
router.get('/users', async (req, res) => {
  if (!isAdmin(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only admins can access this' });
  }

  const { search = '' } = req.query;
  try {
    const result = await pool.query(
      `SELECT id, full_name, email, roles.name AS role_name
         FROM users
         LEFT JOIN roles ON users.role_id = roles.id
        WHERE users.full_name ILIKE $1 OR users.email ILIKE $1
        ORDER BY users.full_name
        LIMIT 50`,
      [`%${search}%`]
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[LodgingBoarding] GET /users error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch users' });
  }
});

// ── GET /api/lodging-boarding/:id ──────────────────────────────────────────────
// Get single assignment
router.get('/:id', async (req, res) => {
  const myId   = req.user.userId;
  const roleId = req.user.roleId;
  const admin  = isAdmin(roleId);

  try {
    const result = await pool.query(
      `SELECT lba.*,
              u.full_name AS user_name, u.email,
              admin.full_name AS assigned_by_name
         FROM lodging_boarding_assignments lba
         LEFT JOIN users u ON u.id = lba.user_id
         LEFT JOIN users admin ON admin.id = lba.assigned_by_user_id
        WHERE lba.id = $1`,
      [req.params.id]
    );

    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Assignment not found' });
    }

    const assignment = result.rows[0];

    // Users can only see their own; admins can see all
    if (!admin && assignment.user_id !== myId) {
      return res.status(403).json({ success: false, error: 'Cannot view other user\'s assignment' });
    }

    res.json({ success: true, data: assignment });
  } catch (err) {
    console.error('[LodgingBoarding] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch assignment' });
  }
});

// ── POST /api/lodging-boarding ───────────────────────────────────────────────────
// Admin creates assignment for a user
router.post('/', async (req, res) => {
  if (!isAdmin(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only admins can create assignments' });
  }

  const {
    userId, eventName, eventDate, location,
    lodgingArrangement, lodgingDetails,
    boardingArrangement, boardingDetails,
    travelArrangement, travelDetails,
    notes,
  } = req.body;

  if (!userId || !eventName || !eventDate || !location) {
    return res.status(400).json({
      success: false,
      error: 'userId, eventName, eventDate, and location are required',
    });
  }

  try {
    const result = await pool.query(
      `INSERT INTO lodging_boarding_assignments
         (user_id, assigned_by_user_id, event_name, event_date, location,
          lodging_arrangement, lodging_details,
          boarding_arrangement, boarding_details,
          travel_arrangement, travel_details, notes, created_by)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
       RETURNING *`,
      [
        userId, req.user.userId, eventName, eventDate, location,
        lodgingArrangement || null, lodgingDetails ? JSON.stringify(lodgingDetails) : null,
        boardingArrangement || null, boardingDetails ? JSON.stringify(boardingDetails) : null,
        travelArrangement || null, travelDetails ? JSON.stringify(travelDetails) : null,
        notes || null, req.user.userId,
      ]
    );

    res.status(201).json({
      success: true,
      data: result.rows[0],
      message: 'Lodging & boarding assignment created',
    });
  } catch (err) {
    console.error('[LodgingBoarding] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create assignment' });
  }
});

// ── PATCH /api/lodging-boarding/:id ────────────────────────────────────────────
// Admin updates assignment
router.patch('/:id', async (req, res) => {
  if (!isAdmin(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only admins can update assignments' });
  }

  const {
    lodgingArrangement, lodgingDetails,
    boardingArrangement, boardingDetails,
    travelArrangement, travelDetails,
    status, notes,
  } = req.body;

  // Verify assignment exists
  const check = await pool.query(
    'SELECT id FROM lodging_boarding_assignments WHERE id = $1',
    [req.params.id]
  );
  if (!check.rows.length) {
    return res.status(404).json({ success: false, error: 'Assignment not found' });
  }

  try {
    const result = await pool.query(
      `UPDATE lodging_boarding_assignments
          SET lodging_arrangement = COALESCE($1, lodging_arrangement),
              lodging_details = COALESCE($2::JSONB, lodging_details),
              boarding_arrangement = COALESCE($3, boarding_arrangement),
              boarding_details = COALESCE($4::JSONB, boarding_details),
              travel_arrangement = COALESCE($5, travel_arrangement),
              travel_details = COALESCE($6::JSONB, travel_details),
              status = COALESCE($7, status),
              notes = COALESCE($8, notes),
              updated_by = $9,
              updated_at = NOW()
        WHERE id = $10
        RETURNING *`,
      [
        lodgingArrangement, lodgingDetails ? JSON.stringify(lodgingDetails) : null,
        boardingArrangement, boardingDetails ? JSON.stringify(boardingDetails) : null,
        travelArrangement, travelDetails ? JSON.stringify(travelDetails) : null,
        status, notes, req.user.userId, req.params.id,
      ]
    );

    res.json({ success: true, data: result.rows[0], message: 'Assignment updated' });
  } catch (err) {
    console.error('[LodgingBoarding] PATCH /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update assignment' });
  }
});

// ── DELETE /api/lodging-boarding/:id ───────────────────────────────────────────
// Admin deletes assignment
router.delete('/:id', async (req, res) => {
  if (!isAdmin(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only admins can delete assignments' });
  }

  try {
    const result = await pool.query(
      'DELETE FROM lodging_boarding_assignments WHERE id = $1 RETURNING id',
      [req.params.id]
    );

    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Assignment not found' });
    }

    res.json({ success: true, message: 'Assignment deleted' });
  } catch (err) {
    console.error('[LodgingBoarding] DELETE /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete assignment' });
  }
});

module.exports = router;
