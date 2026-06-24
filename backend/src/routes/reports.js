// ─────────────────────────────────────────────────────────────────────────────
// Reports — admin-level aggregated report endpoints
// Mounted at: /api/reports  (requires authentication, set in app.js)
// ─────────────────────────────────────────────────────────────────────────────
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/reports/bb-city-collections
//
// Returns blood-bank-wise aggregated collection totals for a date range,
// filtered by either blood_bank_ids OR state_ids / city_ids.
//
// Body:
//   { blood_bank_ids: int[], state_ids: int[], city_ids: int[],
//     start_date: "YYYY-MM-DD", end_date: "YYYY-MM-DD" }
//
// Response:
//   { success: true, data: [ { sl_no, blood_bank, planned_qty,
//       total_collected, total_remaining, total_price,
//       total_part_a_price, total_part_b_price, total_part_c_price,
//       total_gst_amt, total_invoice_price } ] }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/bb-city-collections', async (req, res) => {
  const {
    blood_bank_ids = [],
    state_ids      = [],
    city_ids       = [],
    start_date,
    end_date,
  } = req.body;

  // ── Validation ──────────────────────────────────────────────────────────
  if (!start_date || !end_date) {
    return res.status(400).json({
      success: false,
      error: 'start_date and end_date are required',
    });
  }

  const hasBloodBanks  = Array.isArray(blood_bank_ids) && blood_bank_ids.length > 0;
  const hasStateIds    = Array.isArray(state_ids)      && state_ids.length      > 0;
  const hasCityIds     = Array.isArray(city_ids)       && city_ids.length       > 0;

  if (!hasBloodBanks && !hasStateIds && !hasCityIds) {
    return res.status(400).json({
      success: false,
      error: 'Select at least one Blood Bank or a State / City',
    });
  }

  // ── Build dynamic WHERE filter ───────────────────────────────────────────
  // Params: $1 = start_date, $2 = end_date
  const params      = [start_date, end_date];
  let   idx         = 3;
  const filterParts = [];

  if (hasBloodBanks) {
    filterParts.push(`cr.blood_bank_id = ANY($${idx}::int[])`);
    params.push(blood_bank_ids);
    idx++;
  }

  if (hasStateIds) {
    filterParts.push(`bb.state_id = ANY($${idx}::int[])`);
    params.push(state_ids);
    idx++;
  }

  if (hasCityIds) {
    filterParts.push(`bb.city_id = ANY($${idx}::int[])`);
    params.push(city_ids);
    idx++;
  }

  // Combine the geographic / blood-bank parts with OR
  const geoFilter = filterParts.length > 0
    ? `AND (${filterParts.join(' OR ')})`
    : '';

  // ── Full query (requires migration 016 columns) ──────────────────────────
  // Uses: quantity, available_quantity, remaining_quantity,
  //       price, part_a/b/c_invoice_price, collection_total_plasma_price
  const fullSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY bb.name)                               AS sl_no,
      bb.name                                                             AS blood_bank,
      COALESCE(SUM(cr.quantity), 0)::int                                 AS planned_qty,
      COALESCE(SUM(cr.available_quantity), 0)::int                       AS total_collected,
      COALESCE(SUM(cr.remaining_quantity), 0)::int                       AS total_remaining,
      ROUND(COALESCE(SUM(cr.price), 0), 2)                               AS total_price,
      ROUND(COALESCE(SUM(cr.part_a_invoice_price), 0), 2)                AS total_part_a_price,
      ROUND(COALESCE(SUM(cr.part_b_invoice_price), 0), 2)                AS total_part_b_price,
      ROUND(COALESCE(SUM(cr.part_c_invoice_price), 0), 2)                AS total_part_c_price,
      ROUND(
        COALESCE(SUM(cr.collection_total_plasma_price), 0) -
        COALESCE(SUM(
          COALESCE(cr.part_a_invoice_price, 0) +
          COALESCE(cr.part_b_invoice_price, 0) +
          COALESCE(cr.part_c_invoice_price, 0)
        ), 0),
        2
      )                                                                   AS total_gst_amt,
      ROUND(COALESCE(SUM(cr.collection_total_plasma_price), 0), 2)       AS total_invoice_price
    FROM collection_reports cr
    JOIN blood_banks bb ON bb.id = cr.blood_bank_id
    WHERE cr.report_date BETWEEN $1 AND $2
      ${geoFilter}
    GROUP BY bb.id, bb.name
    ORDER BY bb.name
  `;

  // ── Fallback query (base schema only — migration 005 columns) ────────────
  // Uses total_units which has always existed; price columns default to 0.
  const fallbackSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY bb.name)        AS sl_no,
      bb.name                                      AS blood_bank,
      COALESCE(SUM(cr.total_units), 0)::int        AS planned_qty,
      COALESCE(SUM(cr.total_units), 0)::int        AS total_collected,
      0::int                                        AS total_remaining,
      0.00                                          AS total_price,
      0.00                                          AS total_part_a_price,
      0.00                                          AS total_part_b_price,
      0.00                                          AS total_part_c_price,
      0.00                                          AS total_gst_amt,
      0.00                                          AS total_invoice_price
    FROM collection_reports cr
    JOIN blood_banks bb ON bb.id = cr.blood_bank_id
    WHERE cr.report_date BETWEEN $1 AND $2
      ${geoFilter}
    GROUP BY bb.id, bb.name
    ORDER BY bb.name
  `;

  try {
    const result = await pool.query(fullSql, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    // 42703 = undefined_column — migration 016 not yet applied; use base columns
    if (err.code === '42703') {
      console.warn('[Reports] bb-city-collections: extended columns not found, using fallback query');
      try {
        const fallback = await pool.query(fallbackSql, params);
        res.json({ success: true, data: fallback.rows });
      } catch (fallbackErr) {
        console.error('[Reports] POST /bb-city-collections fallback error:', fallbackErr.message);
        res.json({ success: true, data: [] }); // show "No record found" in UI
      }
    } else {
      console.error('[Reports] POST /bb-city-collections error:', err.message);
      res.json({ success: true, data: [] }); // show "No record found" in UI
    }
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/reports/user-collection-summary
// (existing endpoint — matches UrlApi.userCollectionSummary in Flutter)
// ─────────────────────────────────────────────────────────────────────────────
router.post('/user-collection-summary', async (req, res) => {
  const {
    userIds   = [],
    fromDate,
    toDate,
  } = req.body;

  if (!fromDate || !toDate || !userIds.length) {
    return res.status(400).json({
      success: false,
      error: 'userIds, fromDate, and toDate are required',
    });
  }

  const sql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY u.name, bb.name)    AS sl_no,
      u.name                                           AS executive,
      bb.name                                          AS blood_bank,
      TO_CHAR(cr.report_date, 'YYYY-MM-DD')           AS visit_date,
      COALESCE(cr.quantity, 0)                         AS qty,
      COALESCE(cr.available_quantity, 0)               AS avail_qty,
      COALESCE(cr.remaining_quantity, 0)               AS rem_qty,
      ROUND(COALESCE(cr.price, 0), 2)                 AS price,
      ROUND(COALESCE(cr.part_a_invoice_price, 0), 2)  AS part_a_price,
      ROUND(COALESCE(cr.part_b_invoice_price, 0), 2)  AS part_b_price,
      ROUND(COALESCE(cr.part_c_invoice_price, 0), 2)  AS part_c_price,
      COALESCE(gr.rate, 0)                             AS gst,
      ROUND(COALESCE(cr.collection_total_plasma_price, 0), 2) AS total_invoice_price,
      COALESCE(tp_sub.tp_status, '')                  AS tp_status,
      COALESCE(mgr_sub.mgr_status, '')                AS mgr_status,
      COALESCE(ca_sub.ca_status, '')                  AS ca_status
    FROM collection_reports cr
    JOIN users        u  ON u.id  = cr.user_id
    JOIN blood_banks  bb ON bb.id = cr.blood_bank_id
    LEFT JOIN gst_rates gr ON gr.id = cr.gst_rate_id
    LEFT JOIN LATERAL (
      SELECT d.dcr_status AS tp_status
        FROM dcr_submissions d
       WHERE d.collection_report_id = cr.id
       ORDER BY d.submitted_at DESC
       LIMIT 1
    ) tp_sub ON TRUE
    LEFT JOIN LATERAL (
      SELECT da.status AS mgr_status
        FROM dcr_approvals da
       WHERE da.collection_report_id = cr.id
         AND da.approver_level = 'manager'
       ORDER BY da.created_at DESC
       LIMIT 1
    ) mgr_sub ON TRUE
    LEFT JOIN LATERAL (
      SELECT da.status AS ca_status
        FROM dcr_approvals da
       WHERE da.collection_report_id = cr.id
         AND da.approver_level = 'ca'
       ORDER BY da.created_at DESC
       LIMIT 1
    ) ca_sub ON TRUE
    WHERE cr.user_id = ANY($1::int[])
      AND cr.report_date BETWEEN $2 AND $3
    ORDER BY cr.report_date DESC, u.name, bb.name
  `;

  try {
    const result = await pool.query(sql, [userIds, fromDate, toDate]);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Reports] POST /user-collection-summary error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch user collection summary' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/reports/tour-planner-datewise-summary
//
// Returns tour-plan rows for a date range, optionally filtered by user IDs.
//
// Body:
//   { user_ids: int[], start_date: "YYYY-MM-DD", end_date: "YYYY-MM-DD" }
//
// Response:
//   { success: true, data: [ { sl_no, executive, visit_date, tp_type,
//       places, plan_status, mgr_status, ca_status } ] }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/tour-planner-datewise-summary', async (req, res) => {
  const {
    user_ids   = [],
    start_date,
    end_date,
  } = req.body;

  if (!start_date || !end_date) {
    return res.status(400).json({
      success: false,
      error: 'start_date and end_date are required',
    });
  }

  const ids = Array.isArray(user_ids) ? user_ids : [];

  // ── Full query — uses migration-016 columns (manager_status, ca_status) ──
  const fullSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY tp.plan_date, u.full_name) AS sl_no,
      u.full_name                                             AS executive,
      TO_CHAR(tp.plan_date, 'YYYY-MM-DD')                   AS visit_date,
      COALESCE(tpt.label, '')                                AS tp_type,
      TRIM(
        COALESCE(tp.blood_bank_name, '') ||
        CASE
          WHEN tp.blood_bank_name IS NOT NULL AND tp.city IS NOT NULL THEN ', '
          ELSE ''
        END ||
        COALESCE(tp.city, '')
      )                                                       AS places,
      COALESCE(tp.status, '')                                AS plan_status,
      COALESCE(dcr_sub.manager_status, '')                   AS mgr_status,
      COALESCE(dcr_sub.ca_status, '')                        AS ca_status
    FROM tour_plans tp
    JOIN users u ON u.id = tp.user_id
    LEFT JOIN tour_plan_types tpt ON tpt.id = tp.tour_plan_type
    LEFT JOIN LATERAL (
      SELECT d.manager_status, d.ca_status
        FROM dcr_submissions d
       WHERE d.tour_plan_id = tp.id
       ORDER BY d.submitted_at DESC
       LIMIT 1
    ) dcr_sub ON TRUE
    WHERE tp.plan_date BETWEEN $1::date AND $2::date
      AND (ARRAY_LENGTH($3::int[], 1) IS NULL OR tp.user_id = ANY($3::int[]))
    ORDER BY tp.plan_date ASC, u.full_name ASC
  `;

  // ── Fallback query — for older schema without migration-016 columns ────────
  const fallbackSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY tp.plan_date, u.full_name) AS sl_no,
      u.full_name                                             AS executive,
      TO_CHAR(tp.plan_date, 'YYYY-MM-DD')                   AS visit_date,
      COALESCE(tpt.label, '')                                AS tp_type,
      TRIM(
        COALESCE(tp.blood_bank_name, '') ||
        CASE
          WHEN tp.blood_bank_name IS NOT NULL AND tp.city IS NOT NULL THEN ', '
          ELSE ''
        END ||
        COALESCE(tp.city, '')
      )                                                       AS places,
      COALESCE(tp.status, '')                                AS plan_status,
      ''                                                      AS mgr_status,
      ''                                                      AS ca_status
    FROM tour_plans tp
    JOIN users u ON u.id = tp.user_id
    LEFT JOIN tour_plan_types tpt ON tpt.id = tp.tour_plan_type
    WHERE tp.plan_date BETWEEN $1::date AND $2::date
      AND (ARRAY_LENGTH($3::int[], 1) IS NULL OR tp.user_id = ANY($3::int[]))
    ORDER BY tp.plan_date ASC, u.full_name ASC
  `;

  const params = [start_date, end_date, ids];

  try {
    const result = await pool.query(fullSql, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    if (err.code === '42703') {
      // undefined_column — migration 016 not applied; fall back to base schema
      console.warn('[Reports] tour-planner-datewise-summary: extended columns not found, using fallback');
      try {
        const fallback = await pool.query(fallbackSql, params);
        res.json({ success: true, data: fallback.rows });
      } catch (fallbackErr) {
        console.error('[Reports] POST /tour-planner-datewise-summary fallback error:', fallbackErr.message);
        res.json({ success: true, data: [] });
      }
    } else {
      console.error('[Reports] POST /tour-planner-datewise-summary error:', err.message);
      res.json({ success: true, data: [] });
    }
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/reports/user-expenses-summary
//
// Returns TP-expense rows per executive for a date range.
// Source table: tp_expenses (migration 017) — flat schema with
//   food / convention / tel_fax / lodging / sundry columns.
//
// Body:
//   { user_ids: int[], start_date: "YYYY-MM-DD", end_date: "YYYY-MM-DD" }
//
// Response:
//   { success: true, data: [ { sl_no, executive, date, description,
//       food, convention, tel_fax, lodging, sundry, total_price } ] }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/user-expenses-summary', async (req, res) => {
  const {
    user_ids   = [],
    start_date,
    end_date,
  } = req.body;

  if (!start_date || !end_date) {
    return res.status(400).json({
      success: false,
      error: 'start_date and end_date are required',
    });
  }

  const ids = Array.isArray(user_ids) ? user_ids : [];

  const sql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY tpe.expense_date, u.full_name) AS sl_no,
      u.full_name                                                 AS executive,
      TO_CHAR(tpe.expense_date, 'YYYY-MM-DD')                   AS date,
      COALESCE(tpe.description, '')                              AS description,
      COALESCE(tpe.food,        0)                               AS food,
      COALESCE(tpe.convention,  0)                               AS convention,
      COALESCE(tpe.tel_fax,     0)                               AS tel_fax,
      COALESCE(tpe.lodging,     0)                               AS lodging,
      COALESCE(tpe.sundry,      0)                               AS sundry,
      COALESCE(tpe.total_price, 0)                               AS total_price
    FROM tp_expenses tpe
    JOIN users u ON u.id = tpe.user_id
    WHERE tpe.expense_date BETWEEN $1::date AND $2::date
      AND (ARRAY_LENGTH($3::int[], 1) IS NULL OR tpe.user_id = ANY($3::int[]))
    ORDER BY tpe.expense_date ASC, u.full_name ASC
  `;

  try {
    const result = await pool.query(sql, [start_date, end_date, ids]);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Reports] POST /user-expenses-summary error:', err.message);
    res.json({ success: true, data: [] }); // show "No record found" in UI
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/reports/dcr-summary
//
// Returns DCR submission rows for a date range, optionally filtered by
// agent user IDs.
//
// Body:
//   { user_ids: int[], start_date: "YYYY-MM-DD", end_date: "YYYY-MM-DD" }
//
// Response:
//   { success: true, data: [ { sl_no, executive, tp_id, date, tp_type,
//       tour_plan, qty, remarks, tp_status, mgr_status, ca_status,
//       avail_qty } ] }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/dcr-summary', async (req, res) => {
  const {
    user_ids   = [],
    start_date,
    end_date,
  } = req.body;

  if (!start_date || !end_date) {
    return res.status(400).json({
      success: false,
      error: 'start_date and end_date are required',
    });
  }

  const ids = Array.isArray(user_ids) ? user_ids : [];

  // ── Full query — uses migration-016 columns (manager_status, ca_status,
  //    visit_date) and migration-015 (tour_plan_types, blood_bank_name, city)
  const fullSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY dcr.visit_date, u.full_name) AS sl_no,
      u.full_name                                               AS executive,
      COALESCE(dcr.tour_plan_id, 0)                            AS tp_id,
      TO_CHAR(dcr.visit_date, 'YYYY-MM-DD')                   AS date,
      COALESCE(tpt.label, '')                                   AS tp_type,
      TRIM(
        COALESCE(tp.blood_bank_name, '') ||
        CASE
          WHEN tp.blood_bank_name IS NOT NULL AND tp.city IS NOT NULL THEN ', '
          ELSE ''
        END ||
        COALESCE(tp.city, '')
      )                                                         AS tour_plan,
      COALESCE(dcr.total_visits, 0)                            AS qty,
      COALESCE(dcr.rejection_remarks, '')                      AS remarks,
      COALESCE(dcr.status, '')                                  AS tp_status,
      COALESCE(dcr.manager_status, '')                          AS mgr_status,
      COALESCE(dcr.ca_status, '')                               AS ca_status,
      COALESCE(dcr.blood_bank_count, 0)                        AS avail_qty
    FROM dcr_submissions dcr
    JOIN users u ON u.id = dcr.agent_id
    LEFT JOIN tour_plans tp ON tp.id = dcr.tour_plan_id
    LEFT JOIN tour_plan_types tpt ON tpt.id = tp.tour_plan_type
    WHERE dcr.visit_date BETWEEN $1::date AND $2::date
      AND (ARRAY_LENGTH($3::int[], 1) IS NULL OR dcr.agent_id = ANY($3::int[]))
    ORDER BY dcr.visit_date ASC, u.full_name ASC
  `;

  // ── Fallback query — for older schema without migration-016 visit_date /
  //    manager_status / ca_status columns; uses submission_date instead.
  const fallbackSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY dcr.submission_date, u.full_name) AS sl_no,
      u.full_name                                                     AS executive,
      COALESCE(dcr.tour_plan_id, 0)                                  AS tp_id,
      TO_CHAR(dcr.submission_date, 'YYYY-MM-DD')                    AS date,
      ''                                                               AS tp_type,
      ''                                                               AS tour_plan,
      COALESCE(dcr.total_visits, 0)                                  AS qty,
      COALESCE(dcr.rejection_remarks, '')                             AS remarks,
      COALESCE(dcr.status, '')                                         AS tp_status,
      ''                                                               AS mgr_status,
      ''                                                               AS ca_status,
      COALESCE(dcr.blood_bank_count, 0)                              AS avail_qty
    FROM dcr_submissions dcr
    JOIN users u ON u.id = dcr.agent_id
    WHERE dcr.submission_date BETWEEN $1::date AND $2::date
      AND (ARRAY_LENGTH($3::int[], 1) IS NULL OR dcr.agent_id = ANY($3::int[]))
    ORDER BY dcr.submission_date ASC, u.full_name ASC
  `;

  const params = [start_date, end_date, ids];

  try {
    const result = await pool.query(fullSql, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    if (err.code === '42703') {
      // undefined_column — migration 016 not applied; fall back to base schema
      console.warn('[Reports] dcr-summary: extended columns not found, using fallback');
      try {
        const fallback = await pool.query(fallbackSql, params);
        res.json({ success: true, data: fallback.rows });
      } catch (fallbackErr) {
        console.error('[Reports] POST /dcr-summary fallback error:', fallbackErr.message);
        res.json({ success: true, data: [] });
      }
    } else {
      console.error('[Reports] POST /dcr-summary error:', err.message);
      res.json({ success: true, data: [] });
    }
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/reports/dcr-expenses-summary
//
// Returns combined DCR + TP-Expense rows for a date range.
// Source tables: dcr_submissions (LEFT JOIN tp_expenses on agent_id + date)
//
// Actual schema notes:
//   dcr_submissions.agent_id     — the field agent's user id
//   dcr_submissions.visit_date   — migration-016 column (fallback: submission_date)
//   dcr_submissions.manager_status / ca_status — migration-016 columns
//   tp_expenses.user_id, expense_date, convention (NOT conveyance)
//   tp_expenses.total_price      — GENERATED ALWAYS AS (food+convention+tel_fax+lodging+sundry)
//
// Body:
//   { user_ids: int[], start_date: "YYYY-MM-DD", end_date: "YYYY-MM-DD" }
//
// Response:
//   { success: true, data: [ { sl_no, executive, tp, date, tp_type, tour_plan,
//       qty, remarks, tp_status, mgr_status, ca_status, avail_qty,
//       expense_description, food, conveyance, tel_fax, lodging, sundry,
//       total_expense } ] }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/dcr-expenses-summary', async (req, res) => {
  const {
    user_ids   = [],
    start_date,
    end_date,
  } = req.body;

  if (!start_date || !end_date) {
    return res.status(400).json({
      success: false,
      error: 'start_date and end_date are required',
    });
  }

  const ids = Array.isArray(user_ids) ? user_ids : [];

  // ── Full query — uses migration-016 columns (visit_date, manager_status,
  //    ca_status) and migration-015 (tour_plan_types, blood_bank_name, city)
  const fullSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY dcr.visit_date, u.full_name) AS sl_no,
      u.full_name || ' (' || COALESCE(r.name, '') || ')'       AS executive,
      COALESCE(dcr.tour_plan_id, 0)                             AS tp,
      TO_CHAR(dcr.visit_date, 'YYYY-MM-DD')                    AS date,
      COALESCE(tpt.label, '')                                    AS tp_type,
      TRIM(
        COALESCE(tp.blood_bank_name, '') ||
        CASE
          WHEN tp.blood_bank_name IS NOT NULL AND tp.city IS NOT NULL THEN ', '
          ELSE ''
        END ||
        COALESCE(tp.city, '')
      )                                                          AS tour_plan,
      COALESCE(dcr.total_visits, 0)                             AS qty,
      COALESCE(dcr.rejection_remarks, '')                       AS remarks,
      COALESCE(dcr.status, '')                                   AS tp_status,
      COALESCE(dcr.manager_status, '')                           AS mgr_status,
      COALESCE(dcr.ca_status, '')                                AS ca_status,
      COALESCE(dcr.blood_bank_count, 0)                         AS avail_qty,
      COALESCE(tpe.description, '')                              AS expense_description,
      COALESCE(tpe.food,        0)                               AS food,
      COALESCE(tpe.convention,  0)                               AS conveyance,
      COALESCE(tpe.tel_fax,     0)                               AS tel_fax,
      COALESCE(tpe.lodging,     0)                               AS lodging,
      COALESCE(tpe.sundry,      0)                               AS sundry,
      COALESCE(tpe.total_price, 0)                               AS total_expense
    FROM dcr_submissions dcr
    JOIN  users u  ON u.id  = dcr.agent_id
    LEFT JOIN roles r       ON r.id  = u.role_id
    LEFT JOIN tour_plans tp ON tp.id = dcr.tour_plan_id
    LEFT JOIN tour_plan_types tpt ON tpt.id = tp.tour_plan_type
    LEFT JOIN tp_expenses tpe
           ON tpe.user_id      = dcr.agent_id
          AND tpe.expense_date = dcr.visit_date
    WHERE dcr.visit_date BETWEEN $1::date AND $2::date
      AND (ARRAY_LENGTH($3::int[], 1) IS NULL OR dcr.agent_id = ANY($3::int[]))
    ORDER BY dcr.visit_date ASC, u.full_name ASC
  `;

  // ── Fallback — for older schema without migration-016 visit_date /
  //    manager_status / ca_status columns; uses submission_date instead.
  const fallbackSql = `
    SELECT
      ROW_NUMBER() OVER (ORDER BY dcr.submission_date, u.full_name) AS sl_no,
      u.full_name || ' (' || COALESCE(r.name, '') || ')'            AS executive,
      COALESCE(dcr.tour_plan_id, 0)                                  AS tp,
      TO_CHAR(dcr.submission_date, 'YYYY-MM-DD')                    AS date,
      ''                                                              AS tp_type,
      ''                                                              AS tour_plan,
      COALESCE(dcr.total_visits, 0)                                  AS qty,
      COALESCE(dcr.rejection_remarks, '')                            AS remarks,
      COALESCE(dcr.status, '')                                        AS tp_status,
      ''                                                              AS mgr_status,
      ''                                                              AS ca_status,
      COALESCE(dcr.blood_bank_count, 0)                              AS avail_qty,
      COALESCE(tpe.description, '')                                   AS expense_description,
      COALESCE(tpe.food,        0)                                    AS food,
      COALESCE(tpe.convention,  0)                                    AS conveyance,
      COALESCE(tpe.tel_fax,     0)                                    AS tel_fax,
      COALESCE(tpe.lodging,     0)                                    AS lodging,
      COALESCE(tpe.sundry,      0)                                    AS sundry,
      COALESCE(tpe.total_price, 0)                                    AS total_expense
    FROM dcr_submissions dcr
    JOIN  users u  ON u.id  = dcr.agent_id
    LEFT JOIN roles r       ON r.id  = u.role_id
    LEFT JOIN tp_expenses tpe
           ON tpe.user_id      = dcr.agent_id
          AND tpe.expense_date = dcr.submission_date
    WHERE dcr.submission_date BETWEEN $1::date AND $2::date
      AND (ARRAY_LENGTH($3::int[], 1) IS NULL OR dcr.agent_id = ANY($3::int[]))
    ORDER BY dcr.submission_date ASC, u.full_name ASC
  `;

  const params = [start_date, end_date, ids];

  try {
    const result = await pool.query(fullSql, params);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    if (err.code === '42703') {
      // undefined_column — migration 016 not applied; fall back to base schema
      console.warn('[Reports] dcr-expenses-summary: extended columns not found, using fallback');
      try {
        const fallback = await pool.query(fallbackSql, params);
        res.json({ success: true, data: fallback.rows });
      } catch (fallbackErr) {
        console.error('[Reports] POST /dcr-expenses-summary fallback error:', fallbackErr.message);
        res.json({ success: true, data: [] });
      }
    } else {
      console.error('[Reports] POST /dcr-expenses-summary error:', err.message);
      res.json({ success: true, data: [] });
    }
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/reports/checkin-checkout-summary
//
// Returns check-in / check-out records for one or more field executives
// within a date range.  user_ids = [] means all executives.
//
// Body:
//   { user_ids: int[], start_date: "YYYY-MM-DD", end_date: "YYYY-MM-DD" }
//
// Response:
//   { success: true, data: [{ sl_no, executive, date,
//       check_in, check_out, working_duration,
//       total_km_travelled, total_pings,
//       reporting_pings, non_reporting_pings }] }
//
// Table: agent_attendance  (columns added by migration 021)
// ─────────────────────────────────────────────────────────────────────────────
router.post('/checkin-checkout-summary', async (req, res) => {
  const { user_ids = [], start_date, end_date } = req.body;

  if (!start_date || !end_date) {
    return res.status(400).json({
      success: false,
      error: 'start_date and end_date are required',
    });
  }

  const ids = Array.isArray(user_ids) ? user_ids.map(Number).filter(Boolean) : [];

  try {
    const result = await pool.query(
      `SELECT
         ROW_NUMBER() OVER (ORDER BY c.attendance_date, u.full_name) AS sl_no,
         u.full_name                                                   AS executive,
         TO_CHAR(c.attendance_date, 'YYYY-MM-DD')                     AS date,

         COALESCE(
           TO_CHAR(c.checked_in_at  AT TIME ZONE 'Asia/Kolkata', 'HH12:MI AM'),
           '-'
         )                                                             AS check_in,

         COALESCE(
           TO_CHAR(c.checked_out_at AT TIME ZONE 'Asia/Kolkata', 'HH12:MI AM'),
           '-'
         )                                                             AS check_out,

         CASE
           WHEN c.work_duration_minutes IS NULL THEN '-'
           ELSE LPAD((c.work_duration_minutes / 60)::text, 2, '0') || ':' ||
                LPAD((c.work_duration_minutes % 60)::text, 2, '0') || ' hrs'
         END                                                           AS working_duration,

         TO_CHAR(COALESCE(c.total_km_travelled, 0), 'FM999990.00') || ' km'
                                                                       AS total_km_travelled,

         COALESCE(c.total_pings,         0)                           AS total_pings,
         COALESCE(c.reporting_pings,     0)                           AS reporting_pings,
         COALESCE(c.non_reporting_pings, 0)                           AS non_reporting_pings

       FROM agent_attendance c
       JOIN users            u ON u.id = c.user_id
       WHERE
         (ARRAY_LENGTH($1::int[], 1) IS NULL OR c.user_id = ANY($1::int[]))
         AND c.attendance_date BETWEEN $2::date AND $3::date
       ORDER BY c.attendance_date ASC, u.full_name ASC`,
      [ids, start_date, end_date]
    );

    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Reports] POST /checkin-checkout-summary error:', err.message);
    res.json({ success: true, data: [] });
  }
});

module.exports = router;
