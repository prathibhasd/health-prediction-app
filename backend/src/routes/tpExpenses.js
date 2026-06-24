// TP Expenses — flat expense schema per tour plan
const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const authenticate = require('../middleware/auth');
const { validateExpensePolicy } = require('../utils/policyValidator');
const multer = require('multer');
const path = require('path');
const fs = require('fs');

router.use(authenticate);

// ── Odometer Photo Upload Storage ─────────────────────────────────────────────
const uploadDir = path.join(__dirname, '../../uploads/odometer');
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

// ── Lodging Attachment Upload Storage ────────────────────────────────────────
const lodgingUploadDir = path.join(__dirname, '../../uploads/lodging');
if (!fs.existsSync(lodgingUploadDir)) fs.mkdirSync(lodgingUploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase() || '.jpg';
    cb(null, `odometer_${Date.now()}_${Math.random().toString(36).slice(2, 7)}${ext}`);
  },
});

const lodgingStorage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, lodgingUploadDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase();
    cb(null, `lodging_${Date.now()}_${Math.random().toString(36).slice(2, 7)}${ext}`);
  },
});

const uploadOdometer = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB for photos
  fileFilter: (_req, file, cb) => {
    const allowed = /jpeg|jpg|png|heic|heif/i;
    if (allowed.test(path.extname(file.originalname))) return cb(null, true);
    cb(new Error('Only image files (JPEG/PNG/HEIC) are allowed for odometer photos'));
  },
});

const uploadLodging = multer({
  storage: lodgingStorage,
  limits: { fileSize: 10 * 1024 * 1024 }, // 10 MB for documents
  fileFilter: (_req, file, cb) => {
    const allowed = /pdf|jpg|jpeg|png|doc|docx/i;
    if (allowed.test(path.extname(file.originalname))) return cb(null, true);
    cb(new Error('Only PDF, images, or document files are allowed'));
  },
});

// Role helpers
const MANAGER_ROLES = [1, 2, 6, 18, 19]; // Full list of approvers/admins
const ADMIN_ROLES = [1, 2, 3];
const AGENT_ROLES = [8, 9, 11]; // Role 6 is now primarily a manager/reviewer

const canApproveManager = (roleId) => MANAGER_ROLES.includes(roleId);
const canApproveCa = (roleId) => [1, 2].includes(roleId);

// ── POST /api/tp-expenses/upload-odometer ───────────────────────────────────
// Upload odometer photos for fuel claims
router.post('/upload-odometer', uploadOdometer.single('odometerPhoto'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ success: false, error: 'No odometer photo provided' });
  }
  // Return a relative URL that is served by the static middleware at /uploads
  const url = `/uploads/odometer/${req.file.filename}`;
  res.status(201).json({ success: true, url, fileName: req.file.originalname });
});

// ── POST /api/tp-expenses/upload-lodging ────────────────────────────────────────
// Upload lodging receipt/GST document
router.post('/upload-lodging', uploadLodging.single('lodgingAttachment'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ success: false, error: 'No lodging attachment provided' });
  }
  // Return a relative URL that is served by the static middleware at /uploads
  const url = `/uploads/lodging/${req.file.filename}`;
  res.status(201).json({ success: true, url, fileName: req.file.originalname });
});

// ── GET /api/tp-expenses/travel-modes ─────────────────────────────────────────
// Fetch list of travel modes from DB
router.get('/travel-modes', async (req, res) => {
  try {
    const result = await pool.query('SELECT id, name FROM travel_modes ORDER BY id ASC');
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[TpExpenses] GET /travel-modes error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch travel modes' });
  }
});

