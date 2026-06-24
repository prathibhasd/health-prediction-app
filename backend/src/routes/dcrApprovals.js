// DCR Approvals — two-level workflow (manager_status → ca_status)
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

// All DCR routes require authentication
router.use(authenticate);

// ── Role check helpers ────────────────────────────────────────────────────────
// RBE=6, Supervisor=18, AsstManager=19, CompanyAdmin=2, SuperAdmin=1
function isManagerOrAdmin(roleId) {
  return [1, 2, 6, 18, 19].includes(roleId);
}
function isManagerLevel(roleId) {
  return [1, 6, 18, 19].includes(roleId);
}
function isCaLevel(roleId) {
  return roleId === 1 || roleId === 2;
}

// ── GET /api/dcr-approvals ────────────────────────────────────────────────────
// Query params: status, dateFrom, dateTo, page, limit, search
// Managers see all DCRs; agents see only their own.
router.get('/', async (req, res) => {
  const { status, dateFrom, dateTo, search, page = '1', limit = '20' } = req.query;
  const userId  = req.user.userId;
  const roleId  = req.user.roleId;

  const pageNum  = Math.max(1, parseInt(page)  || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 20));
  const offset   = (pageNum - 1) * limitNum;

  const conditions = [];
  const params     = [];
  let   idx        = 1;

  // Scope: managers see all DCRs for their agents, agents see only their own
  if (!isManagerOrAdmin(roleId)) {
    conditions.push(`d.agent_id = $${idx++}`);
    params.push(userId);
  }

  if (status && ['pending', 'submitted', 'approved', 'rejected'].includes(status)) {
    conditions.push(`d.status = $${idx++}`);
    params.push(status);
  }
  if (dateFrom) {
    conditions.push(`d.submission_date >= $${idx++}`);
    params.push(dateFrom);
  }
  if (dateTo) {
    conditions.push(`d.submission_date <= $${idx++}`);
    params.push(dateTo);
  }
  if (search) {
    conditions.push(`a.full_name ILIKE $${idx++}`);
    params.push(`%${search}%`);
  }

  const where = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

  try {
    const baseFrom = `
      FROM dcr_submissions d
      JOIN users a            ON a.id = d.agent_id
      LEFT JOIN users m       ON m.id = d.manager_id
      LEFT JOIN tour_plans tp ON tp.id = d.tour_plan_id
    `;

    const [dataRes, countRes, countsRes] = await Promise.all([
      pool.query(
        `SELECT
            d.id, d.status, d.submission_date, d.submitted_at,
            d.blood_bank_count, d.total_visits,
            d.approved_at, d.rejected_at, d.rejection_remarks,
            d.reviewed_at, d.tour_plan_id,
            d.visit_date,
            d.manager_status, d.manager_remarks, d.manager_status_at,
            d.ca_status,      d.ca_remarks,      d.ca_status_at,
            a.id          AS agent_id,
            a.full_name   AS agent_name,
            a.username    AS agent_username,
            m.id          AS manager_id,
            m.full_name   AS manager_name,
            mgr_u.full_name AS manager_status_by_name,
            ca_u.full_name  AS ca_status_by_name,
            tp.id         AS tour_plan_db_id,
            tp.blood_bank_name AS tour_plan_name,
            tp.city       AS tour_plan_city
         FROM dcr_submissions d
         JOIN users a                ON a.id  = d.agent_id
         LEFT JOIN users m           ON m.id  = d.manager_id
         LEFT JOIN users mgr_u       ON mgr_u.id = d.manager_status_by
         LEFT JOIN users ca_u        ON ca_u.id  = d.ca_status_by
         LEFT JOIN tour_plans tp     ON tp.id = d.tour_plan_id
         ${where}
         ORDER BY
           CASE d.status WHEN 'pending' THEN 0 WHEN 'rejected' THEN 1 ELSE 2 END,
           d.submission_date DESC
         LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COUNT(*) ${baseFrom} ${where}`,
        params
      ),
      pool.query(
        `SELECT
            COUNT(*)                                          AS total,
            COUNT(*) FILTER (WHERE d.status = 'pending')    AS pending,
            COUNT(*) FILTER (WHERE d.status = 'submitted')  AS submitted,
            COUNT(*) FILTER (WHERE d.status = 'approved')   AS approved,
            COUNT(*) FILTER (WHERE d.status = 'rejected')   AS rejected
         ${baseFrom}
         ${isManagerOrAdmin(roleId) ? '' : `WHERE d.agent_id = $1`}`,
        isManagerOrAdmin(roleId) ? [] : [userId]
      ),
    ]);

    const total  = parseInt(countRes.rows[0].count);
    const counts = countsRes.rows[0];

    res.json({
      success: true,
      data: {
        submissions: dataRes.rows,
        counts: {
          all:       parseInt(counts.total),
          pending:   parseInt(counts.pending),
          submitted: parseInt(counts.submitted),
          approved:  parseInt(counts.approved),
          rejected:  parseInt(counts.rejected),
        },
        pagination: {
          page: pageNum, limit: limitNum, total,
          pages: Math.ceil(total / limitNum),
        },
      },
    });
  } catch (err) {
    console.error('[Phase7] GET /dcr-approvals error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch DCR submissions' });
  }
});

