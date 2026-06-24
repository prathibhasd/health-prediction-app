// Plant Warehouses — Logistic Admin (role_id=7)
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const LA_ROLES = [1, 7];
const canAccess = (roleId) => LA_ROLES.includes(roleId);

// ── GET /api/plant-warehouses/list ────────────────────────────────────────────
router.get('/list', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      `SELECT
          ROW_NUMBER() OVER (ORDER BY pw.id) AS sl_no,
          pw.id,
          pw.name                             AS warehouse_name,
          COALESCE(pw.city,     'N/A')        AS city,
          COALESCE(pw.state,    'N/A')        AS state,
          COALESCE(pw.pincode,  'N/A')        AS pincode,
          COALESCE(pw.mobile,   'N/A')        AS mobile,
          COALESCE(pw.email,    'N/A')        AS email,
          COALESCE(pw.total_boxes,  0)        AS total_boxes,
          COALESCE(pw.total_units,  0)        AS total_units,
          COALESCE(pw.total_litres, 0.00)     AS total_litres
       FROM plant_warehouses pw
       ORDER BY pw.id ASC`
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[PlantWarehouses] GET /list error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch plant warehouses' });
  }
});

// ── GET /api/plant-warehouses/transfer-details/:plantWarehouseId ──────────────
router.get('/transfer-details/:plantWarehouseId', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const { plantWarehouseId } = req.params;
  try {
    const [pwRes, detailRes] = await Promise.all([
      pool.query('SELECT name FROM plant_warehouses WHERE id = $1', [plantWarehouseId]),
      pool.query(
        `SELECT
            wt.id                                           AS transfer_id,
            cw.name                                         AS collection_warehouse,
            wt.total_boxes                                  AS boxes,
            wt.total_units                                  AS units,
            wt.total_litres                                 AS litres,
            TO_CHAR(wt.transfer_date, 'DD-MM-YYYY')        AS transfer_date
         FROM warehouse_transfers wt
         JOIN collection_warehouses cw ON cw.id = wt.collection_warehouse_id
         WHERE wt.plant_warehouse_id = $1
         ORDER BY wt.transfer_date DESC`,
        [plantWarehouseId]
      ),
    ]);

    const plantWarehouseName = pwRes.rows[0]?.name ?? 'Unknown';
    res.json({
      success: true,
      plant_warehouse_name: plantWarehouseName,
      data: detailRes.rows,
    });
  } catch (err) {
    console.error('[PlantWarehouses] GET /transfer-details error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch transfer details' });
  }
});

// ── DELETE /api/plant-warehouses/transfer/:transferId ─────────────────────────
// DB trigger `subtract_plant_warehouse_totals` automatically updates plant_warehouse totals
router.delete('/transfer/:transferId', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const { transferId } = req.params;
  try {
    const result = await pool.query(
      'DELETE FROM warehouse_transfers WHERE id = $1 RETURNING *',
      [transferId]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Transfer not found' });
    }
    res.json({ success: true, message: 'Transfer deleted successfully' });
  } catch (err) {
    console.error('[PlantWarehouses] DELETE /transfer error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete transfer' });
  }
});

module.exports = router;