// ── GET /api/tp-expenses ──────────────────────────────────────────────────────
// Agents: own expenses. Managers/Admin: all.
router.get('/', async (req, res) => {
  const { status, tourPlanId, userId: queryUserId, month, page = '1', limit = '20' } = req.query;
  const myId = req.user.userId;
  const roleId = req.user.roleId;
  const isAdmin = canApproveManager(roleId);

  const pageNum = Math.max(1, parseInt(page) || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 20));
  const offset = (pageNum - 1) * limitNum;

  const conditions = [];
  const params = [];
  let idx = 1;

  if (!isAdmin) {
    conditions.push(`tpe.user_id = $${idx++}`);
    params.push(myId);
  } else if (queryUserId) {
    conditions.push(`tpe.user_id = $${idx++}`);
    params.push(queryUserId);
  }

  if (tourPlanId) {
    conditions.push(`tpe.tour_plan_id = $${idx++}`);
    params.push(tourPlanId);
  }
  if (status) {
    conditions.push(`tpe.status = $${idx++}`);
    params.push(status);
  }
  if (month) {
    conditions.push(`TO_CHAR(tpe.expense_date, 'YYYY-MM') = $${idx++}`);
    params.push(month);
  }

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

  try {
    const [dataRes, countRes] = await Promise.all([
      pool.query(
        `SELECT tpe.id, tpe.tour_plan_id, tpe.dcr_submission_id, tpe.user_id,
                tpe.expense_date, tpe.description,
                tpe.food, tpe.convention, tpe.tel_fax, tpe.lodging, tpe.sundry,
                tpe.total_price, tpe.remarks, tpe.bill_available, tpe.status,
                tpe.line_item_statuses, tpe.manager_status, tpe.ca_status,
                tpe.travel_mode,
                tpe.manager_remarks, tpe.ca_remarks,
                tpe.approved_by, tpe.approved_at, tpe.rejection_remarks,
                tpe.odometer_start_photo_url, tpe.odometer_end_photo_url, tpe.travel_ticket_url,
                tpe.gst_number, tpe.lodging_attachment_url,
                tpe.odometer_start, tpe.odometer_end, tpe.fuel_amount,
                tpe.created_at, tpe.updated_at,
                u.full_name         AS user_name,
                tp.blood_bank_name  AS tour_plan_name,
                COALESCE(tpt.label, tp.tour_plan_type::text) AS tp_type,
                ab.full_name        AS approved_by_name,
                ds.status           AS dcr_status,
                ds.manager_status   AS mgr_status,
                ds.ca_status        AS dcr_ca_status
           FROM tp_expenses tpe
           LEFT JOIN users u              ON u.id  = tpe.user_id
           LEFT JOIN tour_plans tp        ON tp.id = tpe.tour_plan_id
           LEFT JOIN tour_plan_types tpt  ON tpt.id = tp.tour_plan_type
           LEFT JOIN users ab             ON ab.id = tpe.approved_by
           LEFT JOIN dcr_submissions ds   ON ds.id = tpe.dcr_submission_id
           ${where}
           ORDER BY tpe.expense_date DESC, tpe.created_at DESC
           LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COUNT(*) FROM tp_expenses tpe ${where}`,
        params
      ),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: {
        expenses: dataRes.rows,
        pagination: { page: pageNum, limit: limitNum, total, pages: Math.ceil(total / limitNum) },
      },
    });
  } catch (err) {
    console.error('[TpExpenses] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch expenses' });
  }
});

// ── POST /api/tp-expenses/sunday-travel ──────────────────────────────────────
// Log a Sunday-travel approval request. Manager is notified via the
// existing approval queue; the response tells the agent whether they can proceed.
router.post('/sunday-travel', async (req, res) => {
  const { date, reason = '' } = req.body;
  if (!date) {
    return res.status(400).json({ success: false, error: 'date is required' });
  }
  const userId = req.user.userId;
  try {
    // Insert into tp_expenses with status 'sunday_approval_pending' as a marker,
    // OR just log to a lightweight requests table if it exists.
    // Fallback: store as a record in the expenses table with zero amounts.
    const result = await pool.query(
      `INSERT INTO tp_expenses
         (user_id, expense_date, description, food, convention, tel_fax,
          lodging, sundry, remarks, bill_available, status)
       VALUES ($1, $2, $3, 0, 0, 0, 0, 0, $4, FALSE, 'sunday_pending')
       RETURNING id`,
      [userId, date, `Sunday travel approval request`, reason.trim() || 'Sunday travel']
    );
    res.status(201).json({
      success: true,
      data: {
        request_id: result.rows[0].id,
        date,
        status: 'sunday_pending',
        message: 'Sunday approval request submitted. You will be notified once approved.',
      },
    });
  } catch (err) {
    console.error('[TpExpenses] POST /sunday-travel error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit Sunday approval request' });
  }
});