// ── GET /api/dcr-approvals/pending-submits ────────────────────────────────────
// CA (role 2): lists DCRs with status = 'pending' (not yet submitted by agent).
// Supports: userId (agent filter), month (YYYY-MM), page, limit.
// MUST be declared before /:id to avoid route collision.
router.get('/pending-submits', async (req, res) => {
  if (!isCaLevel(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }

  const { userId: queryUserId, month, page = '1', limit = '10' } = req.query;

  const pageNum  = Math.max(1, parseInt(page)  || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 10));
  const offset   = (pageNum - 1) * limitNum;

  const conditions = [`d.manager_status = 'pending'`, `d.ca_status = 'pending'`];
  const params     = [];
  let   idx        = 1;

  if (queryUserId) {
    conditions.push(`d.agent_id = $${idx++}`);
    params.push(queryUserId);
  }
  if (month) {
    conditions.push(`TO_CHAR(d.submission_date, 'YYYY-MM') = $${idx++}`);
    params.push(month);
  }

  const where = `WHERE ${conditions.join(' AND ')}`;

  try {
    const [dataRes, countRes] = await Promise.all([
      pool.query(
        `SELECT
            d.id,
            d.status,
            d.submission_date,
            d.visit_date,
            d.manager_status,
            d.manager_remarks,
            d.ca_status,
            d.ca_remarks,
            d.submitted_at,
            d.created_at,
            a.id          AS agent_id,
            a.full_name   AS agent_name,
            a.employee_id AS agent_employee_id,
            COALESCE(r.name, a.role_name) AS agent_role
           FROM dcr_submissions d
           JOIN users a      ON a.id = d.agent_id
           LEFT JOIN roles r ON r.id = a.role_id
           ${where}
           ORDER BY d.submission_date DESC, d.created_at DESC
           LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COUNT(*)
           FROM dcr_submissions d
           JOIN users a ON a.id = d.agent_id
           ${where}`,
        params
      ),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: {
        submissions: dataRes.rows,
        pagination: {
          page: pageNum, limit: limitNum, total,
          pages: Math.ceil(total / limitNum),
        },
      },
    });
  } catch (err) {
    console.error('[DCR] GET /pending-submits error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch pending DCRs' });
  }
});

