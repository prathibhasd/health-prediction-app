// User Report Mappings — manager→employee reporting relationships
const express  = require('express');
const router   = express.Router();
const pool     = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const CA_ROLES = [1, 2];

// ── GET /api/user-report-mappings ─────────────────────────────────────────────
router.get('/', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(`
      SELECT
        m.id,
        e.name       AS entity_name,
        mu.full_name AS manager_name,
        mr.name      AS manager_role_name,
        eu.full_name AS employee_name,
        er.name      AS employee_role_name,
        m.created_at
      FROM user_report_mappings m
      LEFT JOIN entities e  ON e.id  = m.entity_id
      LEFT JOIN users    mu ON mu.id = m.manager_user_id
      LEFT JOIN roles    mr ON mr.id = m.manager_role_id
      LEFT JOIN users    eu ON eu.id = m.employee_user_id
      LEFT JOIN roles    er ON er.id = m.employee_role_id
      ORDER BY m.created_at DESC
    `);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[UserReportMappings] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch mappings' });
  }
});

// ── POST /api/user-report-mappings ────────────────────────────────────────────
router.post('/', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const { entity_id, manager_role_id, manager_user_id, employee_role_id, employee_user_id } = req.body;
  if (!manager_role_id || !manager_user_id || !employee_role_id || !employee_user_id) {
    return res.status(400).json({ success: false, error: 'manager_role_id, manager_user_id, employee_role_id and employee_user_id are required' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO user_report_mappings
         (entity_id, manager_role_id, manager_user_id, employee_role_id, employee_user_id)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING *`,
      [entity_id || null, manager_role_id, manager_user_id, employee_role_id, employee_user_id]
    );
    res.json({ success: true, data: result.rows[0], message: 'Mapping created successfully' });
  } catch (err) {
    console.error('[UserReportMappings] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create mapping' });
  }
});

module.exports = router;