// ── GET /api/tp-expenses/month-summary ───────────────────────────────────────
// Returns aggregated counts + amounts + recent 10 claims for a given month.
// Query: ?month=YYYY-MM  (defaults to current month)
router.get('/month-summary', async (req, res) => {
  const myId = req.user.userId;
  const roleId = req.user.roleId;
  const isAdmin = canApproveManager(roleId);

  const rawMonth = req.query.month;
  const month = rawMonth && /^\d{4}-\d{2}$/.test(rawMonth)
    ? rawMonth
    : new Date().toISOString().slice(0, 7); // YYYY-MM

  const userFilter = isAdmin ? '' : `AND tpe.user_id = $1`;
  const userParams = isAdmin ? [] : [myId];

  try {
    const [aggRes, recentRes] = await Promise.all([
      // Aggregated counts & amounts per status bucket
      pool.query(
        `SELECT
           COUNT(*)                                         AS total_count,
           COALESCE(SUM(tpe.total_price), 0)               AS total_amount,
           COUNT(*) FILTER (WHERE tpe.status = 'pending')  AS pending_count,
           COALESCE(SUM(tpe.total_price) FILTER (WHERE tpe.status = 'pending'), 0)  AS pending_amount,
           COUNT(*) FILTER (WHERE tpe.status = 'approved') AS approved_count,
           COALESCE(SUM(tpe.total_price) FILTER (WHERE tpe.status = 'approved'), 0) AS approved_amount,
           COUNT(*) FILTER (WHERE tpe.status = 'processed') AS processed_count,
           COALESCE(SUM(tpe.total_price) FILTER (WHERE tpe.status = 'processed'), 0) AS processed_amount,
           COUNT(*) FILTER (WHERE tpe.status = 'rejected') AS rejected_count,
           COALESCE(SUM(tpe.total_price) FILTER (WHERE tpe.status = 'rejected'), 0) AS rejected_amount
         FROM tp_expenses tpe
        WHERE TO_CHAR(tpe.expense_date, 'YYYY-MM') = $${userParams.length + 1}
          ${userFilter}`,
        [...userParams, month]
      ),

      // Most recent 10 claims for the month (for the dashboard card list)
      pool.query(
        `SELECT tpe.id                AS claim_id,
                tpe.expense_date      AS date,
                tpe.total_price       AS total_amount,
                tpe.status,
                tpe.description,
                tpe.food, tpe.convention, tpe.tel_fax, tpe.lodging, tpe.sundry,
                tpe.bill_available,
                tpe.rejection_remarks,
                tpe.approved_at,
                tpe.manager_status,
                tpe.ca_status,
                tpe.zone,
                tpe.fuel_amount,
                tpe.travel_mode,
                tp.blood_bank_name    AS tour_plan_name,
                ab.full_name          AS approved_by_name
           FROM tp_expenses tpe
           LEFT JOIN tour_plans tp ON tp.id = tpe.tour_plan_id
           LEFT JOIN users ab       ON ab.id = tpe.approved_by
          WHERE TO_CHAR(tpe.expense_date, 'YYYY-MM') = $${userParams.length + 1}
            ${userFilter}
          ORDER BY tpe.expense_date DESC, tpe.created_at DESC
          LIMIT 10`,
        [...userParams, month]
      ),
    ]);

    const agg = aggRes.rows[0];

    res.json({
      success: true,
      data: {
        month,
        submitted_count: parseInt(agg.total_count),
        submitted_amount: parseFloat(agg.total_amount),
        pending_count: parseInt(agg.pending_count) + parseInt(agg.approved_count),
        pending_amount: parseFloat(agg.pending_amount) + parseFloat(agg.approved_amount),
        processed_count: parseInt(agg.processed_count),
        processed_amount: parseFloat(agg.processed_amount),
        rejected_count: parseInt(agg.rejected_count),
        rejected_amount: parseFloat(agg.rejected_amount),
        recent_claims: recentRes.rows,
      },
    });
  } catch (err) {
    console.error('[TpExpenses] GET /month-summary error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch month summary' });
  }
});