// ── GET /api/dcr-approvals/:id ────────────────────────────────────────────────
// Full DCR detail with visits and documents.
router.get('/:id', async (req, res) => {
  const { id } = req.params;
  const userId = req.user.userId;
  const roleId = req.user.roleId;

  try {
    const dcrRes = await pool.query(
      `SELECT
          d.*,
          a.id          AS agent_db_id,
          a.full_name   AS agent_name,
          a.username    AS agent_username,
          a.email       AS agent_email,
          a.role_name   AS agent_role,
          m.full_name   AS manager_name,
          rv.full_name  AS reviewer_name,
          tp.blood_bank_name AS tour_plan_name,
          tp.city       AS tour_plan_city,
          tp.plan_date  AS tour_plan_date
       FROM dcr_submissions d
       JOIN users a            ON a.id = d.agent_id
       LEFT JOIN users m       ON m.id = d.manager_id
       LEFT JOIN users rv      ON rv.id = d.reviewed_by
       LEFT JOIN tour_plans tp ON tp.id = d.tour_plan_id
       WHERE d.id = $1`,
      [id]
    );

    if (!dcrRes.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found' });
    }

    const dcr = dcrRes.rows[0];

    // Agents can only view their own DCRs
    if (!isManagerOrAdmin(roleId) && dcr.agent_id !== userId) {
      return res.status(403).json({ success: false, error: 'Access denied' });
    }

    const [docsRes] = await Promise.all([
      pool.query(
        `SELECT * FROM dcr_documents WHERE dcr_submission_id = $1 ORDER BY uploaded_at`,
        [id]
      ),
    ]);

    // Fetch from dcr_visits first, then fallback to collection_reports if dcr_visits is empty
    let visitsRes = await pool.query(
      `SELECT * FROM dcr_visits WHERE dcr_submission_id = $1 ORDER BY visit_date, visit_time`,
      [id]
    );

    // If no visits in dcr_visits table, fetch from collection_reports directly (for backward compatibility)
    if (visitsRes.rows.length === 0) {
      visitsRes = await pool.query(
        `SELECT
           id, blood_bank_id, tour_plan_id, user_id, report_date as visit_date,
           visit_type, warehouse_name as facility_name, contact_person,
           whole_blood_units, platelets_units, plasma_units, packed_rbc_units, 
           (COALESCE(whole_blood_units,0) + COALESCE(platelets_units,0) + 
            COALESCE(plasma_units,0) + COALESCE(packed_rbc_units,0)) as total_units,
           invoice_price_per_unit, gst_percent, total_invoice_price,
           boxes_count, transport_mode, courier_name, warehouse_name,
           new_donors_registered, repeat_donors, donor_followups,
           contact_person as contact_person_sourcing, contact_phone as contact_phone_sourcing,
           plasma_price, sourcing_gst_percent, litres_collected, total_plasma_value,
           gps_lat, gps_lng, remarks as notes, collection_time, status,
           collection_time as visit_time, report_date, $1::INTEGER as dcr_submission_id
         FROM collection_reports
         WHERE user_id = $2 AND report_date = $3 AND status = 'submitted'
         ORDER BY report_date, collection_time`,
        [id, dcr.agent_id, dcr.submission_date]
      );
    }

    // Enrich visit records with related data (blood bank, tour plan names)
    const enrichedVisits = await Promise.all(
      visitsRes.rows.map(async (visit) => {
        const enrichment = {};
        if (visit.blood_bank_id) {
          try {
            const bbRes = await pool.query(
              `SELECT blood_bank_name FROM blood_banks WHERE id = $1`,
              [visit.blood_bank_id]
            );
            enrichment.blood_bank_name = bbRes.rows[0]?.blood_bank_name || null;
          } catch (err) {
            console.log('[Phase7] Blood bank lookup failed:', err.message);
          }
        }
        if (visit.tour_plan_id) {
          try {
            const tpRes = await pool.query(
              `SELECT blood_bank_name, city FROM tour_plans WHERE id = $1`,
              [visit.tour_plan_id]
            );
            enrichment.tour_plan_name = tpRes.rows[0]?.blood_bank_name || null;
            enrichment.tour_plan_city = tpRes.rows[0]?.city || null;
          } catch (err) {
            console.log('[Phase7] Tour plan lookup failed:', err.message);
          }
        }
        return { ...visit, ...enrichment };
      })
    );

    res.json({
      success: true,
      data: {
        ...dcr,
        visits:    enrichedVisits,
        documents: docsRes.rows,
      },
    });
  } catch (err) {
    console.error('[Phase7] GET /dcr-approvals/:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch DCR detail' });
  }
});

