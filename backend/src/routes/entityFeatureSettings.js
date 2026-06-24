// Entity Feature Settings — per-role KM limits and location config
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const CA_ROLES = [1, 2]; // Super Admin + Company Admin can read/write

// ── GET /api/entity-feature-settings/:role_id ─────────────────────────────────
router.get('/:role_id', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      'SELECT * FROM entity_feature_settings WHERE role_id = $1',
      [req.params.role_id]
    );
    if (!result.rows.length) {
      // Return defaults if no row exists yet
      return res.json({
        success: true,
        data: {
          role_id:              parseInt(req.params.role_id),
          kms_collection_limit: 2.00,
          kms_sourcing_limit:   10.00,
          location_enabled:     true,
        },
      });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[EntityFeatureSettings] GET /:role_id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch settings' });
  }
});

// ── POST /api/entity-feature-settings ────────────────────────────────────────
// Upsert: insert if no row for role_id, update if exists.
router.post('/', async (req, res) => {
  if (!CA_ROLES.includes(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }

  const { role_id, kms_collection_limit, kms_sourcing_limit, location_enabled } = req.body;

  if (role_id == null) {
    return res.status(400).json({ success: false, error: 'role_id is required' });
  }
  if (kms_collection_limit == null || kms_sourcing_limit == null) {
    return res.status(400).json({ success: false, error: 'kms_collection_limit and kms_sourcing_limit are required' });
  }

  const collLimit  = parseFloat(kms_collection_limit);
  const srcLimit   = parseFloat(kms_sourcing_limit);
  const locEnabled = location_enabled === true || location_enabled === 'true';

  if (isNaN(collLimit) || isNaN(srcLimit)) {
    return res.status(400).json({ success: false, error: 'KM limits must be valid numbers' });
  }

  try {
    const result = await pool.query(
      `INSERT INTO entity_feature_settings
         (role_id, kms_collection_limit, kms_sourcing_limit, location_enabled, updated_at)
       VALUES ($1, $2, $3, $4, NOW())
       ON CONFLICT (role_id) DO UPDATE
         SET kms_collection_limit = EXCLUDED.kms_collection_limit,
             kms_sourcing_limit   = EXCLUDED.kms_sourcing_limit,
             location_enabled     = EXCLUDED.location_enabled,
             updated_at           = NOW()
       RETURNING *`,
      [role_id, collLimit, srcLimit, locEnabled]
    );
    res.json({
      success: true,
      data:    result.rows[0],
      message: 'Settings saved successfully',
    });
  } catch (err) {
    console.error('[EntityFeatureSettings] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to save settings' });
  }
});

module.exports = router;
