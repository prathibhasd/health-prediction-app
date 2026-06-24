// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
const express = require('express');
const router = express.Router();
const path = require('path');
const fs = require('fs');
const multer = require('multer');
const pool = require('../config/db');
const authenticate = require('../middleware/auth');

// All expense routes require authentication
router.use(authenticate);

// ── Multipart uploads (receipts / bills) — migration 020_expense_documents.sql ─
const phase6Dir = path.join(__dirname, '../../uploads/expenses/phase6');
if (!fs.existsSync(phase6Dir)) fs.mkdirSync(phase6Dir, { recursive: true });

const expenseDocsUpload = multer({
  storage: multer.diskStorage({
    destination: (req, file, cb) => cb(null, phase6Dir),
    filename: (req, file, cb) => {
      const ext = path.extname(file.originalname).toLowerCase() || '.bin';
      cb(null, `exp_${Date.now()}_${Math.random().toString(36).slice(2, 10)}${ext}`);
    },
  }),
  limits: { fileSize: 5 * 1024 * 1024 },
});

/** Run multer only for multipart POST/PUT (Add Expense / Expense Report). */
function maybeExpenseDocuments(req, res, next) {
  const ct = req.headers['content-type'] || '';
  if (ct.includes('multipart/form-data')) {
    return expenseDocsUpload.array('documents', 20)(req, res, next);
  }
  next();
}

function unlinkUploadedFiles(files) {
  for (const f of files || []) {
    try {
      fs.unlinkSync(path.join(phase6Dir, f.filename));
    } catch (_) { /* ignore */ }
  }
}

/** @param {(q:string,p?:any[])=>Promise<any>} execQuery */
async function persistExpenseDocuments(execQuery, expenseId, files) {
  if (!files?.length) return null;
  let firstUrl = null;
  for (const f of files) {
    const rel = `/uploads/expenses/phase6/${f.filename}`;
    if (!firstUrl) firstUrl = rel;
    await execQuery(
      'INSERT INTO expense_documents (expense_id, file_url, file_name) VALUES ($1, $2, $3)',
      [expenseId, rel, f.originalname || f.filename]
    );
  }
  return firstUrl;
}

function validateExpenseRow(tourPlanId, categoryId, amountNum, gstRateNum, expenseDate) {
  if (!tourPlanId || !categoryId || amountNum === undefined || gstRateNum === undefined || !expenseDate) {
    return 'tourPlanId, categoryId, amount, gstRate, expenseDate are required';
  }
  if (isNaN(amountNum) || amountNum <= 0) return 'amount must be a positive number';
  if (![0, 5, 12, 18, 28].includes(gstRateNum)) return 'gstRate must be one of 0, 5, 12, 18, 28';
  if (amountNum > 1000000) return 'amount cannot exceed ₹10,00,000';
  if (isNaN(new Date(expenseDate).getTime())) return 'expenseDate is invalid';
  return null;
}

// ── GET /categories ───────────────────────────────────────────────────────────
router.get('/categories', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name, icon, color FROM expense_categories ORDER BY name'
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Phase6] GET /categories error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch categories' });
  }
});

// ── GET /dropdowns ────────────────────────────────────────────────────────────
// Returns expense_categories + gst_rates for expense form selectors.
router.get('/dropdowns', async (req, res) => {
  try {
    const [catRes, gstRes] = await Promise.all([
      pool.query('SELECT id, name, icon, color FROM expense_categories ORDER BY name'),
      pool.query('SELECT id, rate, label FROM gst_rates WHERE is_active = TRUE ORDER BY rate'),
    ]);
    res.json({
      success: true,
      data: {
        categories: catRes.rows,
        gstRates:   gstRes.rows,
      },
    });
  } catch (err) {
    console.error('[Phase6] GET /dropdowns error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch dropdowns' });
  }
});

