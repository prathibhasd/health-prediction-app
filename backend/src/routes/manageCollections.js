// Manage Collections — Logistic Admin (role_id=7) filtered view of tour_plans
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const LA_ROLES = [1, 7];
const canAccess = (roleId) => LA_ROLES.includes(roleId);

// ── POST /api/manage-collections/list ────────────────────────────────────────
// Body: { user_id?: number|null, month: "YYYY-MM" }
router.post('/list', async (req, res) => {
  if (!canAccess(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }

  const { user_id, month } = req.body;

  if (!month) {
    return res.status(400).json({ success: false, error: 'month is required (YYYY-MM)' });
  }

  try {
    const params = [month];
    let userFilter = '';
    if (user_id) {
      userFilter = `AND tp.user_id = $2`;
      params.push(user_id);
    }

    const result = await pool.query(
      `SELECT
          tp.id,
          u.full_name                              AS agent,
          tp.blood_bank_name,
          TO_CHAR(tp.plan_date, 'YYYY-MM-DD')     AS visit_date,
          COALESCE(tp.plan_time::text, 'N/A')      AS visit_time,
          tp.quantity,
          tp.status,
          'N/A'                                    AS pending_documents,
          COALESCE(tp.remarks, 'N/A')              AS remarks
       FROM tour_plans tp
       LEFT JOIN users u ON u.id = tp.user_id
       WHERE TO_CHAR(tp.plan_date, 'YYYY-MM') = $1
         AND tp.tour_plan_type IN (1, 3)
         ${userFilter}
       ORDER BY tp.id DESC`,
      params
    );

    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[ManageCollections] POST /list error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch collections' });
  }
});

module.exports = router;
