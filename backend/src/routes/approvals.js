// Unified Approval Queue — /api/approvals
//
// Aggregates pending items from all claim tables into one queue.
// Manager+ roles: [1, 2, 3, 18, 19]
//
//   GET  /pending?since=ISO             — full queue (polled every 2 min)
//   POST /:approval_id/approve          — approve any item
//   POST /:approval_id/reject           — reject any item (remarks required)
//   POST /:approval_id/flag-items       — flag individual line items
//
// approval_id format: "{type}:{source_id}"
//   types: expense | multi_city | sunday | air_travel
//          team_engagement | team_engagement_claim

const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const CAN_APPROVE = [1, 2, 3, 18, 19];

// SLA hours per claim type
const SLA_HOURS = {
  expense:              48,
  multi_city:           48,
  sunday:               12,
  air_travel:           24,
  team_engagement:      72,
  team_engagement_claim: 48,
};

function slaDeadline(submittedAt, type) {
  const hours = SLA_HOURS[type] ?? 48;
  const d     = new Date(submittedAt);
  d.setHours(d.getHours() + hours);
  return d;
}

function parseApprovalId(approvalId) {
  const idx  = approvalId.indexOf(':');
  const type = approvalId.substring(0, idx);
  const id   = parseInt(approvalId.substring(idx + 1));
  return { type, id };
}

