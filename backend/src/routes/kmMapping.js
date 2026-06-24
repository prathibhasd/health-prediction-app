// KM Mapping — assign max KM allocation and price per KM per employee
const express  = require('express');
const router   = express.Router();
const pool     = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const CA_ROLES = [1, 2];

// ── GET /api/km-mapping/list ──────────────────────────────────────────────────
router.get('/list', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(`
      SELECT
        ROW_NUMBER() OVER (ORDER BY ukm.created_at DESC) AS sl_no,
        ukm.id,
        u.full_name AS employee,
        r.name      AS role,
        ukm.max_km_allocated,
        ukm.price_per_km,
        ukm.user_id,
        ukm.role_id
      FROM user_km_mapping ukm
      JOIN users u ON u.id = ukm.user_id
      JOIN roles r ON r.id = ukm.role_id
      ORDER BY ukm.created_at DESC
    `);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[KmMapping] GET /list error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch KM mappings' });
  }
});

// ── GET /api/km-mapping/roles ─────────────────────────────────────────────────
router.get('/roles', async (req, res) => {
  try {
    const result = await pool.query('SELECT id, name FROM roles ORDER BY name');
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[KmMapping] GET /roles error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch roles' });
  }
});

// ── GET /api/km-mapping/users-by-role?role_id=X&exclude_except=Y ─────────────
// exclude_except: include this user_id even if already mapped (used in edit mode)
router.get('/users-by-role', async (req, res) => {
  const { role_id, exclude_except } = req.query;
  if (!role_id) {
    return res.status(400).json({ success: false, error: 'role_id is required' });
  }
  try {
    let sql;
    let params;
    if (exclude_except) {
      // Edit mode: show unmapped users + the currently-edited user
      sql = `
        SELECT u.id, u.full_name AS name
        FROM users u
        LEFT JOIN user_km_mapping ukm ON ukm.user_id = u.id
        WHERE u.role_id = $1
          AND u.is_active = TRUE
          AND (ukm.user_id IS NULL OR u.id = $2)
        ORDER BY u.full_name
      `;
      params = [parseInt(role_id, 10), parseInt(exclude_except, 10)];
    } else {
      // Add mode: show only unmapped users
      sql = `
        SELECT u.id, u.full_name AS name
        FROM users u
        LEFT JOIN user_km_mapping ukm ON ukm.user_id = u.id
        WHERE u.role_id = $1
          AND u.is_active = TRUE
          AND ukm.user_id IS NULL
        ORDER BY u.full_name
      `;
      params = [parseInt(role_id, 10)];
    }
    const result = await pool.query(sql, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[KmMapping] GET /users-by-role error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch users' });
  }
});

// ── POST /api/km-mapping/create ───────────────────────────────────────────────
router.post('/create', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const { user_id, role_id, max_km_allocated, price_per_km } = req.body;
  if (!user_id || !role_id || max_km_allocated == null || price_per_km == null) {
    return res.status(400).json({ success: false, error: 'All fields are required' });
  }
  if (parseFloat(max_km_allocated) <= 0) {
    return res.status(400).json({ success: false, error: 'max_km_allocated must be a positive number' });
  }
  if (parseFloat(price_per_km) <= 0) {
    return res.status(400).json({ success: false, error: 'price_per_km must be a positive number' });
  }
  try {
    const existing = await pool.query(
      'SELECT id FROM user_km_mapping WHERE user_id = $1',
      [user_id]
    );
    if (existing.rows.length > 0) {
      return res.status(409).json({ success: false, error: 'This user already has a KM mapping' });
    }
    const result = await pool.query(
      `INSERT INTO user_km_mapping (user_id, role_id, max_km_allocated, price_per_km)
       VALUES ($1, $2, $3, $4)
       RETURNING *`,
      [user_id, role_id, max_km_allocated, price_per_km]
    );
    res.status(201).json({
      success: true,
      message: 'KM Mapping added successfully',
      data:    result.rows[0],
    });
  } catch (err) {
    console.error('[KmMapping] POST /create error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create KM mapping' });
  }
});

// ── PUT /api/km-mapping/update/:id ────────────────────────────────────────────
router.put('/update/:id', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const { user_id, role_id, max_km_allocated, price_per_km } = req.body;
  if (!user_id || !role_id || max_km_allocated == null || price_per_km == null) {
    return res.status(400).json({ success: false, error: 'All fields are required' });
  }
  try {
    const result = await pool.query(
      `UPDATE user_km_mapping
         SET user_id          = $1,
             role_id          = $2,
             max_km_allocated = $3,
             price_per_km     = $4,
             updated_at       = NOW()
       WHERE id = $5
       RETURNING *`,
      [user_id, role_id, max_km_allocated, price_per_km, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'KM Mapping not found' });
    }
    res.json({
      success: true,
      message: 'KM Mapping updated successfully',
      data:    result.rows[0],
    });
  } catch (err) {
    console.error('[KmMapping] PUT /update/:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update KM mapping' });
  }
});

// ── DELETE /api/km-mapping/delete/:id ────────────────────────────────────────
router.delete('/delete/:id', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      'DELETE FROM user_km_mapping WHERE id = $1 RETURNING id',
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'KM Mapping not found' });
    }
    res.json({ success: true, message: 'KM Mapping deleted successfully' });
  } catch (err) {
    console.error('[KmMapping] DELETE /delete/:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete KM mapping' });
  }
});

module.exports = router;