// ── PUT /api/dcr-approvals/bulk-approve ──────────────────────────────────────
// Must be declared before /:id to avoid route collision.
router.put('/bulk-approve', async (req, res) => {
  const roleId = req.user.roleId;

  if (!isManagerOrAdmin(roleId)) {
    return res.status(403).json({ success: false, error: 'Only managers can approve DCRs' });
  }

  const { ids } = req.body;
  if (!Array.isArray(ids) || ids.length === 0) {
    return res.status(400).json({ success: false, error: 'ids array is required' });
  }

  const reviewerId = req.user.userId;

  try {
    const result = await pool.query(
      `UPDATE dcr_submissions
       SET status      = 'approved',
           approved_at = NOW(),
           reviewed_by = $1,
           reviewed_at = NOW()
       WHERE id = ANY($2::int[]) AND status IN ('pending', 'submitted')
       RETURNING id`,
      [reviewerId, ids]
    );

    const approved = result.rows.length;
    const skipped  = ids.length - approved;

    res.json({
      success: true,
      approved,
      skipped,
      message: `${approved} DCR(s) approved${skipped > 0 ? `, ${skipped} already reviewed` : ''}`,
    });
  } catch (err) {
    console.error('[Phase7] PATCH /bulk-approve error:', err.message);
    res.status(500).json({ success: false, error: 'Bulk approve failed' });
  }
});

// ── PUT /api/dcr-approvals/:id/approve ───────────────────────────────────────
router.put('/:id/approve', async (req, res) => {
  const { id }   = req.params;
  const roleId   = req.user.roleId;
  const reviewer = req.user.userId;

  if (!isManagerOrAdmin(roleId)) {
    return res.status(403).json({ success: false, error: 'Only managers can approve DCRs' });
  }

  try {
    const check = await pool.query(
      'SELECT id, status FROM dcr_submissions WHERE id = $1',
      [id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found' });
    }
    if (!['pending', 'submitted'].includes(check.rows[0].status)) {
      return res.status(400).json({
        success: false,
        error: `DCR is already ${check.rows[0].status}`,
      });
    }

    const upd = await pool.query(
      `UPDATE dcr_submissions
       SET status      = 'approved',
           approved_at = NOW(),
           reviewed_by = $1,
           reviewed_at = NOW()
       WHERE id = $2
       RETURNING *`,
      [reviewer, id]
    );

    // Sync status back to daily_visit_reports so field agent's screen updates
    await pool.query(
      `UPDATE daily_visit_reports
       SET dcr_status = 'approved', updated_at = NOW()
       WHERE user_id = $1
         AND DATE(report_date) = $2`,
      [upd.rows[0].agent_id, upd.rows[0].submission_date]
    );

    res.json({
      success: true,
      data:    upd.rows[0],
      message: 'DCR approved successfully',
    });
  } catch (err) {
    console.error('[Phase7] PUT /:id/approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve DCR' });
  }
});

// ── PUT /api/dcr-approvals/:id/reject ────────────────────────────────────────
router.put('/:id/reject', async (req, res) => {
  const { id }      = req.params;
  const { remarks } = req.body;
  const roleId      = req.user.roleId;
  const reviewer    = req.user.userId;

  if (!isManagerOrAdmin(roleId)) {
    return res.status(403).json({ success: false, error: 'Only managers can reject DCRs' });
  }

  if (!remarks || !remarks.trim()) {
    return res.status(400).json({
      success: false,
      error: 'Rejection remarks are required',
    });
  }

  try {
    const check = await pool.query(
      'SELECT id, status FROM dcr_submissions WHERE id = $1',
      [id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found' });
    }
    if (!['pending', 'submitted'].includes(check.rows[0].status)) {
      return res.status(400).json({
        success: false,
        error: `DCR is already ${check.rows[0].status}`,
      });
    }

    const upd = await pool.query(
      `UPDATE dcr_submissions
       SET status             = 'rejected',
           rejected_at        = NOW(),
           rejection_remarks  = $1,
           reviewed_by        = $2,
           reviewed_at        = NOW()
       WHERE id = $3
       RETURNING *`,
      [remarks.trim(), reviewer, id]
    );

    // Sync status back to daily_visit_reports so field agent's screen updates
    await pool.query(
      `UPDATE daily_visit_reports
       SET dcr_status = 'rejected', rejection_remarks = $1, updated_at = NOW()
       WHERE user_id = $2
         AND DATE(report_date) = $3`,
      [remarks.trim(), upd.rows[0].agent_id, upd.rows[0].submission_date]
    );

    res.json({
      success: true,
      data:    upd.rows[0],
      message: 'DCR rejected',
    });
  } catch (err) {
    console.error('[Phase7] PUT /:id/reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject DCR' });
  }
});

