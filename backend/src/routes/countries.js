// Countries — read-only reference data
const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

router.get('/', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name, code FROM countries ORDER BY name'
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Countries] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch countries' });
  }
});

module.exports = router;
