// COO Approval Queue — /api/approvals/coo-pending (+ coo-approve / coo-reject)
//
// COO roles: [1, 2, 3]  (Super Admin, Company Admin, Director)
//
// Tabs / item types returned:
//   urgent_air        — air_travel_requests where coo_approval_required = true
//   sunday_travel     — tp_expenses where status = 'sunday_pending'
//   late_submission   — late_submission_requests where status = 'pending'
//   team_engagement   — team_engagement_pre_approvals where status = 'pending'
//
// Risk flags computed server-side per employee:
//   urgent_air:       > 2 urgent air requests in last 90 days
//   sunday_travel:    > 3 Sunday claims in last 30 days
//   late_submission:  > 1 late submission in last 180 days
//   team_engagement:  estimated_amount > team_size × 400 (>80% of cap)

const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const COO_ROLES = [1, 2, 3];
const SLA = { urgent_air: 12, sunday_travel: 24, late_submission: 72, team_engagement: 48 };

function slaDeadline(submittedAt, type) {
  const d = new Date(submittedAt);
  d.setHours(d.getHours() + (SLA[type] ?? 48));
  return d;
}

function parseApprovalId(id) {
  const idx  = id.indexOf(':');
  const type = id.substring(0, idx);
  const sid  = parseInt(id.substring(idx + 1));
  return { type, id: sid };
}

