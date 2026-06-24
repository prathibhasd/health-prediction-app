// States & Cities — reference data
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2, 3]; // Super Admin, Company Admin, Director
const canWrite = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/states ───────────────────────────────────────────────────────────
// Optional query: ?country_id=XX — filter by country
router.get('/', async (req, res) => {
  try {
    const { country_id } = req.query;
    let sql    = 'SELECT id, state_name, country_id, created_at FROM states';
    const params = [];
    if (country_id) {
      sql += ' WHERE country_id = $1';
      params.push(parseInt(country_id, 10));
    }
    sql += ' ORDER BY state_name';
    const result = await pool.query(sql, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[States] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch states' });
  }
});

// ── GET /api/states/:id/cities ────────────────────────────────────────────────
router.get('/:id/cities', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT c.id, c.name, c.pin_code, c.latitude, c.longitude, c.is_active,
              s.state_name
         FROM cities c
         LEFT JOIN states s ON s.id = c.state_id
        WHERE c.state_id = $1
        ORDER BY c.name`,
      [req.params.id]
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[States] GET /:id/cities error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch cities' });
  }
});

// ── GET /api/states/cities/all ────────────────────────────────────────────────
// All active cities with state info (for dropdowns)
router.get('/cities/all', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT c.id, c.name, c.pin_code, c.latitude, c.longitude, c.is_active,
              c.state_id, s.state_name
         FROM cities c
         LEFT JOIN states s ON s.id = c.state_id
        WHERE c.is_active = TRUE
        ORDER BY s.state_name, c.name`
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[States] GET /cities/all error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch cities' });
  }
});

// ── POST /api/states/cities ───────────────────────────────────────────────────
router.post('/cities', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name, stateId, pinCode, latitude, longitude } = req.body;
  if (!name || !stateId) {
    return res.status(400).json({ success: false, error: 'name and stateId are required' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO cities (name, state_id, pin_code, latitude, longitude, created_by)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [name.trim(), stateId, pinCode || null, latitude || null, longitude || null, req.user.userId]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[States] POST /cities error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create city' });
  }
});

// ── PATCH /api/states/cities/:cityId ─────────────────────────────────────────
router.patch('/cities/:cityId', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name, stateId, pinCode, latitude, longitude, isActive } = req.body;
  try {
    const result = await pool.query(
      `UPDATE cities
          SET name        = COALESCE($1, name),
              state_id    = COALESCE($2, state_id),
              pin_code    = COALESCE($3, pin_code),
              latitude    = COALESCE($4, latitude),
              longitude   = COALESCE($5, longitude),
              is_active   = COALESCE($6, is_active),
              modified_by = $7,
              updated_at  = NOW()
        WHERE id = $8
        RETURNING *`,
      [name || null, stateId || null, pinCode || null,
       latitude || null, longitude || null, isActive !== undefined ? isActive : null,
       req.user.userId, req.params.cityId]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'City not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[States] PATCH /cities/:cityId error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update city' });
  }
});

module.exports = router;
