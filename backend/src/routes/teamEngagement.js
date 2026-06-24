// Team Engagement Claim routes — /api/team-engagement
//
// Employee endpoints (Manager+ only: roleId in [1,2,3,18,19]):
//   GET  /quota?quarter=YYYY-Q#        — quota used/limit for the quarter
//   POST /pre-approval                 — submit pre-approval request
//   GET  /pre-approval/:id             — poll pre-approval status
//   POST /submit                       — submit final claim after approval
//
// Admin endpoints (roleId <= 2):
//   GET  /admin/list?status=&quarter=  — list all pre-approvals
//   PATCH /admin/pre-approval/:id/approve
//   PATCH /admin/pre-approval/:id/reject

const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// Eligible employee roles — Manager+
const MANAGER_ROLES = [1, 2, 3, 18, 19];

function currentQuarter() {
  const now = new Date();
  const q   = Math.ceil((now.getMonth() + 1) / 3);
  return `${now.getFullYear()}-Q${q}`;
}

function quarterToDateRange(quarter) {
  // quarter = "YYYY-Q#"
  const [yearStr, qStr] = quarter.split('-Q');
  const year = parseInt(yearStr);
  const q    = parseInt(qStr);
  const startMonth = (q - 1) * 3;          // 0-indexed month
  const endMonth   = startMonth + 2;
  const start = new Date(year, startMonth, 1);
  const end   = new Date(year, endMonth + 1, 0); // last day of end month
  return { start, end };
}

// ── GET /team-engagement/quota ────────────────────────────────────────────────
router.get('/quota', async (req, res) => {
  const userId = req.user.userId;
  const roleId = req.user.roleId ?? 0;

  if (!MANAGER_ROLES.includes(roleId)) {
    return res.json({ success: true, data: { eligible: false, used: 0, limit: 1 } });
  }

  const quarter = req.query.quarter || currentQuarter();
  try {
    const result = await pool.query(
      `SELECT COUNT(*) AS used
         FROM team_engagement_pre_approvals
        WHERE employee_id = $1
          AND quarter = $2
          AND status NOT IN ('rejected')`,
      [userId, quarter]
    );
    const used = parseInt(result.rows[0].used);
    res.json({ success: true, data: { eligible: true, used, limit: 1, quarter } });
  } catch (err) {
    console.error('[TeamEngagement] GET /quota error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch quota' });
  }
});

// ── POST /team-engagement/pre-approval ───────────────────────────────────────
router.post('/pre-approval', async (req, res) => {
  const userId = req.user.userId;
  const roleId = req.user.roleId ?? 0;

  if (!MANAGER_ROLES.includes(roleId)) {
    return res.status(403).json({
      success: false,
      error: 'Team engagement claims require Manager designation or above.',
    });
  }

  const { engagement_date, purpose, members, estimated_amount } = req.body;

  if (!engagement_date || !purpose || !members || !estimated_amount) {
    return res.status(400).json({
      success: false,
      error: 'engagement_date, purpose, members and estimated_amount are required',
    });
  }

  if (!Array.isArray(members) || members.length < 1) {
    return res.status(400).json({ success: false, error: 'At least one member is required' });
  }

  if (members.length > 20) {
    return res.status(400).json({ success: false, error: 'Maximum 20 members allowed' });
  }

  const amt = parseFloat(estimated_amount);
  const cap = members.length * 500;
  if (amt > cap) {
    return res.status(400).json({
      success: false,
      error: `Estimated amount exceeds cap of ₹${cap} (${members.length} × ₹500)`,
    });
  }

  const quarter = currentQuarter();

  try {
    // Quota check
    const quotaRes = await pool.query(
      `SELECT COUNT(*) AS used
         FROM team_engagement_pre_approvals
        WHERE employee_id = $1 AND quarter = $2 AND status NOT IN ('rejected')`,
      [userId, quarter]
    );
    if (parseInt(quotaRes.rows[0].used) >= 1) {
      return res.status(400).json({
        success: false,
        error: `Quota of 1 team engagement claim per quarter (${quarter}) already used.`,
      });
    }

    // Fetch company_id
    const uRow = await pool.query('SELECT company_id FROM users WHERE id = $1', [userId]);
    const companyId = uRow.rows[0]?.company_id ?? null;

    const ins = await pool.query(
      `INSERT INTO team_engagement_pre_approvals
         (employee_id, company_id, quarter, engagement_date, purpose, members, estimated_amount)
       VALUES ($1, $2, $3, $4::date, $5, $6, $7)
       RETURNING id, status, quarter, created_at`,
      [userId, companyId, quarter, engagement_date, purpose, members, amt]
    );

    res.status(201).json({ success: true, data: ins.rows[0] });
  } catch (err) {
    console.error('[TeamEngagement] POST /pre-approval error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit pre-approval' });
  }
});

