// Collection Warehouses — reference data
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2, 3, 7]; // Super Admin, Company Admin, Director, Logistics Admin
const canWrite = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/warehouses ───────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  const { status } = req.query;
  try {
    const conditions = [];
    const params     = [];
    if (status) {
      conditions.push(`account_status = $${params.length + 1}`);
      params.push(status);
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const result = await pool.query(
      `SELECT id, name, entity_type, mobile_no, email, country, state, city,
              pincode, logo_url, contact_person, account_status, created_at
         FROM collection_warehouses
         ${where}
         ORDER BY name`,
      params
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Warehouses] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch warehouses' });
  }
});

// ── GET /api/warehouses/:id ───────────────────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM collection_warehouses WHERE id = $1',
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Warehouse not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Warehouses] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch warehouse' });
  }
});

// ── POST /api/warehouses ──────────────────────────────────────────────────────
router.post('/', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name, entityType, mobileNo, email, country, state, city, pincode, logoUrl, contactPerson } = req.body;
  if (!name) {
    return res.status(400).json({ success: false, error: 'name is required' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO collection_warehouses
         (name, entity_type, mobile_no, email, country, state, city, pincode, logo_url, contact_person)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10)
       RETURNING *`,
      [name.trim(), entityType || null, mobileNo || null, email || null,
       country || 'India', state || null, city || null, pincode || null,
       logoUrl || null, contactPerson || null]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Warehouses] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create warehouse' });
  }
});

// ── PATCH /api/warehouses/:id ─────────────────────────────────────────────────
router.patch('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name, entityType, mobileNo, email, country, state, city, pincode, logoUrl, contactPerson, accountStatus } = req.body;
  try {
    const result = await pool.query(
      `UPDATE collection_warehouses
          SET name           = COALESCE($1, name),
              entity_type    = COALESCE($2, entity_type),
              mobile_no      = COALESCE($3, mobile_no),
              email          = COALESCE($4, email),
              country        = COALESCE($5, country),
              state          = COALESCE($6, state),
              city           = COALESCE($7, city),
              pincode        = COALESCE($8, pincode),
              logo_url       = COALESCE($9, logo_url),
              contact_person = COALESCE($10, contact_person),
              account_status = COALESCE($11, account_status),
              updated_at     = NOW()
        WHERE id = $12
        RETURNING *`,
      [name || null, entityType || null, mobileNo || null, email || null,
       country || null, state || null, city || null, pincode || null,
       logoUrl || null, contactPerson || null, accountStatus || null,
       req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Warehouse not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Warehouses] PATCH /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update warehouse' });
  }
});

module.exports = router;