// ── GET /flat-rate-used ───────────────────────────────────────────────────────
// Returns whether the user has already used a flat-rate outstation claim
// for the given month.  Query: ?month=YYYY-MM
// Must be before /:id to avoid param capture.
router.get('/flat-rate-used', async (req, res) => {
  const { month } = req.query;
  if (!month || !/^\d{4}-\d{2}$/.test(month)) {
    return res.status(400).json({ success: false, error: 'month required (YYYY-MM)' });
  }
  try {
    const result = await pool.query(
      `SELECT id, expense_date
         FROM tp_expenses
        WHERE user_id    = $1
          AND TO_CHAR(COALESCE(start_date, expense_date), 'YYYY-MM') = $2
          AND zone       = 'outstation'
          AND use_flat_rate = TRUE
          AND status NOT IN ('rejected')
        LIMIT 1`,
      [req.user.userId, month]
    );
    const row = result.rows[0];
    res.json({
      success:    true,
      used:       !!row,
      claim_date: row ? row.expense_date : null,
    });
  } catch (err) {
    console.error('[Expenses] GET /flat-rate-used error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to check flat rate usage' });
  }
});

// ── GET /export ───────────────────────────────────────────────────────────────
// Must be declared before /:id to avoid being caught by the param route
router.get('/export', async (req, res) => {
  const { tourPlanId } = req.query;
  if (!tourPlanId) {
    return res.status(400).json({ success: false, error: 'tourPlanId is required' });
  }

  try {
    const result = await pool.query(
      `SELECT e.expense_date, c.name AS category, e.description,
              e.amount, e.gst_rate, e.gst_amount, e.total_amount, e.status
       FROM expenses e
       JOIN expense_categories c ON c.id = e.category_id
       WHERE e.tour_plan_id = $1 AND e.user_id = $2
       ORDER BY e.expense_date`,
      [tourPlanId, req.user.userId]
    );

    const headers = ['Date', 'Category', 'Description', 'Amount', 'GST Rate', 'GST Amount', 'Total', 'Status'];
    const rows = result.rows.map(r => [
      r.expense_date,
      r.category,
      r.description || '',
      r.amount,
      `${r.gst_rate}%`,
      r.gst_amount,
      r.total_amount,
      r.status,
    ]);

    const escape = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`;
    const csv = [headers, ...rows]
      .map(row => row.map(escape).join(','))
      .join('\n');

    res.setHeader('Content-Type', 'text/csv');
    res.setHeader('Content-Disposition', `attachment; filename="expenses-${tourPlanId}.csv"`);
    res.send(csv);
  } catch (err) {
    console.error('[Phase6] GET /export error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to export expenses' });
  }
});

// ── GET / ─────────────────────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  const { tourPlanId, month, status, page = '1', limit = '20' } = req.query;

  if (!tourPlanId) {
    return res.status(400).json({ success: false, error: 'tourPlanId is required' });
  }

  const pageNum  = Math.max(1, parseInt(page) || 1);
  const limitNum = Math.min(100, Math.max(1, parseInt(limit) || 20));
  const offset   = (pageNum - 1) * limitNum;

  // agentId param lets CA/RBE fetch a specific agent's expenses
  const targetUserId = req.query.agentId ? parseInt(req.query.agentId) : req.user.userId;
  const conditions = ['e.tour_plan_id = $1', 'e.user_id = $2'];
  const params     = [tourPlanId, targetUserId];
  let   idx        = 3;

  if (month) {
    conditions.push(`TO_CHAR(e.expense_date, 'YYYY-MM') = $${idx++}`);
    params.push(month);
  }
  if (status && ['pending', 'approved', 'rejected'].includes(status)) {
    conditions.push(`e.status = $${idx++}`);
    params.push(status);
  }

  const where = conditions.join(' AND ');

  try {
    const [dataRes, summaryRes, countRes] = await Promise.all([
      pool.query(
        `SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.color AS category_color
         FROM expenses e
         JOIN expense_categories c ON c.id = e.category_id
         WHERE ${where}
         ORDER BY e.expense_date DESC, e.created_at DESC
         LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(
        `SELECT COALESCE(SUM(e.amount), 0)        AS "totalAmount",
                COALESCE(SUM(e.gst_amount), 0)    AS "totalGst",
                COALESCE(SUM(e.total_amount), 0)  AS "grandTotal",
                COUNT(*)                          AS count
         FROM expenses e WHERE ${where}`,
        params
      ),
      pool.query(
        `SELECT COUNT(*) FROM expenses e WHERE ${where}`,
        params
      ),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: {
        expenses:   dataRes.rows,
        summary:    summaryRes.rows[0],
        pagination: { page: pageNum, limit: limitNum, total, pages: Math.ceil(total / limitNum) },
      },
    });
  } catch (err) {
    console.error('[Phase6] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch expenses' });
  }
});