// ── PATCH /api/dcr-approvals/:id/manager-approve ─────────────────────────────
// Level-1: Supervisor / Asst Manager approves
router.patch('/:id/manager-approve', async (req, res) => {
  if (!isManagerLevel(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only managers can do level-1 approval' });
  }
  const { remarks } = req.body;
  try {
    const result = await pool.query(
      `UPDATE dcr_submissions
          SET manager_status    = 'approved',
              manager_remarks   = $1,
              manager_status_by = $2,
              manager_status_at = NOW(),
              updated_at        = NOW()
        WHERE id = $3 AND manager_status = 'pending'
        RETURNING *`,
      [remarks || null, req.user.userId, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found or already reviewed at manager level' });
    }
    res.json({ success: true, data: result.rows[0], message: 'DCR approved at manager level' });
  } catch (err) {
    console.error('[DCR] PATCH /:id/manager-approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve at manager level' });
  }
});

// ── PATCH /api/dcr-approvals/:id/manager-reject ───────────────────────────────
router.patch('/:id/manager-reject', async (req, res) => {
  if (!isManagerLevel(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only managers can do level-1 rejection' });
  }
  const { remarks } = req.body;
  if (!remarks || !remarks.trim()) {
    return res.status(400).json({ success: false, error: 'Remarks are required for rejection' });
  }
  try {
    const result = await pool.query(
      `UPDATE dcr_submissions
          SET manager_status    = 'rejected',
              manager_remarks   = $1,
              manager_status_by = $2,
              manager_status_at = NOW(),
              updated_at        = NOW()
        WHERE id = $3 AND manager_status = 'pending'
        RETURNING *`,
      [remarks.trim(), req.user.userId, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found or already reviewed at manager level' });
    }
    res.json({ success: true, data: result.rows[0], message: 'DCR rejected at manager level' });
  } catch (err) {
    console.error('[DCR] PATCH /:id/manager-reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject at manager level' });
  }
});

// ── PATCH /api/dcr-approvals/:id/ca-approve ──────────────────────────────────
// Level-2: Company Admin approves (requires manager_status = 'approved' first)
router.patch('/:id/ca-approve', async (req, res) => {
  if (!isCaLevel(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only Company Admin can do level-2 approval' });
  }
  const { remarks } = req.body;
  try {
    // Check manager has approved first
    const check = await pool.query(
      'SELECT manager_status, ca_status FROM dcr_submissions WHERE id = $1',
      [req.params.id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found' });
    }
    if (check.rows[0].manager_status !== 'approved') {
      return res.status(400).json({ success: false, error: 'DCR must be approved by manager first' });
    }
    if (check.rows[0].ca_status !== 'pending') {
      return res.status(400).json({ success: false, error: 'DCR already reviewed at CA level' });
    }

    const result = await pool.query(
      `UPDATE dcr_submissions
          SET ca_status    = 'approved',
              ca_remarks   = $1,
              ca_status_by = $2,
              ca_status_at = NOW(),
              status       = 'approved',
              approved_at  = NOW(),
              reviewed_by  = $2,
              reviewed_at  = NOW(),
              updated_at   = NOW()
        WHERE id = $3
        RETURNING *`,
      [remarks || null, req.user.userId, req.params.id]
    );
    res.json({ success: true, data: result.rows[0], message: 'DCR fully approved (CA level)' });
  } catch (err) {
    console.error('[DCR] PATCH /:id/ca-approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve at CA level' });
  }
});

// ── PATCH /api/dcr-approvals/:id/ca-reject ───────────────────────────────────
router.patch('/:id/ca-reject', async (req, res) => {
  if (!isCaLevel(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only Company Admin can do level-2 rejection' });
  }
  const { remarks } = req.body;
  if (!remarks || !remarks.trim()) {
    return res.status(400).json({ success: false, error: 'Remarks are required for rejection' });
  }
  try {
    const check = await pool.query(
      'SELECT ca_status FROM dcr_submissions WHERE id = $1',
      [req.params.id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found' });
    }
    if (check.rows[0].ca_status !== 'pending') {
      return res.status(400).json({ success: false, error: 'DCR already reviewed at CA level' });
    }

    const result = await pool.query(
      `UPDATE dcr_submissions
          SET ca_status          = 'rejected',
              ca_remarks         = $1,
              ca_status_by       = $2,
              ca_status_at       = NOW(),
              status             = 'rejected',
              rejected_at        = NOW(),
              rejection_remarks  = $1,
              reviewed_by        = $2,
              reviewed_at        = NOW(),
              updated_at         = NOW()
        WHERE id = $3
        RETURNING *`,
      [remarks.trim(), req.user.userId, req.params.id]
    );
    res.json({ success: true, data: result.rows[0], message: 'DCR rejected at CA level' });
  } catch (err) {
    console.error('[DCR] PATCH /:id/ca-reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject at CA level' });
  }
});

// ── PATCH /api/dcr-approvals/:id/final-submit ─────────────────────────────────
// CA does a "final submit" — moves a pending DCR to 'submitted' status.
router.patch('/:id/final-submit', async (req, res) => {
  if (!isCaLevel(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Only Company Admin can do final submit' });
  }
  try {
    const check = await pool.query(
      'SELECT id, status FROM dcr_submissions WHERE id = $1',
      [req.params.id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'DCR not found' });
    }
    if (check.rows[0].status !== 'pending') {
      return res.status(400).json({
        success: false,
        error: `DCR is already ${check.rows[0].status} — cannot final submit`,
      });
    }

    const result = await pool.query(
      `UPDATE dcr_submissions
          SET status       = 'submitted',
              submitted_at = NOW(),
              updated_at   = NOW()
        WHERE id = $1
        RETURNING *`,
      [req.params.id]
    );
    res.json({
      success: true,
      data:    result.rows[0],
      message: 'DCR final submitted successfully',
    });
  } catch (err) {
    console.error('[DCR] PATCH /:id/final-submit error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to final submit DCR' });
  }
});

// ── POST /api/dcr-approvals/submit ───────────────────────────────────────────
// Field agent submits a new DCR. One submission per agent per day (enforcement).
router.post('/submit', async (req, res) => {
  const agentId = req.user.userId;
  const {
    tourPlanId, managerId,
    submissionDate, bloodBankCount, totalVisits,
    visits = [],
  } = req.body;

  const date = submissionDate || new Date().toISOString().slice(0, 10);

  // One-per-day guard
  try {
    const existing = await pool.query(
      'SELECT id FROM dcr_submissions WHERE agent_id = $1 AND submission_date = $2',
      [agentId, date]
    );
    if (existing.rows.length > 0) {
      return res.status(409).json({
        success: false,
        error: 'A DCR submission already exists for this date',
      });
    }

    const ins = await pool.query(
      `INSERT INTO dcr_submissions
         (agent_id, manager_id, submission_date, status, blood_bank_count, total_visits,
          tour_plan_id, submitted_at)
       VALUES ($1, $2, $3, 'submitted', $4, $5, $6, NOW())
       RETURNING *`,
      [
        agentId,
        managerId   || null,
        date,
        bloodBankCount != null ? parseInt(bloodBankCount) : 0,
        totalVisits    != null ? parseInt(totalVisits)    : 0,
        tourPlanId     || null,
      ]
    );

    const dcrId = ins.rows[0].id;

    // Insert visit line items if provided
    if (visits.length > 0) {
      const visitValues = visits.map((v, i) => {
        const base = i * 8;
        return `($${base + 1}, $${base + 2}, $${base + 3}, $${base + 4}, $${base + 5}, $${base + 6}, $${base + 7}, $${base + 8})`;
      });
      const visitParams = visits.flatMap(v => [
        dcrId,
        v.visitType     || null,
        v.facilityName  || null,
        v.contactPerson || null,
        v.visitDate     || date,
        v.unitsCollected != null ? parseInt(v.unitsCollected) : 0,
        v.outcome       || null,
        v.notes         || null,
      ]);
      await pool.query(
        `INSERT INTO dcr_visits
           (dcr_submission_id, visit_type, facility_name, contact_person,
            visit_date, units_collected, outcome, notes)
         VALUES ${visitValues.join(', ')}`,
        visitParams
      );
    }

    res.status(201).json({
      success: true,
      data:    ins.rows[0],
      message: 'DCR submitted successfully',
    });
  } catch (err) {
    console.error('[Phase7] POST /submit error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit DCR' });
  }
});

module.exports = router;
