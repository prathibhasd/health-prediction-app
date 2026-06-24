// Collection Requests — Logistic Admin (role_id=7) view of tour_plans
// with collection_vehicle_details assignment
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const LA_ROLES = [1, 7]; // Super Admin + Logistic Admin
const canAccess = (roleId) => LA_ROLES.includes(roleId);

// ── GET /api/collection-requests/warehouses ───────────────────────────────────
// Must be before /:id
router.get('/warehouses', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      `SELECT id,
              CONCAT(name, ' (', city, ', ', pincode, ')') AS display_name
         FROM collection_warehouses
        ORDER BY name`
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[CollectionRequests] GET /warehouses error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch warehouses' });
  }
});

// ── GET /api/collection-requests/transport-partners ──────────────────────────
router.get('/transport-partners', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      `SELECT id, name FROM transport_partners WHERE is_active = true ORDER BY name`
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[CollectionRequests] GET /transport-partners error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch transport partners' });
  }
});

// ── GET /api/collection-requests/list ────────────────────────────────────────
router.get('/list', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const result = await pool.query(
      `SELECT
          ROW_NUMBER() OVER (ORDER BY tp.plan_date DESC, tp.id DESC) AS sl_no,
          tp.id,
          u.full_name                              AS executive,
          tp.blood_bank_name,
          TO_CHAR(tp.plan_date, 'YYYY-MM-DD')     AS visit_date,
          tp.plan_time                             AS visit_time,
          tp.quantity,
          tp.status,
          COALESCE(tp.remarks, 'N/A')              AS remarks,
          CASE WHEN cvd.id IS NOT NULL THEN true ELSE false END AS has_vehicle
       FROM tour_plans tp
       LEFT JOIN users u ON u.id = tp.user_id
       LEFT JOIN collection_vehicle_details cvd ON cvd.tour_plan_id = tp.id
       WHERE tp.tour_plan_type IN (1, 3)
       ORDER BY tp.plan_date DESC, tp.id DESC`
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[CollectionRequests] GET /list error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch collection requests' });
  }
});

// ── GET /api/collection-requests/detail/:id ──────────────────────────────────
router.get('/detail/:id', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const tpRes = await pool.query(
      `SELECT
          tp.id,
          tp.blood_bank_name,
          tp.city,
          TO_CHAR(tp.plan_date, 'YYYY-MM-DD')     AS visit_date,
          tp.plan_time                             AS visit_time,
          tp.quantity,
          tp.status,
          COALESCE(tp.remarks, 'N/A')              AS remarks,
          tp.rejection_remarks,
          u.full_name                              AS executive,
          u.employee_id                            AS executive_employee_id,
          COALESCE(r.name, u.role_name)            AS executive_role,
          cr.boxes_count,
          cr.transport_mode,
          cr.warehouse_name                        AS cr_warehouse_name,
          cr.total_invoice_price,
          cr.litres_collected,
          cvd.id                                   AS vehicle_detail_id,
          cvd.vehicle_number,
          cvd.driver_name,
          cvd.contact_number,
          cvd.email_id,
          cvd.alternate_mobile_no,
          cvd.remarks                              AS vehicle_remarks,
          cw.name                                  AS warehouse_name,
          tpart.name                               AS transport_partner_name
       FROM tour_plans tp
       LEFT JOIN users u ON u.id = tp.user_id
       LEFT JOIN roles r ON r.id = u.role_id
       LEFT JOIN collection_reports cr ON cr.tour_plan_id = tp.id
       LEFT JOIN collection_vehicle_details cvd ON cvd.tour_plan_id = tp.id
       LEFT JOIN collection_warehouses cw ON cw.id = cvd.collection_warehouse_id
       LEFT JOIN transport_partners tpart ON tpart.id = cvd.transport_partner_id
       WHERE tp.id = $1`,
      [req.params.id]
    );
    if (!tpRes.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found' });
    }
    res.json({ success: true, data: tpRes.rows[0] });
  } catch (err) {
    console.error('[CollectionRequests] GET /detail/:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch detail' });
  }
});

// ── POST /api/collection-requests/add-vehicle ────────────────────────────────
router.post('/add-vehicle', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  const {
    collection_request_id,
    collection_warehouse_id,
    transport_partner_id,
    vehicle_number,
    driver_name,
    contact_number,
    email_id,
    alternate_mobile_no,
    remarks,
  } = req.body;

  if (!collection_request_id || !vehicle_number || !driver_name || !contact_number) {
    return res.status(400).json({
      success: false,
      error: 'collection_request_id, vehicle_number, driver_name, contact_number are required',
    });
  }

  try {
    // Upsert: update if exists, insert if not
    const existing = await pool.query(
      'SELECT id FROM collection_vehicle_details WHERE tour_plan_id = $1',
      [collection_request_id]
    );

    let result;
    if (existing.rows.length) {
      result = await pool.query(
        `UPDATE collection_vehicle_details
            SET collection_warehouse_id = $1,
                transport_partner_id    = $2,
                vehicle_number          = $3,
                driver_name             = $4,
                contact_number          = $5,
                email_id                = $6,
                alternate_mobile_no     = $7,
                remarks                 = $8,
                updated_at              = NOW()
          WHERE tour_plan_id = $9
          RETURNING *`,
        [
          collection_warehouse_id || null,
          transport_partner_id    || null,
          vehicle_number.trim(),
          driver_name.trim(),
          contact_number.trim(),
          email_id            || null,
          alternate_mobile_no || null,
          remarks             || null,
          collection_request_id,
        ]
      );
    } else {
      result = await pool.query(
        `INSERT INTO collection_vehicle_details
           (tour_plan_id, collection_warehouse_id, transport_partner_id,
            vehicle_number, driver_name, contact_number,
            email_id, alternate_mobile_no, remarks)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
         RETURNING *`,
        [
          collection_request_id,
          collection_warehouse_id || null,
          transport_partner_id    || null,
          vehicle_number.trim(),
          driver_name.trim(),
          contact_number.trim(),
          email_id            || null,
          alternate_mobile_no || null,
          remarks             || null,
        ]
      );
    }

    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[CollectionRequests] POST /add-vehicle error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to save vehicle details' });
  }
});

module.exports = router;