// ── GET /api/approvals/coo-pending ───────────────────────────────────────────
router.get('/coo-pending', async (req, res) => {
  if (!COO_ROLES.includes(req.user.roleId ?? 0)) {
    return res.status(403).json({ success: false, error: 'COO access required' });
  }

  try {
    // ── 0. Air Ticket Requests (NEW - Urgent Travel) ────────────────────────
    const ticketRows = await pool.query(`
      SELECT
        'air_ticket_request:' || atr.id   AS approval_id,
        'air_ticket_request'              AS type,
        atr.id                            AS source_id,
        TRUE                              AS urgency,
        u.full_name                       AS employee_name,
        r.name                            AS designation,
        mgr.full_name                     AS manager_name,
        0::numeric                        AS amount,
        atr.created_at                    AS submitted_at,
        atr.trip_type,
        atr.purpose,
        atr.justification,
        atr.urgent_justification,
        atr.manager_approved
      FROM air_ticket_requests atr
      JOIN  users u    ON u.id  = atr.employee_id
      LEFT JOIN roles r ON r.id = u.role_id
      LEFT JOIN users mgr ON mgr.id = u.manager_id
      WHERE atr.status = 'pending_coo' AND atr.is_urgent = TRUE
      ORDER BY atr.created_at ASC
    `);

    // ── 1. Urgent air travel ──────────────────────────────────────────────────
    const airRows = await pool.query(`
      SELECT
        'urgent_air:' || atr.id          AS approval_id,
        'urgent_air'                      AS type,
        atr.id                            AS source_id,
        atr.is_urgent                     AS urgency,
        u.full_name                       AS employee_name,
        r.name                            AS designation,
        mgr.full_name                     AS manager_name,
        0::numeric                        AS amount,
        atr.created_at                    AS submitted_at,
        atr.request_number,
        atr.destination_city,
        atr.travel_date,
        atr.return_date,
        atr.business_purpose,
        atr.dismissed_flags
      FROM air_travel_requests atr
      JOIN  users u    ON u.id  = atr.employee_id
      LEFT JOIN roles r ON r.id = u.role_id
      LEFT JOIN users mgr ON mgr.id = u.manager_id
      WHERE atr.coo_approval_required = true
        AND atr.status IN ('pending','coo_review')
      ORDER BY atr.is_urgent DESC, atr.created_at ASC
    `);

    // ── 2. Sunday travel ──────────────────────────────────────────────────────
    const sunRows = await pool.query(`
      SELECT
        'sunday_travel:' || tpe.id        AS approval_id,
        'sunday_travel'                   AS type,
        tpe.id                            AS source_id,
        true                              AS urgency,
        u.full_name                       AS employee_name,
        r.name                            AS designation,
        mgr.full_name                     AS manager_name,
        0::numeric                        AS amount,
        tpe.created_at                    AS submitted_at,
        tpe.expense_date                  AS travel_date,
        tpe.description,
        tpe.metadata->>'dismissed_flags'  AS dismissed_flags_raw
      FROM tp_expenses tpe
      JOIN  users u    ON u.id  = tpe.user_id
      LEFT JOIN roles r ON r.id = u.role_id
      LEFT JOIN users mgr ON mgr.id = u.manager_id
      WHERE tpe.status = 'sunday_pending'
      ORDER BY tpe.created_at ASC
    `);

    // ── 3. Late submission requests ───────────────────────────────────────────
    const lateRows = await pool.query(`
      SELECT
        'late_submission:' || lsr.id      AS approval_id,
        'late_submission'                 AS type,
        lsr.id                            AS source_id,
        false                             AS urgency,
        u.full_name                       AS employee_name,
        r.name                            AS designation,
        mgr.full_name                     AS manager_name,
        0::numeric                        AS amount,
        lsr.created_at                    AS submitted_at,
        lsr.month,
        lsr.reason,
        lsr.dismissed_flags
      FROM late_submission_requests lsr
      JOIN  users u    ON u.id  = lsr.employee_id
      LEFT JOIN roles r ON r.id = u.role_id
      LEFT JOIN users mgr ON mgr.id = u.manager_id
      WHERE lsr.status = 'pending'
      ORDER BY lsr.created_at ASC
    `);

    // ── 4. Team engagement pre-approvals ──────────────────────────────────────
    const teRows = await pool.query(`
      SELECT
        'team_engagement:' || tepa.id     AS approval_id,
        'team_engagement'                 AS type,
        tepa.id                           AS source_id,
        false                             AS urgency,
        u.full_name                       AS employee_name,
        r.name                            AS designation,
        mgr.full_name                     AS manager_name,
        COALESCE(tepa.estimated_amount,0) AS amount,
        tepa.created_at                   AS submitted_at,
        tepa.quarter,
        tepa.engagement_date,
        tepa.purpose,
        tepa.members,
        tepa.estimated_amount,
        tepa.dismissed_flags
      FROM team_engagement_pre_approvals tepa
      JOIN  users u    ON u.id  = tepa.employee_id
      LEFT JOIN roles r ON r.id = u.role_id
      LEFT JOIN users mgr ON mgr.id = u.manager_id
      WHERE tepa.status = 'pending'
      ORDER BY tepa.created_at ASC
    `);

    // ── Risk flags ────────────────────────────────────────────────────────────
    async function airRiskFlags(employeeId) {
      const r = await pool.query(
        `SELECT COUNT(*) AS cnt FROM air_travel_requests
          WHERE employee_id = $1 AND is_urgent = true
            AND created_at > NOW() - INTERVAL '90 days'`,
        [employeeId]
      );
      const cnt = parseInt(r.rows[0].cnt);
      if (cnt > 2) return [`${cnt}rd urgent air request this quarter`];
      return [];
    }

    async function sunRiskFlags(employeeId) {
      const r = await pool.query(
        `SELECT COUNT(*) AS cnt FROM tp_expenses
          WHERE user_id = $1 AND status = 'sunday_pending'
            AND created_at > NOW() - INTERVAL '30 days'`,
        [employeeId]
      );
      const cnt = parseInt(r.rows[0].cnt);
      if (cnt > 3) return [`${cnt} Sunday travel requests in last 30 days`];
      return [];
    }

    async function lateRiskFlags(employeeId) {
      const r = await pool.query(
        `SELECT COUNT(*) AS cnt FROM late_submission_requests
          WHERE employee_id = $1
            AND created_at > NOW() - INTERVAL '180 days'`,
        [employeeId]
      );
      const cnt = parseInt(r.rows[0].cnt);
      if (cnt > 1) return [`${cnt} late submission requests in last 6 months`];
      return [];
    }

    function teRiskFlags(row) {
      const flags = [];
      const members = Array.isArray(row.members) ? row.members.length : 0;
      const cap     = members * 500;
      const amt     = parseFloat(row.estimated_amount ?? 0);
      if (cap > 0 && amt / cap > 0.80) {
        flags.push(`Claiming ₹${amt} of ₹${cap} cap (${Math.round(amt / cap * 100)}%)`);
      }
      return flags;
    }

    // Build enriched lists in parallel
    const [ticketEnriched, airEnriched, sunEnriched, lateEnriched, teEnriched] = await Promise.all([
      Promise.all(ticketRows.rows.map(async row => {
        return {
          ...row,
          risk_flags: [],
          dismissed_flags: null,
          sla_deadline: slaDeadline(row.submitted_at, 'urgent_air'),
          details: {
            trip_type:             row.trip_type,
            purpose:               row.purpose,
            justification:         row.justification,
            urgent_justification:  row.urgent_justification,
            manager_approved:      row.manager_approved,
          },
        };
      })),
      Promise.all(airRows.rows.map(async row => {
        const flags    = await airRiskFlags(row.source_id);
        const dismissed = row.dismissed_flags ? JSON.parse(row.dismissed_flags) : null;
        return {
          ...row,
          risk_flags: flags,
          dismissed_flags: dismissed,
          sla_deadline: slaDeadline(row.submitted_at, 'urgent_air'),
          details: {
            request_number:  row.request_number,
            destination:     row.destination_city,
            travel_date:     row.travel_date,
            return_date:     row.return_date,
            purpose:         row.business_purpose,
          },
        };
      })),
      Promise.all(sunRows.rows.map(async row => {
        const flags = await sunRiskFlags(row.source_id);
        return {
          ...row,
          risk_flags: flags,
          dismissed_flags: null,
          sla_deadline: slaDeadline(row.submitted_at, 'sunday_travel'),
          details: {
            travel_date: row.travel_date,
            description: row.description,
          },
        };
      })),
      Promise.all(lateRows.rows.map(async row => {
        const flags = await lateRiskFlags(row.source_id);
        const dismissed = row.dismissed_flags
            ? (typeof row.dismissed_flags === 'string'
                  ? JSON.parse(row.dismissed_flags)
                  : row.dismissed_flags)
            : null;
        return {
          ...row,
          risk_flags: flags,
          dismissed_flags: dismissed,
          sla_deadline: slaDeadline(row.submitted_at, 'late_submission'),
          details: {
            month:  row.month,
            reason: row.reason,
          },
        };
      })),
      Promise.all(teRows.rows.map(async row => {
        const flags     = teRiskFlags(row);
        const dismissed = row.dismissed_flags
            ? (typeof row.dismissed_flags === 'string'
                  ? JSON.parse(row.dismissed_flags)
                  : row.dismissed_flags)
            : null;
        return {
          ...row,
          risk_flags: flags,
          dismissed_flags: dismissed,
          sla_deadline: slaDeadline(row.submitted_at, 'team_engagement'),
          details: {
            quarter:         row.quarter,
            engagement_date: row.engagement_date,
            purpose:         row.purpose,
            members:         row.members,
            estimated_amount: row.estimated_amount,
          },
        };
      })),
    ]);

    res.json({
      success: true,
      data: {
        air_ticket_request: ticketEnriched,
        urgent_air:      airEnriched,
        sunday_travel:   sunEnriched,
        late_submission: lateEnriched,
        team_engagement: teEnriched,
      },
    });
  } catch (err) {
    console.error('[COOApprovals] GET /coo-pending error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to load COO queue' });
  }
});

