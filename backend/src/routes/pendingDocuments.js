// Pending Documents master list
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2, 3];
const canWrite = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/pending-documents ────────────────────────────────────────────────
router.get('/', async (req, res) => {
  const { status } = req.query;
  try {
    const conditions = status ? [`status = $1`] : [];
    const params     = status ? [status] : [];
    const where      = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const result = await pool.query(
      `SELECT id, name, status, created_at FROM pending_documents ${where} ORDER BY name`,
      params
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[PendingDocs] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch pending documents' });
  }
});

// ── POST /api/pending-documents ───────────────────────────────────────────────
router.post('/', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name } = req.body;
  if (!name || !name.trim()) {
    return res.status(400).json({ success: false, error: 'name is required' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO pending_documents (name) VALUES ($1) RETURNING *`,
      [name.trim()]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    if (err.code === '23505') {
      return res.status(409).json({ success: false, error: 'Document name already exists' });
    }
    console.error('[PendingDocs] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create document' });
  }
});

// ── PATCH /api/pending-documents/:id ─────────────────────────────────────────
router.patch('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { name, status } = req.body;
  try {
    const result = await pool.query(
      `UPDATE pending_documents
          SET name       = COALESCE($1, name),
              status     = COALESCE($2, status),
              updated_at = NOW()
        WHERE id = $3
        RETURNING *`,
      [name || null, status || null, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[PendingDocs] PATCH /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update document' });
  }
});

module.exports = router;
