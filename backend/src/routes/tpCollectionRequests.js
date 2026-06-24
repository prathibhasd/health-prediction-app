// TP Collection Requests — Company Admin view of all tour plans
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const CA_ROLE = 2;
const ADMIN_ROLES = [1, 2, 3];
const canView = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/tp-collection-requests ──────────────────────────────────────────
// CA / Admin: paginated list of all tour plans with agent + collection info
router.get('/', async (req, res) => {
  if (!canView(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }

  const {
    userId: queryUserId,
    month,
    status,
    page  = '1',
    limit = '10',
  } = req.query;

  const pageNum  = Math.max(1, parseInt(page)  || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 10));
  const offset   = (pageNum - 1) * limitNum;

  const conditions = [];
  const params     = [];
  let   idx        = 1;

  if (queryUserId) {
    conditions.push(`tp.user_id = $${idx++}`);
    params.push(queryUserId);
  }
  if (month) {
    conditions.push(`TO_CHAR(tp.plan_date, 'YYYY-MM') = $${idx++}`);
    params.push(month);
  }
  if (status) {
    conditions.push(`tp.status = $${idx++}`);
    params.push(status);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

  try {
    const [dataRes, countRes] = await Promise.all([
      pool.query(
        `SELECT
            tp.id,
            tp.blood_bank_name,
            tp.city,
            TO_CHAR(tp.plan_date, 'YYYY-MM-DD')  AS plan_date,
            tp.status,
            tp.tour_plan_type,
            tp.quantity,
            tp.plan_time,
            tp.remarks,
            tp.rejection_remarks,
            tp.submitted_at,
            tp.approved_at,
            tp.created_at,
            tp.updated_at,
            tp.user_id                            AS agent_id,
            u.full_name                           AS agent_name,
            u.employee_id                         AS agent_employee_id,
            COALESCE(r.name, u.role_name)         AS agent_role,
            COALESCE(tpt.label, tp.tour_plan_type::text) AS tp_type_label,
            tpt.color                             AS tp_type_color,
            cb.full_name                          AS created_by_name,
            cr.id                                 AS collection_report_id,
            cr.boxes_count,
            cr.transport_mode,
            cr.warehouse_name,
            cr.total_invoice_price
         FROM tour_plans tp
         LEFT JOIN users u             ON u.id  = tp.user_id
         LEFT JOIN roles r             ON r.id  = u.role_id
         LEFT JOIN tour_plan_types tpt ON tpt.id = tp.tour_plan_type
         LEFT JOIN users cb            ON cb.id = tp.created_by
         LEFT JOIN collection_reports cr ON cr.tour_plan_id = tp.id
         ${where}
         ORDER BY tp.plan_date DESC, tp.created_at DESC
         LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COUNT(*)
           FROM tour_plans tp
           ${where}`,
        params
      ),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: {
        requests: dataRes.rows,
        pagination: {
          page:  pageNum,
          limit: limitNum,
          total,
          pages: Math.ceil(total / limitNum),
        },
      },
    });
  } catch (err) {
    console.error('[TpCollectionRequests] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch collection requests' });
  }
});

// ── GET /api/tp-collection-requests/:id ──────────────────────────────────────
// Full detail for one tour plan including visits and transport
router.get('/:id', async (req, res) => {
  if (!canView(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    const tpRes = await pool.query(
      `SELECT
          tp.*,
          TO_CHAR(tp.plan_date, 'YYYY-MM-DD')       AS plan_date_fmt,
          u.full_name                                AS agent_name,
          u.employee_id                              AS agent_employee_id,
          COALESCE(r.name, u.role_name)              AS agent_role,
          COALESCE(tpt.label, tp.tour_plan_type::text) AS tp_type_label,
          tpt.color                                  AS tp_type_color,
          cb.full_name                               AS created_by_name,
          cr.id                                      AS collection_report_id,
          cr.boxes_count,
          cr.transport_mode,
          cr.courier_name,
          cr.warehouse_name,
          cr.total_invoice_price,
          cr.contact_person,
          cr.contact_phone,
          cr.litres_collected,
          cr.total_plasma_value
       FROM tour_plans tp
       LEFT JOIN users u             ON u.id  = tp.user_id
       LEFT JOIN roles r             ON r.id  = u.role_id
       LEFT JOIN tour_plan_types tpt ON tpt.id = tp.tour_plan_type
       LEFT JOIN users cb            ON cb.id  = tp.created_by
       LEFT JOIN collection_reports cr ON cr.tour_plan_id = tp.id
      WHERE tp.id = $1`,
      [req.params.id]
    );

    if (!tpRes.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found' });
    }

    // Visits sub-records
    const visitsRes = await pool.query(
      `SELECT id, blood_bank_name, city, visit_date, status, remarks
         FROM tour_plan_visits
        WHERE tour_plan_id = $1
        ORDER BY visit_date`,
      [req.params.id]
    ).catch(() => ({ rows: [] }));

    // TP Expenses linked to this plan
    const expRes = await pool.query(
      `SELECT id, expense_date, total_price, status
         FROM tp_expenses
        WHERE tour_plan_id = $1
        ORDER BY expense_date`,
      [req.params.id]
    ).catch(() => ({ rows: [] }));

    res.json({
      success: true,
      data: {
        ...tpRes.rows[0],
        visits:   visitsRes.rows,
        expenses: expRes.rows,
      },
    });
  } catch (err) {
    console.error('[TpCollectionRequests] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch tour plan detail' });
  }
});

module.exports = router;