// ── POST /report-batch ────────────────────────────────────────────────────────
// Consolidated tour-plan expense report: multiple lines + optional shared attachments.
router.post('/report-batch', (req, res, next) => {
  expenseDocsUpload.array('documents', 20)(req, res, (err) => {
    if (err) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return res.status(400).json({ success: false, error: 'Each file must be 5 MB or less' });
      }
      return res.status(400).json({ success: false, error: err.message || 'Upload failed' });
    }
    next();
  });
}, async (req, res) => {
  const { tourPlanId, expenseDate, items } = req.body;
  let parsedItems;
  try {
    parsedItems = typeof items === 'string' ? JSON.parse(items || '[]') : items;
  } catch (e) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: 'items must be valid JSON' });
  }
  if (!Array.isArray(parsedItems) || parsedItems.length === 0) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: 'items must be a non-empty array' });
  }

  const tpId = parseInt(tourPlanId, 10);
  if (!tpId) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: 'tourPlanId is required' });
  }
  if (!expenseDate || isNaN(new Date(expenseDate).getTime())) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: 'expenseDate is required' });
  }

  for (const row of parsedItems) {
    const categoryId = parseInt(row.categoryId, 10);
    const amountNum  = parseFloat(row.amount);
    const gstRateNum = parseFloat(row.gstRate);
    const err = validateExpenseRow(tpId, categoryId, amountNum, gstRateNum, expenseDate);
    if (err) {
      unlinkUploadedFiles(req.files);
      return res.status(400).json({ success: false, error: err });
    }
  }

  const uploaded = req.files || [];
  const relPaths = uploaded.map((f) => `/uploads/expenses/phase6/${f.filename}`);
  const client = await pool.connect();
  const ids = [];
  try {
    await client.query('BEGIN');
    for (const row of parsedItems) {
      const categoryId = parseInt(row.categoryId, 10);
      const amountNum  = parseFloat(row.amount);
      const gstRateNum = parseFloat(row.gstRate);
      const desc = row.description != null ? String(row.description).trim() : '';
      const ins = await client.query(
        `INSERT INTO expenses (tour_plan_id, user_id, category_id, amount, gst_rate, expense_date, description, receipt_url)
         VALUES ($1, $2, $3, $4, $5, $6, $7, NULL)
         RETURNING id`,
        [tpId, req.user.userId, categoryId, amountNum, gstRateNum, expenseDate, desc || null]
      );
      ids.push(ins.rows[0].id);
    }

    for (const expenseId of ids) {
      for (let i = 0; i < uploaded.length; i++) {
        const f = uploaded[i];
        const rel = relPaths[i];
        await client.query(
          'INSERT INTO expense_documents (expense_id, file_url, file_name) VALUES ($1, $2, $3)',
          [expenseId, rel, f.originalname || f.filename]
        );
      }
      if (relPaths.length) {
        await client.query('UPDATE expenses SET receipt_url = $1 WHERE id = $2', [relPaths[0], expenseId]);
      }
    }

    await client.query('COMMIT');
    res.status(201).json({
      success: true,
      data: { ids, count: ids.length },
      message: 'Expense report saved',
    });
  } catch (err) {
    await client.query('ROLLBACK');
    unlinkUploadedFiles(uploaded);
    console.error('[Phase6] POST /report-batch error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to save expense report' });
  } finally {
    client.release();
  }
});