// ── GET /team-engagement/pre-approval/:id ────────────────────────────────────
router.get('/pre-approval/:id', async (req, res) => {
  const userId = req.user.userId;
  try {
    const result = await pool.query(
      `SELECT tepa.*,
              u.full_name AS approver_name
         FROM team_engagement_pre_approvals tepa
         LEFT JOIN users u ON u.id = tepa.approved_by
        WHERE tepa.id = $1`,
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Pre-approval not found' });
    }
    const row = result.rows[0];
    if (row.employee_id !== userId && (req.user.roleId ?? 99) > 2) {
      return res.status(403).json({ success: false, error: 'Access denied' });
    }
    res.json({ success: true, data: row });
  } catch (err) {
    console.error('[TeamEngagement] GET /pre-approval/:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch pre-approval' });
  }
});

// ── POST /team-engagement/submit ──────────────────────────────────────────────
router.post('/submit', async (req, res) => {
  const userId = req.user.userId;
  const roleId = req.user.roleId ?? 0;

  if (!MANAGER_ROLES.includes(roleId)) {
    return res.status(403).json({ success: false, error: 'Not eligible for team engagement claims' });
  }

  const { engagement_code, bill_url, members_on_bill_confirmed, final_amount } = req.body;

  if (!engagement_code || !bill_url || !final_amount) {
    return res.status(400).json({
      success: false,
      error: 'engagement_code, bill_url and final_amount are required',
    });
  }

  if (!members_on_bill_confirmed) {
    return res.status(400).json({
      success: false,
      error: 'Please confirm that all members are noted on the bill',
    });
  }

  try {
    // Validate engagement_code belongs to this employee and is approved
    const preApproval = await pool.query(
      `SELECT id, employee_id, estimated_amount, status
         FROM team_engagement_pre_approvals
        WHERE engagement_code = $1`,
      [engagement_code]
    );

    if (!preApproval.rows.length) {
      return res.status(404).json({ success: false, error: 'Invalid engagement code' });
    }

    const pa = preApproval.rows[0];
    if (pa.employee_id !== userId) {
      return res.status(403).json({ success: false, error: 'Engagement code does not belong to you' });
    }
    if (pa.status !== 'approved') {
      return res.status(400).json({
        success: false,
        error: 'Pre-approval must be approved before submitting a claim',
      });
    }

    const finalAmt = parseFloat(final_amount);
    if (finalAmt > parseFloat(pa.estimated_amount)) {
      return res.status(400).json({
        success: false,
        error: `Final amount cannot exceed pre-approved amount of ₹${pa.estimated_amount}`,
      });
    }

    // Check no claim already submitted for this pre-approval
    const existing = await pool.query(
      `SELECT id FROM team_engagement_claims WHERE pre_approval_id = $1`,
      [pa.id]
    );
    if (existing.rows.length) {
      return res.status(400).json({ success: false, error: 'Claim already submitted for this pre-approval' });
    }

    const ins = await pool.query(
      `INSERT INTO team_engagement_claims
         (pre_approval_id, employee_id, engagement_code, bill_url,
          members_on_bill_confirmed, final_amount)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING id, engagement_code, final_amount, status, submitted_at`,
      [pa.id, userId, engagement_code, bill_url, true, finalAmt]
    );

    // Mark pre-approval as claimed
    await pool.query(
      `UPDATE team_engagement_pre_approvals SET status = 'claimed', updated_at = NOW() WHERE id = $1`,
      [pa.id]
    );

    res.status(201).json({ success: true, data: ins.rows[0] });
  } catch (err) {
    console.error('[TeamEngagement] POST /submit error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit claim' });
  }
});

