// Work Location Mappings — employee work-area assignments
const express  = require('express');
const router   = express.Router();
const pool     = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const CA_ROLES = [1, 2];

// ── GET /api/work-location-mappings ───────────────────────────────────────────
router.get('/', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(`
      SELECT
        m.id,
        u.full_name  AS employee_name,
        r.name       AS employee_role_name,
        co.name      AS country_name,
        s.state_name,
        COALESCE(
          json_agg(
            json_build_object('id', ci.id, 'name', ci.name)
            ORDER BY ci.name
          ) FILTER (WHERE ci.id IS NOT NULL),
          '[]'::json
        ) AS cities,
        m.created_at
      FROM work_location_mappings m
      LEFT JOIN users     u  ON u.id  = m.employee_id
      LEFT JOIN roles     r  ON r.id  = m.employee_role_id
      LEFT JOIN countries co ON co.id = m.country_id
      LEFT JOIN states    s  ON s.id  = m.state_id
      LEFT JOIN mapping_cities mc ON mc.mapping_id = m.id
      LEFT JOIN cities    ci ON ci.id = mc.city_id
      GROUP BY m.id, u.full_name, r.name, co.name, s.state_name, m.created_at
      ORDER BY m.created_at DESC
    `);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[WorkLocationMappings] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch mappings' });
  }
});

// ── POST /api/work-location-mappings ──────────────────────────────────────────
router.post('/', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const { employee_role_id, employee_id, country_id, state_id, city_ids } = req.body;
  if (!employee_role_id || !employee_id || !country_id || !state_id) {
    return res.status(400).json({
      success: false,
      error: 'employee_role_id, employee_id, country_id and state_id are required',
    });
  }
  if (!Array.isArray(city_ids) || city_ids.length === 0) {
    return res.status(400).json({ success: false, error: 'At least one city is required' });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const mappingResult = await client.query(
      `INSERT INTO work_location_mappings
         (employee_role_id, employee_id, country_id, state_id)
       VALUES ($1, $2, $3, $4)
       RETURNING *`,
      [employee_role_id, employee_id, country_id, state_id]
    );
    const mappingId = mappingResult.rows[0].id;

    for (const cityId of city_ids) {
      await client.query(
        'INSERT INTO mapping_cities (mapping_id, city_id) VALUES ($1, $2)',
        [mappingId, cityId]
      );
    }

    await client.query('COMMIT');
    res.json({
      success: true,
      data:    mappingResult.rows[0],
      message: 'Work location mapping created successfully',
    });
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('[WorkLocationMappings] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create mapping' });
  } finally {
    client.release();
  }
});

module.exports = router;