// ── POST / ────────────────────────────────────────────────────────────────────
router.post('/', maybeExpenseDocuments, async (req, res) => {
  const { tourPlanId, categoryId, amount, gstRate, expenseDate, description, receiptUrl } = req.body;

  const amountNum  = parseFloat(amount);
  const gstRateNum = parseFloat(gstRate);
  const err = validateExpenseRow(tourPlanId, categoryId, amountNum, gstRateNum, expenseDate);
  if (err) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: err });
  }

  try {
    let receipt = receiptUrl || null;
    const ins = await pool.query(
      `INSERT INTO expenses (tour_plan_id, user_id, category_id, amount, gst_rate, expense_date, description, receipt_url)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
       RETURNING id`,
      [tourPlanId, req.user.userId, categoryId, amountNum, gstRateNum, expenseDate,
       description || null, receipt]
    );

    const newId = ins.rows[0].id;
    const firstDoc = await persistExpenseDocuments((q, p) => pool.query(q, p), newId, req.files);
    if (firstDoc && !receipt) {
      await pool.query('UPDATE expenses SET receipt_url = $1 WHERE id = $2', [firstDoc, newId]);
    }

    const detail = await pool.query(
      `SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.color AS category_color
       FROM expenses e
       JOIN expense_categories c ON c.id = e.category_id
       WHERE e.id = $1`,
      [newId]
    );

    res.status(201).json({ success: true, data: detail.rows[0], message: 'Expense added successfully' });
  } catch (err) {
    unlinkUploadedFiles(req.files);
    console.error('[Phase6] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create expense' });
  }
});


// ── PATCH /:id/approve ────────────────────────────────────────────────────────
router.patch('/:id/approve', async (req, res) => {
  const { id } = req.params;
  try {
    const result = await pool.query(
      `UPDATE expenses SET status = 'approved', updated_at = NOW()
       WHERE id = $1 RETURNING id, status`,
      [id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Phase6] PATCH /:id/approve error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to approve expense' });
  }
});

// ── PATCH /:id/reject ─────────────────────────────────────────────────────────
router.patch('/:id/reject', async (req, res) => {
  const { id } = req.params;
  try {
    const result = await pool.query(
      `UPDATE expenses SET status = 'rejected', updated_at = NOW()
       WHERE id = $1 RETURNING id, status`,
      [id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Phase6] PATCH /:id/reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject expense' });
  }
});

// ── GET /:id ──────────────────────────────────────────────────────────────────
router.get('/:id', async (req, res) => {
  const { id } = req.params;
  try {
    const result = await pool.query(
      `SELECT e.*,
              c.name  AS category_name,
              c.icon  AS category_icon,
              c.color AS category_color,
              tp.blood_bank_name AS tour_plan_name
       FROM expenses e
       JOIN expense_categories c ON c.id = e.category_id
       LEFT JOIN tour_plans tp   ON tp.id = e.tour_plan_id
       WHERE e.id = $1 AND e.user_id = $2`,
      [id, req.user.userId]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Phase6] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch expense' });
  }
});

// ── PUT /:id ──────────────────────────────────────────────────────────────────
router.put('/:id', maybeExpenseDocuments, async (req, res) => {
  const { id } = req.params;
  const { categoryId, amount, gstRate, expenseDate, description, receiptUrl } = req.body;

  const amountNum  = parseFloat(amount);
  const gstRateNum = parseFloat(gstRate);

  if (isNaN(amountNum) || amountNum <= 0) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: 'amount must be a positive number' });
  }
  if (![0, 5, 12, 18, 28].includes(gstRateNum)) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: 'gstRate must be one of 0, 5, 12, 18, 28' });
  }
  if (amountNum > 1000000) {
    unlinkUploadedFiles(req.files);
    return res.status(400).json({ success: false, error: 'amount cannot exceed ₹10,00,000' });
  }

  try {
    const upd = await pool.query(
      `UPDATE expenses
       SET category_id = $1, amount = $2, gst_rate = $3,
           expense_date = $4, description = $5, receipt_url = $6
       WHERE id = $7 AND user_id = $8
       RETURNING id`,
      [categoryId, amountNum, gstRateNum, expenseDate,
       description || null, receiptUrl || null, id, req.user.userId]
    );
    if (!upd.rows.length) {
      unlinkUploadedFiles(req.files);
      return res.status(404).json({ success: false, error: 'Expense not found or permission denied' });
    }

    if (req.files?.length) {
      await pool.query('DELETE FROM expense_documents WHERE expense_id = $1', [id]);
      const firstIns = await persistExpenseDocuments((q, p) => pool.query(q, p), parseInt(id, 10), req.files);
      if (firstIns) {
        await pool.query('UPDATE expenses SET receipt_url = $1 WHERE id = $2', [firstIns, id]);
      }
    }

    const detail = await pool.query(
      `SELECT e.*, c.name AS category_name, c.icon AS category_icon, c.color AS category_color
       FROM expenses e
       JOIN expense_categories c ON c.id = e.category_id
       WHERE e.id = $1`,
      [upd.rows[0].id]
    );
    res.json({ success: true, data: detail.rows[0] });
  } catch (err) {
    unlinkUploadedFiles(req.files);
    console.error('[Phase6] PUT /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update expense' });
  }
});