// ── GET /api/approvals/pending ────────────────────────────────────────────────
router.get('/pending', async (req, res) => {
  const roleId = req.user.roleId ?? 0;
  if (!CAN_APPROVE.includes(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized to view approval queue' });
  }

  const since = req.query.since ? new Date(req.query.since) : null;
  const limit = Math.min(parseInt(req.query.limit ?? '100', 10), 500); // max 500
  const offset = Math.max(parseInt(req.query.offset ?? '0', 10), 0);
  
  const sinceClause = since ? `AND tpe.created_at > $1` : '';
  const sinceVal    = since ? [since] : [];
  const limitClause = ` LIMIT ${limit} OFFSET ${offset}`;

  try {
    // ── 1. Regular expenses (pending, all non-special zones) ─────────────────
    const expSql = `
      SELECT
        'expense:' || tpe.id  AS approval_id,
        'expense'             AS type,
        tpe.id                AS source_id,
        u.full_name           AS employee_name,
        r.name                AS designation,
        COALESCE(tpe.total_price, 0)  AS amount,
        tpe.expense_date,
        tpe.zone,
        tpe.description,
        tpe.created_at        AS submitted_at,
        NULL::text            AS extra_label
      FROM tp_expenses tpe
      JOIN users u ON u.id = tpe.user_id
      LEFT JOIN roles r ON r.id = u.role_id
      WHERE tpe.status = 'pending'
        AND tpe.zone NOT IN ('multi_city')
        AND (tpe.zone IS NULL OR tpe.zone != 'sunday_pending')
        ${sinceClause}
      ORDER BY tpe.created_at DESC
      LIMIT 100`;

    // ── 2. Multi-city personal vehicle ────────────────────────────────────────
    const mcSql = `
      SELECT
        'multi_city:' || tpe.id  AS approval_id,
        'multi_city'             AS type,
        tpe.id                   AS source_id,
        u.full_name              AS employee_name,
        r.name                   AS designation,
        COALESCE(tpe.total_price, tpe.sundry, 0)  AS amount,
        tpe.start_date           AS expense_date,
        'multi_city'             AS zone,
        tpe.description,
        tpe.created_at           AS submitted_at,
        NULL::text               AS extra_label
      FROM tp_expenses tpe
      JOIN users u ON u.id = tpe.user_id
      LEFT JOIN roles r ON r.id = u.role_id
      WHERE tpe.status  = 'pending'
        AND tpe.zone    = 'multi_city'
        ${sinceClause}
      ORDER BY tpe.created_at DESC
      LIMIT 100`;

    // ── 3. Sunday travel approvals ────────────────────────────────────────────
    const sunSql = `
      SELECT
        'sunday:' || tpe.id  AS approval_id,
        'sunday'             AS type,
        tpe.id               AS source_id,
        u.full_name          AS employee_name,
        r.name               AS designation,
        0::numeric           AS amount,
        tpe.expense_date,
        'sunday'             AS zone,
        tpe.description,
        tpe.created_at       AS submitted_at,
        NULL::text           AS extra_label
      FROM tp_expenses tpe
      JOIN users u ON u.id = tpe.user_id
      LEFT JOIN roles r ON r.id = u.role_id
      WHERE tpe.status = 'sunday_pending'
        ${sinceClause}
      ORDER BY tpe.created_at DESC
      LIMIT 100`;

    // ── 4. Air travel requests ────────────────────────────────────────────────
    const airSql = `
      SELECT
        'air_travel:' || atr.id  AS approval_id,
        'air_travel'             AS type,
        atr.id                   AS source_id,
        u.full_name              AS employee_name,
        r.name                   AS designation,
        0::numeric               AS amount,
        atr.travel_date          AS expense_date,
        'air_travel'             AS zone,
        atr.business_purpose     AS description,
        atr.created_at           AS submitted_at,
        atr.request_number       AS extra_label
      FROM air_travel_requests atr
      JOIN users u ON u.id = atr.employee_id
      LEFT JOIN roles r ON r.id = u.role_id
      WHERE atr.status IN ('pending', 'coo_review')
        ${since ? 'AND atr.created_at > $1' : ''}
      ORDER BY atr.created_at DESC
      LIMIT 100`;

    // ── 5. Team engagement pre-approvals ──────────────────────────────────────
    const teSql = `
      SELECT
        'team_engagement:' || tepa.id  AS approval_id,
        'team_engagement'              AS type,
        tepa.id                        AS source_id,
        u.full_name                    AS employee_name,
        r.name                         AS designation,
        COALESCE(tepa.estimated_amount, 0)  AS amount,
        tepa.engagement_date           AS expense_date,
        'team_engagement'              AS zone,
        tepa.purpose                   AS description,
        tepa.created_at                AS submitted_at,
        tepa.quarter                   AS extra_label
      FROM team_engagement_pre_approvals tepa
      JOIN users u ON u.id = tepa.employee_id
      LEFT JOIN roles r ON r.id = u.role_id
      WHERE tepa.status = 'pending'
        ${since ? 'AND tepa.created_at > $1' : ''}
      ORDER BY tepa.created_at DESC
      LIMIT 100`;

    // ── 6. Team engagement final claims ───────────────────────────────────────
    const tecSql = `
      SELECT
        'team_engagement_claim:' || tec.id  AS approval_id,
        'team_engagement_claim'             AS type,
        tec.id                              AS source_id,
        u.full_name                         AS employee_name,
        r.name                              AS designation,
        COALESCE(tec.final_amount, 0)       AS amount,
        tec.submitted_at                    AS expense_date,
        'team_engagement_claim'             AS zone,
        'Team engagement final claim'       AS description,
        tec.created_at                      AS submitted_at,
        tec.engagement_code                 AS extra_label
      FROM team_engagement_claims tec
      JOIN users u ON u.id = tec.employee_id
      LEFT JOIN roles r ON r.id = u.role_id
      WHERE tec.status = 'pending'
        ${since ? 'AND tec.created_at > $1' : ''}
      ORDER BY tec.created_at DESC
      LIMIT 100`;

    const [expRes, mcRes, sunRes, airRes, teRes, tecRes] = await Promise.all([
      pool.query(expSql, sinceVal),
      pool.query(mcSql,  sinceVal),
      pool.query(sunSql, sinceVal),
      pool.query(airSql, since ? [since] : []),
      pool.query(teSql,  since ? [since] : []),
      pool.query(tecSql, since ? [since] : []),
    ]);

    const all = [
      ...expRes.rows,
      ...mcRes.rows,
      ...sunRes.rows,
      ...airRes.rows,
      ...teRes.rows,
      ...tecRes.rows,
    ]
    .sort((a, b) => new Date(b.submitted_at) - new Date(a.submitted_at))
    .map(row => ({
      ...row,
      amount:       parseFloat(row.amount),
      sla_deadline: slaDeadline(row.submitted_at, row.type),
    }));

    res.json({ success: true, data: all, fetched_at: new Date() });
  } catch (err) {
    console.error('[Approvals] GET /pending error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch approval queue' });
  }
});