// ── GET /api/tp-expenses/:id ──────────────────────────────────────────────────
router.get('/:id', async (req, res) => {
  const myId = req.user.userId;
  const roleId = req.user.roleId;
  try {
    const [expRes, docsRes] = await Promise.all([
      pool.query(
        `SELECT tpe.*,
                u.full_name        AS user_name,
                tp.blood_bank_name AS tour_plan_name,
                ab.full_name       AS approved_by_name
           FROM tp_expenses tpe
           LEFT JOIN users u        ON u.id  = tpe.user_id
           LEFT JOIN tour_plans tp  ON tp.id = tpe.tour_plan_id
           LEFT JOIN users ab       ON ab.id = tpe.approved_by
          WHERE tpe.id = $1`,
        [req.params.id]
      ),
      pool.query(
        `SELECT id, attachment_type, attachment_url, file_name, uploaded_by, created_at
           FROM tp_expense_documents
          WHERE tp_expense_id = $1
          ORDER BY created_at`,
        [req.params.id]
      ),
    ]);

    if (!expRes.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    const expense = expRes.rows[0];
    if (!canApproveManager(roleId) && expense.user_id !== myId) {
      return res.status(403).json({ success: false, error: 'Access denied' });
    }

    // ── Synthesize timeline_events ──────────────────────────────────────────
    const st = expense.status;
    const isManagerDone = ['approved', 'manager_approved', 'processed', 'rejected'].includes(st);
    const isRejected = st === 'rejected';
    const isProcessed = st === 'processed';

    const timeline = [
      {
        step: 'submitted',
        title: 'Submitted',
        actor_name: expense.user_name,
        actor_role: 'Employee',
        timestamp: expense.created_at,
        remarks: null,
        status: 'done',
      },
      {
        step: 'manager_review',
        title: 'Manager Review',
        actor_name: expense.approved_by_name,
        actor_role: 'Manager',
        timestamp: expense.approved_at,
        remarks: isRejected ? expense.rejection_remarks : null,
        status: isRejected ? 'rejected' : isManagerDone ? 'done' : 'pending',
      },
    ];

    // COO step — only for air travel or Sunday-type trips
    const needsCoo = (expense.zone === 'outstation' && expense.travel_mode === 'economy_air')
      || expense.zone === 'sunday_pending';
    if (needsCoo) {
      timeline.push({
        step: 'coo_approval',
        title: 'COO Approval',
        actor_name: null,
        actor_role: 'COO',
        timestamp: null,
        remarks: null,
        status: isProcessed ? 'done' : isManagerDone ? 'pending' : 'pending',
      });
    }

    timeline.push(
      {
        step: 'admin_verified',
        title: 'Admin Verified',
        actor_name: isProcessed ? expense.approved_by_name : null,
        actor_role: 'Admin',
        timestamp: isProcessed ? expense.updated_at : null,
        remarks: null,
        status: isProcessed ? 'done' : 'pending',
      },
      {
        step: 'processed',
        title: 'Processed',
        actor_name: null,
        actor_role: 'Finance',
        timestamp: isProcessed ? expense.updated_at : null,
        remarks: null,
        status: isProcessed ? 'done' : 'pending',
      }
    );

    // ── Synthesize expense components ──────────────────────────────────────
    const components = [];
    const push = (label, amount, limit = null) => {
      if (parseFloat(amount) > 0) {
        components.push({ label, amount: parseFloat(amount), limit });
      }
    };
    const flatRate = expense.use_flat_rate;
    if (flatRate) {
      push('Daily Allowance (Flat Rate)', expense.sundry);
    } else {
      push('Boarding & Conveyance', expense.food);
      push('Convention', expense.convention);
      push('Transit / Telephone', expense.tel_fax);
      push('Lodging', expense.lodging);
      if (expense.zone === 'hq') push('HQ Allowance', expense.sundry);
      else if (parseFloat(expense.sundry) > 0) push('Laundry / Sundry', expense.sundry);
    }

    // ── Synthesize attachments ─────────────────────────────────────────────
    const attachments = [];
    const isImg = (url) => /\.(jpe?g|png|webp|heic)(\?|$)/i.test(url || '');

    if (expense.travel_ticket_url) {
      attachments.push({
        url: expense.travel_ticket_url,
        type: isImg(expense.travel_ticket_url) ? 'image' : 'pdf',
        label: 'Travel Ticket',
      });
    }

    for (const doc of docsRes.rows) {
      if (doc.attachment_url) {
        attachments.push({
          url: doc.attachment_url,
          type: isImg(doc.attachment_url) ? 'image' : 'pdf',
          label: doc.file_name || doc.attachment_type || 'Attachment',
        });
      }
    }

    // Lodging / boarding bills from metadata JSON
    if (expense.metadata) {
      try {
        const meta = typeof expense.metadata === 'string'
          ? JSON.parse(expense.metadata)
          : expense.metadata;
        (meta.lodging_entries || []).forEach((entry, i) => {
          if (entry.bill_url) {
            attachments.push({
              url: entry.bill_url,
              type: isImg(entry.bill_url) ? 'image' : 'pdf',
              label: `Lodging Bill — Night ${i + 1}`,
            });
          }
        });
        (meta.boarding_bill_urls || []).forEach((url, i) => {
          attachments.push({
            url,
            type: isImg(url) ? 'image' : 'pdf',
            label: `Meals Bill ${i + 1}`,
          });
        });
      } catch (_) { /* malformed metadata — skip */ }
    }

    res.json({
      success: true,
      data: {
        ...expense,
        documents: docsRes.rows,
        timeline_events: timeline,
        components,
        attachments,
        resubmittable: isRejected,
      },
    });
  } catch (err) {
    console.error('[TpExpenses] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch expense' });
  }
});