// ── POST /api/approvals/:approvalId/coo-approve ───────────────────────────────
router.post('/:approvalId/coo-approve', async (req, res) => {
  if (!COO_ROLES.includes(req.user.roleId ?? 0)) {
    return res.status(403).json({ success: false, error: 'COO access required' });
  }

  const { type, id } = parseApprovalId(req.params.approvalId);
  const { remarks }  = req.body;

  try {
    let data;

    if (type === 'air_ticket_request') {
      // Approve urgent air ticket request - move to pending_admin
      const r = await pool.query(
        `UPDATE air_ticket_requests
            SET status              = 'pending_admin',
                coo_approved        = TRUE,
                coo_id              = $1,
                coo_approval_date   = NOW(),
                coo_remarks         = $2,
                updated_at          = NOW()
          WHERE id = $3 AND status = 'pending_coo' AND is_urgent = TRUE
          RETURNING id, status, trip_type, purpose`,
        [req.user.userId, remarks || null, id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else if (type === 'urgent_air') {
      const r = await pool.query(
        `UPDATE air_travel_requests
            SET status     = 'approved',
                coo_remarks = $1,
                updated_at = NOW()
          WHERE id = $2 AND status IN ('pending','coo_review')
          RETURNING id, status, request_number`,
        [remarks || null, id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
      // TODO: push FCM to HO Admin to book ticket (FCM integration pending)
    } else if (type === 'sunday_travel') {
      const r = await pool.query(
        `UPDATE tp_expenses
            SET status      = 'approved',
                approved_by = $1,
                approved_at = NOW(),
                updated_at  = NOW()
          WHERE id = $2 AND status = 'sunday_pending'
          RETURNING id, status`,
        [req.user.userId, id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else if (type === 'late_submission') {
      const r = await pool.query(
        `UPDATE late_submission_requests
            SET status      = 'approved',
                approved_by = $1,
                approved_at = NOW(),
                updated_at  = NOW()
          WHERE id = $2 AND status = 'pending'
          RETURNING id, status, employee_id, month`,
        [req.user.userId, id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
      // Approval unlocks the month for expense submission in the app
      // (client checks late_submission_requests.status = 'approved' for the month)
    } else if (type === 'team_engagement') {
      // Fetch quarter for engagement code
      const qRow = await pool.query(
        'SELECT quarter FROM team_engagement_pre_approvals WHERE id = $1', [id]
      );
      const quarter = qRow.rows[0]?.quarter ?? 'UNKNOWN';
      const code    = `TE-${quarter}-${String(id).padStart(2, '0')}`;

      const r = await pool.query(
        `UPDATE team_engagement_pre_approvals
            SET status         = 'approved',
                engagement_code = $1,
                approver_notes  = $2,
                approved_by     = $3,
                approved_at     = NOW(),
                updated_at      = NOW()
          WHERE id = $4 AND status = 'pending'
          RETURNING id, status, engagement_code`,
        [code, remarks || null, req.user.userId, id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else {
      return res.status(400).json({ success: false, error: `Unknown type: ${type}` });
    }

    res.json({ success: true, data, message: 'COO approval granted' });
  } catch (err) {
    console.error('[COOApprovals] POST /:id/coo-approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve' });
  }
});

// ── POST /api/approvals/:approvalId/coo-reject ────────────────────────────────
router.post('/:approvalId/coo-reject', async (req, res) => {
  if (!COO_ROLES.includes(req.user.roleId ?? 0)) {
    return res.status(403).json({ success: false, error: 'COO access required' });
  }

  const { type, id } = parseApprovalId(req.params.approvalId);
  const { remarks }  = req.body;

  // Remarks mandatory for COO rejections (audit requirement)
  if (!remarks || remarks.trim().length < 10) {
    return res.status(400).json({
      success: false,
      error: 'COO rejection requires at least 10 characters of remarks (audit requirement)',
    });
  }

  try {
    let data;

    if (type === 'air_ticket_request') {
      // Reject urgent air ticket request
      const r = await pool.query(
        `UPDATE air_ticket_requests
            SET status              = 'rejected',
                coo_approved        = FALSE,
                coo_id              = $1,
                coo_approval_date   = NOW(),
                coo_remarks         = $2,
                updated_at          = NOW()
          WHERE id = $3 AND status = 'pending_coo' AND is_urgent = TRUE
          RETURNING id, status`,
        [req.user.userId, remarks.trim(), id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else if (type === 'urgent_air') {
      const r = await pool.query(
        `UPDATE air_travel_requests
            SET status      = 'rejected',
                admin_notes = $1,
                coo_remarks = $1,
                updated_at  = NOW()
          WHERE id = $2 AND status IN ('pending','coo_review')
          RETURNING id, status`,
        [remarks.trim(), id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else if (type === 'sunday_travel') {
      const r = await pool.query(
        `UPDATE tp_expenses
            SET status            = 'rejected',
                rejection_remarks = $1,
                approved_by       = $2,
                updated_at        = NOW()
          WHERE id = $3 AND status = 'sunday_pending'
          RETURNING id, status`,
        [remarks.trim(), req.user.userId, id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else if (type === 'late_submission') {
      const r = await pool.query(
        `UPDATE late_submission_requests
            SET status           = 'rejected',
                rejection_reason = $1,
                updated_at       = NOW()
          WHERE id = $2 AND status = 'pending'
          RETURNING id, status`,
        [remarks.trim(), id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else if (type === 'team_engagement') {
      const r = await pool.query(
        `UPDATE team_engagement_pre_approvals
            SET status           = 'rejected',
                rejection_reason = $1,
                rejected_at      = NOW(),
                updated_at       = NOW()
          WHERE id = $2 AND status = 'pending'
          RETURNING id, status`,
        [remarks.trim(), id]
      );
      if (!r.rows.length) {
        return res.status(404).json({ success: false, error: 'Not found or already actioned' });
      }
      data = r.rows[0];
    } else {
      return res.status(400).json({ success: false, error: `Unknown type: ${type}` });
    }

    res.json({ success: true, data, message: 'COO rejection recorded' });
  } catch (err) {
    console.error('[COOApprovals] POST /:id/coo-reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject' });
  }
});

// ── PATCH /api/approvals/:approvalId/dismiss-flag ─────────────────────────────
router.patch('/:approvalId/dismiss-flag', async (req, res) => {
  if (!COO_ROLES.includes(req.user.roleId ?? 0)) {
    return res.status(403).json({ success: false, error: 'COO access required' });
  }

  const { type, id } = parseApprovalId(req.params.approvalId);
  const { reason }   = req.body;

  if (!reason || !reason.trim()) {
    return res.status(400).json({ success: false, error: 'Dismiss reason is required' });
  }

  const flagDismissal = JSON.stringify({
    dismissed_by: req.user.userId,
    reason:       reason.trim(),
    dismissed_at: new Date().toISOString(),
  });

  try {
    if (type === 'air_ticket_request') {
      await pool.query(
        `UPDATE air_ticket_requests 
            SET coo_remarks = coo_remarks || E'\n[FLAGGED DISMISSED: ' || $1 || ']'
          WHERE id = $2`,
        [reason.trim(), id]
      );
    } else if (type === 'urgent_air') {
      await pool.query(
        `UPDATE air_travel_requests SET dismissed_flags = $1::jsonb WHERE id = $2`,
        [flagDismissal, id]
      );
    } else if (type === 'sunday_travel') {
      await pool.query(
        `UPDATE tp_expenses
            SET metadata = COALESCE(metadata,'{}') || jsonb_build_object('dismissed_flags',$1)
          WHERE id = $2`,
        [flagDismissal, id]
      );
    } else if (type === 'late_submission') {
      await pool.query(
        `UPDATE late_submission_requests SET dismissed_flags = $1::jsonb WHERE id = $2`,
        [flagDismissal, id]
      );
    } else if (type === 'team_engagement') {
      await pool.query(
        `UPDATE team_engagement_pre_approvals SET dismissed_flags = $1::jsonb WHERE id = $2`,
        [flagDismissal, id]
      );
    }

    res.json({ success: true, message: 'Flag dismissed' });
  } catch (err) {
    console.error('[COOApprovals] PATCH /:id/dismiss-flag error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to dismiss flag' });
  }
});

// ── POST /api/approvals/late-submission/request ───────────────────────────────
// Agent requests late submission for a past month
router.post('/late-submission/request', async (req, res) => {
  const userId = req.user.userId;
  const { month, reason } = req.body;

  if (!month || !reason || reason.trim().length < 10) {
    return res.status(400).json({
      success: false,
      error: 'month and reason (min 10 chars) are required',
    });
  }

  // Month must be in the past
  const [y, m] = month.split('-').map(Number);
  const now    = new Date();
  const reqMon = new Date(y, m - 1, 1);
  if (reqMon >= new Date(now.getFullYear(), now.getMonth(), 1)) {
    return res.status(400).json({
      success: false,
      error: 'Late submission requests are only for past months',
    });
  }

  try {
    const uRow = await pool.query(
      'SELECT company_id FROM users WHERE id = $1', [userId]
    );
    const companyId = uRow.rows[0]?.company_id ?? null;

    const r = await pool.query(
      `INSERT INTO late_submission_requests (employee_id, company_id, month, reason)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (employee_id, month)
       DO UPDATE SET reason = EXCLUDED.reason, status = 'pending',
                     rejection_reason = NULL, updated_at = NOW()
       RETURNING id, month, status, created_at`,
      [userId, companyId, month, reason.trim()]
    );

    res.status(201).json({ success: true, data: r.rows[0] });
  } catch (err) {
    console.error('[COOApprovals] POST /late-submission/request error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit request' });
  }
});

module.exports = router;