// ── GET /team-engagement/admin/list ──────────────────────────────────────────
router.get('/admin/list', async (req, res) => {
  if ((req.user.roleId ?? 99) > 2) {
    return res.status(403).json({ success: false, error: 'Admin access required' });
  }
  const { status, quarter } = req.query;
  const conditions = [];
  const values     = [];
  if (status)  { conditions.push(`tepa.status = $${values.length + 1}`);  values.push(status);  }
  if (quarter) { conditions.push(`tepa.quarter = $${values.length + 1}`); values.push(quarter); }
  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
  try {
    const result = await pool.query(
      `SELECT tepa.*, u.full_name AS employee_name
         FROM team_engagement_pre_approvals tepa
         LEFT JOIN users u ON u.id = tepa.employee_id
         ${where}
         ORDER BY tepa.created_at DESC
         LIMIT 100`,
      values
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[TeamEngagement] GET /admin/list error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch list' });
  }
});

// ── PATCH /team-engagement/admin/pre-approval/:id/approve ────────────────────
router.patch('/admin/pre-approval/:id/approve', async (req, res) => {
  if ((req.user.roleId ?? 99) > 2) {
    return res.status(403).json({ success: false, error: 'Admin access required' });
  }
  const { approver_notes } = req.body;
  try {
    // Generate engagement code: TE-YYYY-Q#-padded_id
    const check = await pool.query(
      `SELECT id, quarter, status FROM team_engagement_pre_approvals WHERE id = $1`,
      [req.params.id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'Pre-approval not found' });
    }
    if (check.rows[0].status !== 'pending') {
      return res.status(400).json({ success: false, error: 'Pre-approval is not in pending state' });
    }
    const quarter = check.rows[0].quarter;                          // e.g. 2026-Q2
    const code    = `TE-${quarter}-${String(req.params.id).padStart(2, '0')}`;

    const result = await pool.query(
      `UPDATE team_engagement_pre_approvals
          SET status = 'approved', engagement_code = $2,
              approver_notes = $3, approved_by = $4,
              approved_at = NOW(), updated_at = NOW()
        WHERE id = $1
       RETURNING id, engagement_code, status, approved_at`,
      [req.params.id, code, approver_notes || null, req.user.userId]
    );
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TeamEngagement] PATCH /admin/pre-approval/:id/approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve' });
  }
});

// ── PATCH /team-engagement/admin/pre-approval/:id/reject ─────────────────────
router.patch('/admin/pre-approval/:id/reject', async (req, res) => {
  if ((req.user.roleId ?? 99) > 2) {
    return res.status(403).json({ success: false, error: 'Admin access required' });
  }
  const { rejection_reason } = req.body;
  try {
    const result = await pool.query(
      `UPDATE team_engagement_pre_approvals
          SET status = 'rejected', rejection_reason = $2,
              rejected_at = NOW(), updated_at = NOW()
        WHERE id = $1 AND status = 'pending'
       RETURNING id, status`,
      [req.params.id, rejection_reason || null]
    );
    if (!result.rows.length) {
      return res.status(400).json({ success: false, error: 'Pre-approval not found or not pending' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TeamEngagement] PATCH /admin/pre-approval/:id/reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject' });
  }
});

module.exports = router;