// ── DELETE /:id ───────────────────────────────────────────────────────────────
router.delete('/:id', async (req, res) => {
  const { id } = req.params;
  try {
    const check = await pool.query(
      'SELECT id, status FROM expenses WHERE id = $1 AND user_id = $2',
      [id, req.user.userId]
    );
    if (!check.rows.length) {
      return res.status(404).json({ success: false, error: 'Expense not found' });
    }
    if (check.rows[0].status !== 'pending') {
      return res.status(400).json({ success: false, error: 'Only pending expenses can be deleted' });
    }
    await pool.query('DELETE FROM expenses WHERE id = $1', [id]);
    res.json({ success: true, message: 'Expense deleted' });
  } catch (err) {
    console.error('[Phase6] DELETE /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete expense' });
  }
});

// ── POST /overnight-request ───────────────────────────────────────────────────
// Log an overnight-stay approval request for Ex-HQ / Outstation travel.
// Returns: { request_id, status: 'pending' }
router.post('/overnight-request', async (req, res) => {
  const { date, reason = '' } = req.body;
  if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    return res.status(400).json({ success: false, error: 'date required (YYYY-MM-DD)' });
  }
  if (!reason.trim()) {
    return res.status(400).json({ success: false, error: 'reason is required' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO tp_expenses
         (user_id, expense_date, zone, description, remarks,
          food, convention, tel_fax, lodging, sundry,
          bill_available, status)
       VALUES ($1, $2::date, 'overnight_request', 'Overnight stay approval request',
               $3, 0, 0, 0, 0, 0, FALSE, 'sunday_pending')
       RETURNING id`,
      [req.user.userId, date, reason.trim()]
    );
    res.status(201).json({
      success:    true,
      data: {
        request_id: result.rows[0].id,
        status:     'pending',
        message:    'Overnight approval request submitted.',
      },
    });
  } catch (err) {
    console.error('[Expenses] POST /overnight-request error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit overnight request' });
  }
});

// ── POST /submit ──────────────────────────────────────────────────────────────
// Zone-aware T&E claim submission (HQ / Ex-HQ / Outstation).
// For HQ: allowance_amount is placed into `sundry`; all other buckets are 0.
// Returns 409 on duplicate, 423 on month-locked, 201 on success.
router.post('/submit', async (req, res) => {
  const userId = req.user.userId;
  const {
    date,
    zone               = 'hq',
    allowance_amount   = 0,
    remarks            = '',
    tour_plan_verified = false,
    tour_plan_id       = null,
    // ── Outstation-specific ────────────────────────────────────────────────
    start_date,
    end_date,
    nights,
    destination_city,
    city_id,
    city_classification,
    travel_mode,
    travel_ticket_url,
    use_flat_rate       = false,
    flat_rate_amount    = 0,
    lodging_entries,         // array of { night_date, amount, bill_url, gst_number }
    boarding_amount     = 0,
    boarding_bill_urls,
    transit_allowance   = 0,
    laundry_amount      = 0,
    total_amount        = 0,
  } = req.body;

  // Resolve the primary expense_date
  const expDate = start_date || date;
  if (!expDate || !/^\d{4}-\d{2}-\d{2}$/.test(expDate)) {
    return res.status(400).json({
      success: false, error: 'date (or start_date) is required (YYYY-MM-DD)',
    });
  }

  // ── Month-lock check (day > 5 for current month) ─────────────────────────
  const submitDate = new Date(expDate);
  const today      = new Date();
  const sameMonth  =
    submitDate.getFullYear() === today.getFullYear() &&
    submitDate.getMonth()    === today.getMonth();
  if (sameMonth && today.getDate() > 5) {
    return res.status(423).json({
      success: false,
      error:   'Submission deadline has passed. Contact COO for override.',
    });
  }

  // ── Duplicate check ───────────────────────────────────────────────────────
  try {
    const dup = await pool.query(
      `SELECT id FROM tp_expenses
        WHERE user_id      = $1
          AND expense_date = $2::date
          AND zone         = $3
          AND status NOT IN ('rejected')
        LIMIT 1`,
      [userId, expDate, zone]
    );
    if (dup.rows.length) {
      return res.status(409).json({
        success: false,
        error:   'You already have an expense for this date.',
      });
    }

    // ── Compute column values per zone ────────────────────────────────────
    let food = 0, convention = 0, tel_fax = 0, lodging = 0, sundry = 0;
    let metaRemarks = remarks.trim() || null;

    if (zone === 'outstation') {
      if (use_flat_rate) {
        sundry = parseFloat(flat_rate_amount) || parseFloat(total_amount) || 0;
      } else {
        const lodgingTotal = Array.isArray(lodging_entries)
          ? lodging_entries.reduce((s, e) => s + (parseFloat(e.amount) || 0), 0)
          : 0;
        lodging     = lodgingTotal;
        food        = parseFloat(boarding_amount)  || 0;
        tel_fax     = parseFloat(transit_allowance) || 0;
        sundry      = parseFloat(laundry_amount)   || 0;
      }
      // Store full outstation details in remarks as JSON
      const meta = {
        start_date, end_date, nights,
        destination_city, city_id, city_classification,
        travel_mode, travel_ticket_url,
        use_flat_rate,
        lodging_entries: lodging_entries || [],
        boarding_bill_urls: boarding_bill_urls || [],
        user_remarks: remarks.trim() || null,
      };
      metaRemarks = JSON.stringify(meta);
    } else {
      // HQ / Ex-HQ: store allowance_amount in sundry
      sundry = parseFloat(allowance_amount) || 0;
    }

    const result = await pool.query(
      `INSERT INTO tp_expenses
         (user_id, tour_plan_id, expense_date, zone,
          food, convention, tel_fax, lodging, sundry,
          remarks, bill_available,
          tour_plan_verified, allowance_amount, status,
          use_flat_rate, start_date, end_date,
          destination_city, city_id, city_classification,
          travel_mode, travel_ticket_url)
       VALUES ($1, $2, $3::date, $4,
               $5, $6, $7, $8, $9,
               $10, FALSE,
               $11, $12, 'pending',
               $13, $14, $15,
               $16, $17, $18,
               $19, $20)
       RETURNING id, expense_date, zone, total_price, status, created_at`,
      [
        userId,
        tour_plan_id || null,
        expDate,
        zone,
        food, convention, tel_fax, lodging, sundry,
        metaRemarks,
        tour_plan_verified,
        parseFloat(allowance_amount) || 0,
        use_flat_rate,
        start_date || expDate,
        end_date   || expDate,
        destination_city || null,
        city_id ? parseInt(city_id) : null,
        city_classification || null,
        travel_mode || null,
        travel_ticket_url || null,
      ]
    );

    res.status(201).json({
      success: true,
      data:    result.rows[0],
      message: 'Expense submitted successfully.',
    });
  } catch (err) {
    console.error('[Expenses] POST /submit error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to submit expense' });
  }
});

module.exports = router;