// ── PUT /api/tp-expenses/:id/resubmit ────────────────────────────────────────
// Resets a rejected claim back to 'pending' so it re-enters the approval flow.
// Must be declared before PATCH /:id to avoid Express routing to the wrong handler.
router.put('/:id/resubmit', async (req, res) => {
  const myId = req.user.userId;
  try {
    const check = await pool.query(
      `SELECT id, user_id, status FROM tp_expenses WHERE id = $1`,
      [req.params.id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    const row = check.rows[0];
    if (row.user_id !== myId) {
      return res.status(403).json({ success: false, error: 'Access denied' });
    }
    if (row.status !== 'rejected') {
      return res.status(400).json({
        success: false, error: 'Only rejected claims can be resubmitted',
      });
    }
    const result = await pool.query(
      `UPDATE tp_expenses
          SET status = 'pending', rejection_remarks = NULL, approved_by = NULL,
              approved_at = NULL, updated_at = NOW()
        WHERE id = $1
      RETURNING id, status, updated_at`,
      [req.params.id]
    );
    res.json({
      success: true,
      data: result.rows[0],
      message: 'Claim resubmitted successfully.',
    });
  } catch (err) {
    console.error('[TpExpenses] PUT /:id/resubmit error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to resubmit claim' });
  }
});

// ── POST /api/tp-expenses ─────────────────────────────────────────────────────
// Field agent / RBE submits a new expense claim
router.post('/', async (req, res) => {
  const userId = req.user.userId;
  const {
    tourPlanId, dcrSubmissionId, expenseDate, description,
    food = 0, convention = 0, telFax = 0, lodging = 0, sundry = 0,
    remarks, billAvailable = false,
    workLocationType, kmTravelled,
    travelMode,
    fuelClaimEnabled = false,
    odometerStart, odometerEnd, fuelAmount,
    odometerStartPhotoUrl, odometerEndPhotoUrl,
    travelTicketUrl,
    gst_number,
    lodging_attachment_url,
  } = req.body;

  if (!expenseDate) {
    return res.status(400).json({ success: false, error: 'expenseDate is required' });
  }

  // Validate work location type and KM if provided
  if (workLocationType) {
    const validTypes = ['hq_allowance', 'ex_hq_allowance', 'outstation_allowance'];
    if (!validTypes.includes(workLocationType)) {
      return res.status(400).json({ success: false, error: 'Invalid work location type' });
    }

    if (kmTravelled !== undefined && kmTravelled !== null) {
      const km = parseFloat(kmTravelled);
      let isValid = false;
      let rangeMsg = '';

      if (workLocationType === 'hq_allowance') {
        isValid = km >= 0 && km <= 50;
        rangeMsg = '0-50 KM';
      } else if (workLocationType === 'ex_hq_allowance') {
        isValid = km > 50 && km <= 150;
        rangeMsg = '50-150 KM';
      } else if (workLocationType === 'outstation_allowance') {
        isValid = km > 150;
        rangeMsg = '150+ KM';
      }

      if (!isValid) {
        return res.status(400).json({
          success: false,
          error: `KM travelled (${km}) does not match ${workLocationType.replace('_', ' ')}: ${rangeMsg}`,
        });
      }
    }
  }

  try {
    // ── T&E Policy Engine Validation (Step 6) ────────────────────────────────
    const policy = await validateExpensePolicy(userId, {
      tourPlanId,
      expenseDate,
      amount: (parseFloat(food) || 0) + (parseFloat(convention) || 0) + (parseFloat(telFax) || 0) + (parseFloat(lodging) || 0) + (parseFloat(sundry) || 0),
      kmTravelled,
      workLocationType,
      fuelClaimEnabled,
      odometerStartPhotoUrl,
      odometerEndPhotoUrl,
      travelTicketUrl,
    });

    if (!policy.isValid) {
      return res.status(400).json({
        success: false,
        error: policy.errors[0],
        policyErrors: policy.errors,
        policyWarnings: policy.warnings
      });
    }
    // ─────────────────────────────────────────────────────────────────────────

    const result = await pool.query(
      `INSERT INTO tp_expenses
         (tour_plan_id, dcr_submission_id, user_id, expense_date, description,
          food, convention, tel_fax, lodging, sundry,
          remarks, bill_available, work_location_type, km_travelled, travel_mode, fuel_claim_enabled,
          odometer_start, odometer_end, fuel_amount,
          odometer_start_photo_url, odometer_end_photo_url, travel_ticket_url, gst_number, lodging_attachment_url, status)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21,$22,$23,$24,'pending')
       RETURNING *`,
      [
        tourPlanId || null, dcrSubmissionId || null, userId,
        expenseDate, description || null,
        parseFloat(food) || 0, parseFloat(convention) || 0,
        parseFloat(telFax) || 0, parseFloat(lodging) || 0, parseFloat(sundry) || 0,
        remarks || null, billAvailable,
        workLocationType || null, kmTravelled ? parseFloat(kmTravelled) : null,
        travelMode || null,
        fuelClaimEnabled,
        odometerStart ? parseFloat(odometerStart) : null,
        odometerEnd ? parseFloat(odometerEnd) : null,
        fuelAmount ? parseFloat(fuelAmount) : 0,
        odometerStartPhotoUrl || null, odometerEndPhotoUrl || null,
        travelTicketUrl || null,
        gst_number || null,
        lodging_attachment_url || null,
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0], message: 'Expense claim submitted' });
  } catch (err) {
    console.error('[TpExpenses] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit expense' });
  }
});

