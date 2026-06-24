// Collection Warehouses — Logistic Admin (role_id=7)
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const LA_ROLES = [1, 7];
const canAccess = (roleId) => LA_ROLES.includes(roleId);

// ── GET /api/collection-warehouses/list ──────────────────────────────────────
router.get('/list', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      `SELECT
          ROW_NUMBER() OVER (ORDER BY w.id) AS sl_no,
          w.id,
          w.name                            AS warehouse_name,
          COALESCE(w.city,     'N/A')       AS city,
          COALESCE(w.state,    'N/A')       AS state,
          COALESCE(w.pincode,  'N/A')       AS pincode,
          COALESCE(w.mobile_no,'N/A')       AS mobile,
          COALESCE(w.email,    'N/A')       AS email,
          COALESCE(w.total_boxes,  0)       AS total_boxes,
          COALESCE(w.total_units,  0)       AS total_units,
          COALESCE(w.total_litres, 0.00)    AS total_litres
       FROM collection_warehouses w
       ORDER BY w.id ASC`
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[CollectionWarehouses] GET /list error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch warehouses' });
  }
});

// ── GET /api/collection-warehouses/tour-plan-details/:warehouseId ─────────────
// Must be before /:id style if we had one
router.get('/tour-plan-details/:warehouseId', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const { warehouseId } = req.params;
  try {
    const [wRes, detailRes] = await Promise.all([
      pool.query('SELECT name FROM collection_warehouses WHERE id = $1', [warehouseId]),
      pool.query(
        `SELECT
            TO_CHAR(tp.plan_date, 'YYYY-MM-DD')   AS visit_date,
            u.full_name                            AS employee_name,
            tp.blood_bank_name                     AS blood_bank,
            COALESCE(tp.num_boxes,  0)             AS no_of_boxes,
            COALESCE(tp.num_units,  0)             AS no_of_units,
            COALESCE(tp.num_litres, 0)             AS no_of_litres,
            TO_CHAR(cvd.created_at, 'YYYY-MM-DD')  AS date
         FROM tour_plans tp
         JOIN users u ON u.id = tp.user_id
         JOIN collection_vehicle_details cvd ON cvd.tour_plan_id = tp.id
         WHERE cvd.collection_warehouse_id = $1
         ORDER BY tp.plan_date DESC`,
        [warehouseId]
      ),
    ]);

    const warehouseName = wRes.rows[0]?.name ?? 'Unknown';
    res.json({
      success: true,
      warehouse_name: warehouseName,
      data: detailRes.rows,
    });
  } catch (err) {
    console.error('[CollectionWarehouses] GET /tour-plan-details error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch tour plan details' });
  }
});

// ── GET /api/collection-warehouses/transfer-stats/:warehouseId ───────────────
router.get('/transfer-stats/:warehouseId', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      `SELECT
          COALESCE(total_boxes,   0)    AS total_boxes,
          COALESCE(total_units,   0)    AS total_units,
          COALESCE(total_litres,  0.00) AS total_litres
       FROM collection_warehouses
       WHERE id = $1`,
      [req.params.warehouseId]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Warehouse not found' });
    }
    const row = result.rows[0];
    res.json({
      success: true,
      total_boxes:  parseInt(row.total_boxes)  || 0,
      total_units:  parseInt(row.total_units)  || 0,
      total_litres: parseFloat(row.total_litres) || 0,
    });
  } catch (err) {
    console.error('[CollectionWarehouses] GET /transfer-stats error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch transfer stats' });
  }
});

// ── POST /api/collection-warehouses/transfer ──────────────────────────────────
router.post('/transfer', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const {
    collection_warehouse_id,
    plant_warehouse_id,
    total_boxes,
    total_units,
    total_litres,
  } = req.body;

  if (!collection_warehouse_id || !plant_warehouse_id) {
    return res.status(400).json({
      success: false,
      error: 'collection_warehouse_id and plant_warehouse_id are required',
    });
  }
  if (total_boxes < 0 || total_units < 0 || total_litres < 0) {
    return res.status(400).json({
      success: false,
      error: 'Totals must be non-negative',
    });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Verify plant warehouse exists
    const pwCheck = await client.query(
      'SELECT id FROM plant_warehouses WHERE id = $1',
      [plant_warehouse_id]
    );
    if (!pwCheck.rows.length) {
      await client.query('ROLLBACK');
      return res.status(400).json({ success: false, error: 'Plant warehouse not found' });
    }

    await client.query(
      `INSERT INTO warehouse_transfers
         (collection_warehouse_id, plant_warehouse_id,
          total_boxes, total_units, total_litres)
       VALUES ($1, $2, $3, $4, $5)`,
      [collection_warehouse_id, plant_warehouse_id,
       total_boxes || 0, total_units || 0, total_litres || 0]
    );

    await client.query(
      `UPDATE collection_warehouses
          SET total_boxes  = 0,
              total_units  = 0,
              total_litres = 0.00,
              updated_at   = NOW()
        WHERE id = $1`,
      [collection_warehouse_id]
    );

    await client.query('COMMIT');
    res.json({ success: true, message: 'Transfer completed successfully' });
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('[CollectionWarehouses] POST /transfer error:', err.message);
    res.status(500).json({ success: false, error: 'Transfer failed' });
  } finally {
    client.release();
  }
});

module.exports = router;
