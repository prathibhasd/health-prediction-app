// Transport Partners — reference data
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2, 3, 7];
const canWrite = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/transport-partners ───────────────────────────────────────────────
router.get('/', async (req, res) => {
  const { active } = req.query;
  try {
    const conditions = [];
    const params     = [];
    if (active !== undefined) {
      conditions.push(`is_active = $${params.length + 1}`);
      params.push(active === 'true');
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const result = await pool.query(
      `SELECT id, name, contact_person, contact_number, email, city, state, is_active, created_at
         FROM transport_partners
         ${where}
         ORDER BY name`,
      params
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[TransportPartners] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch transport partners' });
  }
});

// ── GET /api/transport-partners/:id ──────────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM transport_partners WHERE id = $1',
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Transport partner not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TransportPartners] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch transport partner' });
  }
});

// ── POST /api/transport-partners ─────────────────────────────────────────────
router.post('/', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name, contactPerson, contactNumber, email, city, state } = req.body;
  if (!name) {
    return res.status(400).json({ success: false, error: 'name is required' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO transport_partners (name, contact_person, contact_number, email, city, state)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [name.trim(), contactPerson || null, contactNumber || null, email || null, city || null, state || null]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TransportPartners] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create transport partner' });
  }
});

// ── PATCH /api/transport-partners/:id ────────────────────────────────────────
router.patch('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name, contactPerson, contactNumber, email, city, state, isActive } = req.body;
  try {
    const result = await pool.query(
      `UPDATE transport_partners
          SET name           = COALESCE($1, name),
              contact_person = COALESCE($2, contact_person),
              contact_number = COALESCE($3, contact_number),
              email          = COALESCE($4, email),
              city           = COALESCE($5, city),
              state          = COALESCE($6, state),
              is_active      = COALESCE($7, is_active),
              updated_at     = NOW()
        WHERE id = $8
        RETURNING *`,
      [name || null, contactPerson || null, contactNumber || null, email || null,
       city || null, state || null, isActive !== undefined ? isActive : null,
       req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Transport partner not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TransportPartners] PATCH /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update transport partner' });
  }
});

module.exports = router;
