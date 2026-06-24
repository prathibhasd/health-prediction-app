// Entity Types — read-only reference data for dropdowns
const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// ── GET /api/entity-types ─────────────────────────────────────────────────────
// Returns all entity types ordered by id.
router.get('/', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name FROM entity_types ORDER BY id'
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[EntityTypes] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch entity types' });
  }
});

module.exports = router;