// ── PATCH /api/tp-expenses/:id ────────────────────────────────────────────────
// Agent can edit own pending expense
router.patch('/:id', async (req, res) => {
  const myId = req.user.userId;
  try {
    const check = await pool.query(
      'SELECT id, user_id, status FROM tp_expenses WHERE id = $1',
      [req.params.id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    const exp = check.rows[0];
    if (exp.user_id !== myId) {
      return res.status(403).json({ success: false, error: 'Cannot edit another user\'s expense' });
    }
    if (exp.status !== 'pending') {
      return res.status(400).json({ success: false, error: 'Only pending expenses can be edited' });
    }

    const {
      expenseDate, description, food, convention, telFax, lodging, sundry, remarks, billAvailable,
    } = req.body;

    const result = await pool.query(
      `UPDATE tp_expenses
          SET expense_date   = COALESCE($1, expense_date),
              description    = COALESCE($2, description),
              food           = COALESCE($3, food),
              convention     = COALESCE($4, convention),
              tel_fax        = COALESCE($5, tel_fax),
              lodging        = COALESCE($6, lodging),
              sundry         = COALESCE($7, sundry),
              remarks        = COALESCE($8, remarks),
              bill_available = COALESCE($9, bill_available),
              updated_at     = NOW()
        WHERE id = $10
        RETURNING *`,
      [
        expenseDate || null, description || null,
        food !== undefined ? parseFloat(food) : null,
        convention !== undefined ? parseFloat(convention) : null,
        telFax !== undefined ? parseFloat(telFax) : null,
        lodging !== undefined ? parseFloat(lodging) : null,
        sundry !== undefined ? parseFloat(sundry) : null,
        remarks !== undefined ? remarks : null,
        billAvailable !== undefined ? billAvailable : null,
        req.params.id,
      ]
    );
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TpExpenses] PATCH /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update expense' });
  }
});

// ── PATCH /api/tp-expenses/:id/approve ───────────────────────────────────────
// Manager or Admin approves
router.patch('/:id/approve', async (req, res) => {
  if (!canApproveManager(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized to approve expenses' });
  }
  try {
    const result = await pool.query(
      `UPDATE tp_expenses
          SET status      = 'approved',
              approved_by = $1,
              approved_at = NOW(),
              updated_at  = NOW()
        WHERE id = $2 AND status = 'pending'
        RETURNING *`,
      [req.user.userId, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found or not pending' });
    }
    res.json({ success: true, data: result.rows[0], message: 'Expense approved' });
  } catch (err) {
    console.error('[TpExpenses] PATCH /:id/approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve expense' });
  }
});

// ── PATCH /api/tp-expenses/:id/reject ────────────────────────────────────────
router.patch('/:id/reject', async (req, res) => {
  if (!canApproveManager(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized to reject expenses' });
  }
  const { remarks } = req.body;
  if (!remarks || !remarks.trim()) {
    return res.status(400).json({ success: false, error: 'Rejection remarks are required' });
  }
  try {
    const result = await pool.query(
      `UPDATE tp_expenses
          SET status             = 'rejected',
              rejection_remarks  = $1,
              approved_by        = $2,
              updated_at         = NOW()
        WHERE id = $3 AND status = 'pending'
        RETURNING *`,
      [remarks.trim(), req.user.userId, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found or not pending' });
    }
    res.json({ success: true, data: result.rows[0], message: 'Expense rejected' });
  } catch (err) {
    console.error('[TpExpenses] PATCH /:id/reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject expense' });
  }
});

// ── PATCH /api/tp-expenses/:id/review ────────────────────────────────────────
// Comprehensive review: can approve, reject, or flag with itemized statuses.
router.patch('/:id/review', async (req, res) => {
  if (!canApproveManager(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized to review expenses' });
  }

  const {
    status, // 'approved', 'rejected', 'flagged', 'partially_approved'
    remarks,
    lineItemStatuses // JSON Map: { "food": { "status": "approved", "remarks": "" }, ... }
  } = req.body;

  if (!status) {
    return res.status(400).json({ success: false, error: 'Overall status is required' });
  }

  try {
    const isCa = canApproveCa(req.user.roleId);

    // Update manager_status or ca_status depending on role
    const statusField = isCa ? 'ca_status' : 'manager_status';
    const remarksField = isCa ? 'ca_remarks' : 'manager_remarks';

    const result = await pool.query(
      `UPDATE tp_expenses
          SET status             = $1::text,
              ${statusField}     = $1::text,
              ${remarksField}    = $2,
              line_item_statuses = COALESCE($3::jsonb, line_item_statuses),
              approved_by        = $4,
              approved_at        = CASE WHEN $1::text = 'approved' THEN NOW() ELSE approved_at END,
              updated_at         = NOW()
        WHERE id = $5
        RETURNING *`,
      [status, remarks || null, lineItemStatuses ? JSON.stringify(lineItemStatuses) : null, req.user.userId, parseInt(req.params.id, 10)]
    );

    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }

    res.json({
      success: true,
      data: result.rows[0],
      message: `Expense ${status} successfully`
    });
  } catch (err) {
    console.error('[TpExpenses] PATCH /:id/review error:', err.message);
    if (err.stack) console.error(err.stack);
    res.status(500).json({ success: false, error: `Failed to review expense: ${err.message}` });
  }
});

// ── POST /api/tp-expenses/:id/documents ──────────────────────────────────────
router.post('/:id/documents', async (req, res) => {
  const myId = req.user.userId;
  const { attachmentType = 1, attachmentUrl, fileName } = req.body;
  if (!attachmentUrl) {
    return res.status(400).json({ success: false, error: 'attachmentUrl is required' });
  }
  try {
    // Verify expense ownership or admin
    const check = await pool.query(
      'SELECT user_id FROM tp_expenses WHERE id = $1',
      [req.params.id]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    if (check.rows[0].user_id !== myId && !canApproveManager(req.user.roleId)) {
      return res.status(403).json({ success: false, error: 'Access denied' });
    }

    const result = await pool.query(
      `INSERT INTO tp_expense_documents
         (tp_expense_id, attachment_type, attachment_url, file_name, uploaded_by)
       VALUES ($1, $2, $3, $4, $5)
       RETURNING *`,
      [req.params.id, attachmentType, attachmentUrl, fileName || null, myId]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TpExpenses] POST /:id/documents error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to upload document' });
  }
});

// ── Multer error handler for odometer uploads ────────────────────────────────
router.use((err, _req, res, _next) => {
  if (err?.code === 'LIMIT_FILE_SIZE') {
    return res.status(413).json({ success: false, error: 'File too large (max 5 MB)' });
  }
  if (err instanceof multer.MulterError) {
    return res.status(400).json({ success: false, error: err.message });
  }
  if (err) {
    return res.status(400).json({ success: false, error: err?.message ?? 'Upload failed' });
  }
  _next();
});

module.exports = router;
