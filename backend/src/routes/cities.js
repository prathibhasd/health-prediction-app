// City Master — CRUD (admin only)
const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2, 3];
const canWrite = (roleId) => ADMIN_ROLES.includes(roleId);

const toInt   = (v) =>
  v !== null && v !== undefined && v !== '' && v !== 'null'
    ? parseInt(v, 10) : null;
const toFloat = (v) =>
  v !== null && v !== undefined && v !== '' && v !== 'null'
    ? parseFloat(v) : null;
const toStr   = (v) =>
  v !== null && v !== undefined && v !== '' && v !== 'null'
    ? String(v).trim() : null;

// ── GET /api/cities ───────────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  try {
    const { page = 1, limit = 50 } = req.query;
    const offset = (parseInt(page, 10) - 1) * parseInt(limit, 10);

    const [rowsResult, countResult] = await Promise.all([
      pool.query(
        `SELECT c.id, c.name, c.state_id, s.state_name,
                c.pin_code, c.latitude, c.longitude, c.is_active,
                c.classification, c.created_at, c.updated_at
           FROM cities c
           LEFT JOIN states s ON s.id = c.state_id
          ORDER BY c.id DESC
          LIMIT $1 OFFSET $2`,
        [parseInt(limit, 10), offset]
      ),
      pool.query('SELECT COUNT(*) FROM cities'),
    ]);

    res.json({
      success: true,
      data:    rowsResult.rows,
      total:   parseInt(countResult.rows[0].count, 10),
    });
  } catch (err) {
    console.error('[Cities] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch cities' });
  }
});

// ── POST /api/cities ──────────────────────────────────────────────────────────
router.post('/', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }

  const name    = toStr(req.body.name);
  const stateId = toInt(req.body.stateId);
  const pinCode = toStr(req.body.pinCode);
  const lat     = toFloat(req.body.latitude);
  const lng     = toFloat(req.body.longitude);

  if (!name)    return res.status(400).json({ success: false, error: 'name is required' });
  if (!stateId) return res.status(400).json({ success: false, error: 'stateId is required' });
  if (!pinCode) return res.status(400).json({ success: false, error: 'pinCode is required' });

  try {
    const result = await pool.query(
      `INSERT INTO cities (name, state_id, pin_code, latitude, longitude)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING id, name, state_id, pin_code, latitude, longitude, classification, is_active, created_at`,
      [name, stateId, pinCode, lat, lng]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Cities] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create city' });
  }
});

// ── PUT /api/cities/:id ───────────────────────────────────────────────────────
router.put('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }

  const name    = toStr(req.body.name);
  const stateId = toInt(req.body.stateId);
  const pinCode = toStr(req.body.pinCode);
  const lat     = toFloat(req.body.latitude);
  const lng     = toFloat(req.body.longitude);

  try {
    const result = await pool.query(
      `UPDATE cities
          SET name       = COALESCE($1, name),
              state_id   = COALESCE($2, state_id),
              pin_code   = COALESCE($3, pin_code),
              latitude   = $4,
              longitude  = $5,
              updated_at = NOW()
        WHERE id = $6
        RETURNING id, name, state_id, pin_code, latitude, longitude, classification, is_active, updated_at`,
      [name, stateId, pinCode, lat, lng, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'City not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Cities] PUT /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update city' });
  }
});

// ── DELETE /api/cities/:id ────────────────────────────────────────────────────
router.delete('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  try {
    const result = await pool.query(
      'DELETE FROM cities WHERE id = $1 RETURNING id',
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'City not found' });
    }
    res.json({ success: true, message: 'City deleted' });
  } catch (err) {
    console.error('[Cities] DELETE /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete city' });
  }
});

module.exports = router;