// ── POST /api/approvals/:approval_id/approve ──────────────────────────────────
router.post('/:approvalId/approve', async (req, res) => {
  const roleId = req.user.roleId ?? 0;
  if (!CAN_APPROVE.includes(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized to approve' });
  }

  const { type, id } = parseApprovalId(req.params.approvalId);
  const { remarks }  = req.body;

  try {
    let result;

    if (type === 'expense' || type === 'multi_city' || type === 'sunday') {
      const newStatus = type === 'sunday' ? 'approved' : 'approved';
      result = await pool.query(
        `UPDATE tp_expenses
            SET status = $1, approved_by = $2, approved_at = NOW(), updated_at = NOW()
          WHERE id = $3 AND status IN ('pending','sunday_pending')
          RETURNING id, status`,
        [newStatus, req.user.userId, id]
      );
    } else if (type === 'air_travel') {
      result = await pool.query(
        `UPDATE air_travel_requests
            SET status = 'approved', updated_at = NOW()
          WHERE id = $1 AND status IN ('pending','coo_review')
          RETURNING id, status`,
        [id]
      );
    } else if (type === 'team_engagement') {
      const quarter = (await pool.query(
        'SELECT quarter FROM team_engagement_pre_approvals WHERE id = $1', [id]
      )).rows[0]?.quarter ?? '';
      const code = `TE-${quarter}-${String(id).padStart(2, '0')}`;
      result = await pool.query(
        `UPDATE team_engagement_pre_approvals
            SET status = 'approved', engagement_code = $1,
                approver_notes = $2, approved_by = $3,
                approved_at = NOW(), updated_at = NOW()
          WHERE id = $4 AND status = 'pending'
          RETURNING id, status, engagement_code`,
        [code, remarks || null, req.user.userId, id]
      );
    } else if (type === 'team_engagement_claim') {
      result = await pool.query(
        `UPDATE team_engagement_claims
            SET status = 'approved', updated_at = NOW()
          WHERE id = $1 AND status = 'pending'
          RETURNING id, status`,
        [id]
      );
    } else {
      return res.status(400).json({ success: false, error: `Unknown approval type: ${type}` });
    }

    if (!result.rows.length) {
      return res.status(404).json({
        success: false,
        error: 'Item not found or already actioned',
      });
    }

    res.json({ success: true, data: result.rows[0], message: 'Approved successfully' });
  } catch (err) {
    console.error('[Approvals] POST /:approvalId/approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve' });
  }
});

// ── POST /api/approvals/:approval_id/reject ───────────────────────────────────
router.post('/:approvalId/reject', async (req, res) => {
  const roleId = req.user.roleId ?? 0;
  if (!CAN_APPROVE.includes(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized to reject' });
  }

  const { type, id } = parseApprovalId(req.params.approvalId);
  const { remarks }  = req.body;

  if (!remarks || remarks.trim().length < 10) {
    return res.status(400).json({
      success: false,
      error: 'Rejection remarks must be at least 10 characters',
    });
  }

  try {
    let result;

    if (type === 'expense' || type === 'multi_city' || type === 'sunday') {
      result = await pool.query(
        `UPDATE tp_expenses
            SET status = 'rejected', rejection_remarks = $1,
                approved_by = $2, updated_at = NOW()
          WHERE id = $3 AND status IN ('pending','sunday_pending')
          RETURNING id, status`,
        [remarks.trim(), req.user.userId, id]
      );
    } else if (type === 'air_travel') {
      result = await pool.query(
        `UPDATE air_travel_requests
            SET status = 'rejected', admin_notes = $1, updated_at = NOW()
          WHERE id = $2 AND status IN ('pending','coo_review')
          RETURNING id, status`,
        [remarks.trim(), id]
      );
    } else if (type === 'team_engagement') {
      result = await pool.query(
        `UPDATE team_engagement_pre_approvals
            SET status = 'rejected', rejection_reason = $1,
                rejected_at = NOW(), updated_at = NOW()
          WHERE id = $2 AND status = 'pending'
          RETURNING id, status`,
        [remarks.trim(), id]
      );
    } else if (type === 'team_engagement_claim') {
      result = await pool.query(
        `UPDATE team_engagement_claims
            SET status = 'rejected', updated_at = NOW()
          WHERE id = $1 AND status = 'pending'
          RETURNING id, status`,
        [id]
      );
    } else {
      return res.status(400).json({ success: false, error: `Unknown approval type: ${type}` });
    }

    if (!result.rows.length) {
      return res.status(404).json({
        success: false,
        error: 'Item not found or already actioned',
      });
    }

    res.json({ success: true, data: result.rows[0], message: 'Rejected successfully' });
  } catch (err) {
    console.error('[Approvals] POST /:approvalId/reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject' });
  }
});

// ── POST /api/approvals/:approval_id/flag-items ───────────────────────────────
router.post('/:approvalId/flag-items', async (req, res) => {
  const roleId = req.user.roleId ?? 0;
  if (!CAN_APPROVE.includes(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }

  const { type, id } = parseApprovalId(req.params.approvalId);
  const { flagged_items } = req.body;

  if (!Array.isArray(flagged_items) || flagged_items.length === 0) {
    return res.status(400).json({ success: false, error: 'flagged_items array is required' });
  }

  // Only expense-type items support line-item flagging
  if (!['expense', 'multi_city'].includes(type)) {
    return res.status(400).json({
      success: false,
      error: 'Line-item flagging is only supported for expense claims',
    });
  }

  try {
    // Merge flagged items into metadata JSONB
    await pool.query(
      `UPDATE tp_expenses
          SET metadata = COALESCE(metadata, '{}'::jsonb)
                         || jsonb_build_object('flagged_items', $1::jsonb),
              updated_at = NOW()
        WHERE id = $2`,
      [JSON.stringify(flagged_items), id]
    );

    res.json({ success: true, message: 'Items flagged successfully' });
  } catch (err) {
    console.error('[Approvals] POST /:approvalId/flag-items error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to flag items' });
  }
});

module.exports = router;
