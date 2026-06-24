const express = require('express');
const router = express.Router();
const pool = require('../config/db');
const auth = require('../middleware/auth');

// All routes require authentication
router.use(auth);

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/report-visits/visits
// Returns all collection_reports for the logged-in user as VisitModel-shaped
// objects so the Manage Visits screen can display them.
// Optional query params: ?month=YYYY-MM  (filter to a specific month)
// ─────────────────────────────────────────────────────────────────────────────
router.get('/visits', async (req, res) => {
  const { month, user_id } = req.query; // e.g. "2026-03", "42"

  // Managers / RBE / Admins see all agents' reports; agents see only their own
  const MANAGER_ROLES = [1, 2, 6, 18, 19];
  const isManager = MANAGER_ROLES.includes(req.user.roleId);

  try {
    const params = [];
    let whereClause = '';

    if (!isManager) {
      params.push(req.user.userId);
      whereClause = `WHERE cr.user_id = $${params.length}`;
    } else if (user_id) {
      params.push(parseInt(user_id, 10));
      whereClause = `WHERE cr.user_id = $${params.length}`;
    } else {
      whereClause = 'WHERE 1=1';
    }

    if (month) {
      params.push(month);
      whereClause += ` AND TO_CHAR(cr.report_date, 'YYYY-MM') = $${params.length}`;
    }

    const result = await pool.query(
      `SELECT
         cr.id,
         cr.report_date          AS visit_date,
         cr.blood_bank_id,
         bb.name                 AS blood_bank_name,
         COALESCE(bb.city, '')   AS city,
         cr.visit_type,
         cr.status               AS dcr_status,
         cr.remarks              AS notes,
         cr.total_units          AS collected_units,
         tp.quantity             AS target_units,
         (cr.new_donors_registered + cr.repeat_donors) AS donors_contacted,
         cr.repeat_donors        AS donors_donated,
         cr.submitted_at,
         cr.approved_at,
         cr.collection_time,
         cr.tour_plan_id,
         cr.user_id              AS agent_id,
         u.full_name             AS agent_name,
         u.email                 AS agent_email
       FROM collection_reports cr
       LEFT JOIN blood_banks bb ON bb.id = cr.blood_bank_id
       LEFT JOIN tour_plans tp ON tp.id = cr.tour_plan_id
       LEFT JOIN users u ON u.id = cr.user_id
       ${whereClause}
       ORDER BY cr.report_date DESC, cr.created_at DESC`,
      params
    );

    // Attach document URLs
    const ids = result.rows.map(r => r.id);
    let docMap = {};
    if (ids.length > 0) {
      const docsResult = await pool.query(
        `SELECT collection_report_id, COALESCE(file_url, filename) AS url
         FROM collection_documents
         WHERE collection_report_id = ANY($1::int[])`,
        [ids]
      );
      for (const d of docsResult.rows) {
        if (!docMap[d.collection_report_id]) docMap[d.collection_report_id] = [];
        docMap[d.collection_report_id].push(d.url);
      }
    }

    const visits = result.rows.map(r => ({
      id: r.id,
      visit_date: r.visit_date,
      blood_bank_id: r.blood_bank_id,
      blood_bank_name: r.blood_bank_name ?? '',
      city: r.city ?? '',
      visit_type: r.visit_type,
      dcr_status: r.dcr_status,
      purpose: '',
      notes: r.notes,
      collected_units: r.collected_units != null ? Number(r.collected_units) : null,
      target_units: r.target_units != null ? Number(r.target_units) : null,
      donors_contacted: r.donors_contacted != null ? Number(r.donors_contacted) : null,
      donors_donated: r.donors_donated != null ? Number(r.donors_donated) : null,
      submitted_at: r.submitted_at,
      approved_at: r.approved_at,
      agent_id: r.agent_id,
      agent_name: r.agent_name ?? '',
      agent_email: r.agent_email ?? '',
      documents: docMap[r.id] ?? [],
    }));

    res.json({ success: true, data: visits });
  } catch (err) {
    console.error('[Phase5] GET /visits error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/report-visits/dropdowns
// Returns visit_types (with colors) and blood_banks for form selectors.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/dropdowns', async (req, res) => {
  try {
    const [vtRes, bbRes] = await Promise.all([
      pool.query('SELECT id, slug, label, color FROM visit_types ORDER BY id'),
      pool.query('SELECT id, name, city FROM blood_banks WHERE is_active = TRUE ORDER BY name'),
    ]);
    res.json({
      success: true,
      data: {
        visitTypes: vtRes.rows,
        bloodBanks: bbRes.rows,
      },
    });
  } catch (err) {
    console.error('[Phase5] GET /dropdowns error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/report-visits/day?date=YYYY-MM-DD
// Returns all collection_reports for the logged-in user on a given date,
// joined with blood_bank name and visit type from visits table.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/day', async (req, res) => {
  const { date } = req.query;
  if (!date) {
    return res.status(400).json({ success: false, error: 'date query param required (YYYY-MM-DD)' });
  }
  try {
    const result = await pool.query(
      `SELECT
         cr.id,
         cr.visit_id,
         cr.tour_plan_id,
         cr.blood_bank_id,
         bb.name            AS blood_bank_name,
         bb.city,
         cr.report_date,
         cr.visit_type,
         cr.whole_blood_units,
         cr.platelets_units,
         cr.plasma_units,
         cr.packed_rbc_units,
         cr.total_units,
         cr.invoice_price_per_unit,
         cr.gst_percent,
         cr.total_invoice_price,
         cr.part_a_invoice_price,
         cr.part_b_invoice_price,
         cr.part_c_invoice_price,
         cr.boxes_count,
         cr.transport_mode,
         cr.courier_name,
         cr.warehouse_name,
         cr.new_donors_registered,
         cr.repeat_donors,
         cr.donor_followups,
         cr.contact_person,
         cr.contact_phone,
         cr.plasma_price,
         cr.sourcing_gst_percent,
         cr.litres_collected,
         cr.total_plasma_value,
         cr.remarks,
         cr.collection_time,
         cr.gps_lat,
         cr.gps_lng,
         cr.status,
         cr.submitted_at,
         cr.approved_at,
         cr.created_at,
         cr.updated_at
       FROM collection_reports cr
       LEFT JOIN blood_banks bb ON bb.id = cr.blood_bank_id
       WHERE cr.user_id = $1
         AND cr.report_date = $2
       ORDER BY cr.collection_time ASC NULLS LAST`,
      [req.user.userId, date]
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Phase5] GET /day error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/report-visits/dcr-status?date=YYYY-MM-DD
// Returns the daily_visit_report header (DCR) for the logged-in user on a date.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/dcr-status', async (req, res) => {
  const { date } = req.query;
  if (!date) {
    return res.status(400).json({ success: false, error: 'date query param required (YYYY-MM-DD)' });
  }
  try {
    const result = await pool.query(
      `SELECT
         id,
         user_id,
         report_date,
         total_visits,
         total_collection_units,
         total_sourcing_contacts,
         dcr_status,
         submitted_at,
         approved_at,
         rejection_remarks,
         created_at,
         updated_at
       FROM daily_visit_reports
       WHERE user_id = $1
         AND report_date = $2`,
      [req.user.userId, date]
    );
    if (result.rows.length === 0) {
      return res.json({ success: true, data: null });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Phase5] GET /dcr-status error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/report-visits/visit/add
// Creates a new collection_report from a tour-plan update (no visit_id needed).
// Body: { tourPlanId, bloodBankId, reportDate, visitType,
//         wholeBloodUnits, plateletsUnits, plasmaUnits, packedRbcUnits,
//         invoicePricePerUnit, gstPercent, totalInvoicePrice,
//         boxesCount, transportMode, courierName, warehouseName,
//         newDonorsRegistered, repeatDonors, donorFollowups,
//         contactPerson, contactPhone,
//         plasmaPrice, sourcingGstPercent, litresCollected, totalPlasmaValue,
//         remarks }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/visit/add', async (req, res) => {
  const {
    tourPlanId,
    bloodBankId,
    reportDate,
    visitType = 'collection',
    // Collection units
    wholeBloodUnits = 0,
    plateletsUnits = 0,
    plasmaUnits = 0,
    packedRbcUnits = 0,
    // Invoice / pricing
    invoicePricePerUnit = 0,
    gstPercent = 0,
    totalInvoicePrice = 0,
    partAInvoicePrice = 0,
    partBInvoicePrice = 0,
    partCInvoicePrice = 0,
    includeGst = false,
    // Transport
    boxesCount = 0,
    transportMode,
    courierName,
    warehouseName,
    // Donor activity
    newDonorsRegistered = 0,
    repeatDonors = 0,
    donorFollowups = 0,
    // Sourcing
    contactPerson,
    contactPhone,
    plasmaPrice = 0,
    sourcingGstPercent = 0,
    litresCollected = 0,
    totalPlasmaValue = 0,
    // Shared
    remarks,
    collectionTime,
    gpsLat,
    gpsLng,
  } = req.body;

  if (!reportDate) {
    return res.status(400).json({ success: false, error: 'reportDate is required' });
  }

  // Treat 0 as null (sourcing plans may have no blood bank)
  const resolvedBloodBankId = bloodBankId && Number(bloodBankId) > 0
    ? Number(bloodBankId) : null;

  const totalUnits =
    Number(wholeBloodUnits) + Number(plateletsUnits) +
    Number(plasmaUnits) + Number(packedRbcUnits);

  try {
    let result;
    if (tourPlanId) {
      // Use UPSERT for tour-plan based reports to prevent duplicate counts
      result = await pool.query(
        `INSERT INTO collection_reports
           (tour_plan_id, user_id, blood_bank_id, report_date, visit_type,
            whole_blood_units, platelets_units, plasma_units, packed_rbc_units,
            invoice_price_per_unit, gst_percent, total_invoice_price,
            part_a_invoice_price, part_b_invoice_price, part_c_invoice_price, include_gst,
            boxes_count, transport_mode, courier_name, warehouse_name,
            new_donors_registered, repeat_donors, donor_followups, total_units,
            contact_person, contact_phone,
            plasma_price, sourcing_gst_percent, litres_collected, total_plasma_value,
            remarks, collection_time, gps_lat, gps_lng, status)
         VALUES
           ($1, $2, $3, $4, $5,
            $6, $7, $8, $9,
            $10, $11, $12,
            $13, $14, $15, $16,
            $17, $18, $19, $20,
            $21, $22, $23, $24,
            $25, $26,
            $27, $28, $29, $30,
            $31, $32, $33, $34, 'draft')
         ON CONFLICT (user_id, report_date, tour_plan_id) DO UPDATE SET
            blood_bank_id          = EXCLUDED.blood_bank_id,
            visit_type             = EXCLUDED.visit_type,
            whole_blood_units      = EXCLUDED.whole_blood_units,
            platelets_units        = EXCLUDED.platelets_units,
            plasma_units           = EXCLUDED.plasma_units,
            packed_rbc_units       = EXCLUDED.packed_rbc_units,
            invoice_price_per_unit = EXCLUDED.invoice_price_per_unit,
            gst_percent            = EXCLUDED.gst_percent,
            total_invoice_price    = EXCLUDED.total_invoice_price,
            part_a_invoice_price   = EXCLUDED.part_a_invoice_price,
            part_b_invoice_price   = EXCLUDED.part_b_invoice_price,
            part_c_invoice_price   = EXCLUDED.part_c_invoice_price,
            include_gst            = EXCLUDED.include_gst,
            boxes_count            = EXCLUDED.boxes_count,
            transport_mode         = EXCLUDED.transport_mode,
            courier_name           = EXCLUDED.courier_name,
            warehouse_name         = EXCLUDED.warehouse_name,
            new_donors_registered  = EXCLUDED.new_donors_registered,
            repeat_donors          = EXCLUDED.repeat_donors,
            donor_followups        = EXCLUDED.donor_followups,
            total_units            = EXCLUDED.total_units,
            contact_person         = EXCLUDED.contact_person,
            contact_phone          = EXCLUDED.contact_phone,
            plasma_price           = EXCLUDED.plasma_price,
            sourcing_gst_percent   = EXCLUDED.sourcing_gst_percent,
            litres_collected       = EXCLUDED.litres_collected,
            total_plasma_value     = EXCLUDED.total_plasma_value,
            remarks                = EXCLUDED.remarks,
            collection_time        = EXCLUDED.collection_time,
            gps_lat                = EXCLUDED.gps_lat,
            gps_lng                = EXCLUDED.gps_lng,
            status                 = 'draft',
            updated_at             = NOW()
         RETURNING *`,
        [
          tourPlanId,
          req.user.userId,
          resolvedBloodBankId,
          reportDate,
          visitType,
          Number(wholeBloodUnits),
          Number(plateletsUnits),
          Number(plasmaUnits),
          Number(packedRbcUnits),
          Number(invoicePricePerUnit),
          Number(gstPercent),
          Number(totalInvoicePrice),
          Number(partAInvoicePrice || 0),
          Number(partBInvoicePrice || 0),
          Number(partCInvoicePrice || 0),
          includeGst === true || includeGst === 'true',
          Number(boxesCount),
          transportMode ?? null,
          courierName ?? null,
          warehouseName ?? null,
          Number(newDonorsRegistered),
          Number(repeatDonors),
          Number(donorFollowups),
          totalUnits,
          contactPerson ?? null,
          contactPhone ?? null,
          Number(plasmaPrice),
          Number(sourcingGstPercent),
          Number(litresCollected),
          Number(totalPlasmaValue),
          remarks ?? null,
          collectionTime || null,
          gpsLat || null,
          gpsLng || null,
        ]
      );
    } else {
      // Ad-hoc visit (no tourPlanId), just insert
      result = await pool.query(
        `INSERT INTO collection_reports
           (user_id, blood_bank_id, report_date, visit_type,
            whole_blood_units, platelets_units, plasma_units, packed_rbc_units,
            invoice_price_per_unit, gst_percent, total_invoice_price,
            part_a_invoice_price, part_b_invoice_price, part_c_invoice_price, include_gst,
            boxes_count, transport_mode, courier_name, warehouse_name,
            new_donors_registered, repeat_donors, donor_followups, total_units,
            contact_person, contact_phone,
            plasma_price, sourcing_gst_percent, litres_collected, total_plasma_value,
            remarks, collection_time, gps_lat, gps_lng, status)
         VALUES
           ($1, $2, $3, $4,
            $5, $6, $7, $8,
            $9, $10, $11,
            $12, $13, $14, $15,
            $16, $17, $18, $19,
            $20, $21, $22, $23,
            $24, $25,
            $26, $27, $28, $29,
            $30, $31, $32, $33, 'draft')
         RETURNING *`,
        [
          req.user.userId,
          resolvedBloodBankId,
          reportDate,
          visitType,
          Number(wholeBloodUnits),
          Number(plateletsUnits),
          Number(plasmaUnits),
          Number(packedRbcUnits),
          Number(invoicePricePerUnit),
          Number(gstPercent),
          Number(totalInvoicePrice),
          Number(partAInvoicePrice || 0),
          Number(partBInvoicePrice || 0),
          Number(partCInvoicePrice || 0),
          includeGst === true || includeGst === 'true',
          Number(boxesCount),
          transportMode ?? null,
          courierName ?? null,
          warehouseName ?? null,
          Number(newDonorsRegistered),
          Number(repeatDonors),
          Number(donorFollowups),
          totalUnits,
          contactPerson ?? null,
          contactPhone ?? null,
          Number(plasmaPrice),
          Number(sourcingGstPercent),
          Number(litresCollected),
          Number(totalPlasmaValue),
          remarks ?? null,
          collectionTime || null,
          gpsLat || null,
          gpsLng || null,
        ]
      );
    }

    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Phase5] POST /visit/add error:', err);
    res.status(500).json({ success: false, error: err.message || 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/report-visits/collection/add
// Creates a new collection_report for the logged-in user.
// Body: { visitId, bloodBankId, reportDate, visitType, wholeBloodUnits,
//         plateletsUnits, plasmaUnits, packedRbcUnits, newDonorsRegistered,
//         repeatDonors, donorFollowups, remarks, collectionTime, gpsLat, gpsLng }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/collection/add', async (req, res) => {
  const {
    visitId,
    bloodBankId,
    reportDate,
    visitType = 'collection',
    wholeBloodUnits = 0,
    plateletsUnits = 0,
    plasmaUnits = 0,
    packedRbcUnits = 0,
    newDonorsRegistered = 0,
    repeatDonors = 0,
    donorFollowups = 0,
    remarks,
    collectionTime,
    gpsLat,
    gpsLng,
  } = req.body;

  if (!visitId || !bloodBankId || !reportDate) {
    return res.status(400).json({ success: false, error: 'visitId, bloodBankId, reportDate are required' });
  }

  const totalUnits =
    Number(wholeBloodUnits) + Number(plateletsUnits) + Number(plasmaUnits) + Number(packedRbcUnits);

  try {
    const result = await pool.query(
      `INSERT INTO collection_reports
         (visit_id, user_id, blood_bank_id, report_date, visit_type,
          whole_blood_units, platelets_units, plasma_units, packed_rbc_units,
          new_donors_registered, repeat_donors, donor_followups,
          total_units, remarks, collection_time, gps_lat, gps_lng, status)
       VALUES
         ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, 'draft')
       RETURNING *`,
      [
        visitId,
        req.user.userId,
        bloodBankId,
        reportDate,
        visitType,
        wholeBloodUnits,
        plateletsUnits,
        plasmaUnits,
        packedRbcUnits,
        newDonorsRegistered,
        repeatDonors,
        donorFollowups,
        totalUnits,
        remarks ?? null,
        collectionTime ?? null,
        gpsLat ?? null,
        gpsLng ?? null,
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Phase5] POST /collection/add error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// GET /api/report-visits/collection/:reportId
// Returns a single collection_report with its documents.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/collection/:reportId', async (req, res) => {
  const { reportId } = req.params;
  try {
    const reportResult = await pool.query(
      `SELECT
         cr.*,
         bb.name AS blood_bank_name,
         bb.city
       FROM collection_reports cr
       LEFT JOIN blood_banks bb ON bb.id = cr.blood_bank_id
       WHERE cr.id = $1
         AND cr.user_id = $2`,
      [reportId, req.user.userId]
    );
    if (reportResult.rows.length === 0) {
      return res.status(404).json({ success: false, error: 'Report not found' });
    }

    const docsResult = await pool.query(
      `SELECT id, filename, file_url, file_type, uploaded_at
       FROM collection_documents
       WHERE collection_report_id = $1
       ORDER BY uploaded_at ASC`,
      [reportId]
    );

    res.json({
      success: true,
      data: {
        ...reportResult.rows[0],
        documents: docsResult.rows,
      },
    });
  } catch (err) {
    console.error('[Phase5] GET /collection/:reportId error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// PUT /api/report-visits/collection/:reportId
// Updates an editable (draft/rejected) collection_report.
// Logs changes to collection_edits audit table.
// ─────────────────────────────────────────────────────────────────────────────
router.put('/collection/:reportId', async (req, res) => {
  const { reportId } = req.params;
  const {
    collectionTime,
    gpsLat,
    gpsLng,
    // New fields
    wholeBloodUnits,
    plateletsUnits,
    plasmaUnits,
    packedRbcUnits,
    invoicePricePerUnit,
    gstPercent,
    totalInvoicePrice,
    partAInvoicePrice,
    partBInvoicePrice,
    partCInvoicePrice,
    includeGst,
    boxesCount,
    transportMode,
    courierName,
    warehouseName,
    newDonorsRegistered,
    repeatDonors,
    donorFollowups,
    contactPerson,
    contactPhone,
    plasmaPrice,
    sourcingGstPercent,
    litresCollected,
    totalPlasmaValue,
    editReason,
  } = req.body;

  try {
    // Fetch current row (must belong to this user and be editable)
    const current = await pool.query(
      `SELECT * FROM collection_reports WHERE id = $1 AND user_id = $2`,
      [reportId, req.user.userId]
    );
    if (current.rows.length === 0) {
      return res.status(404).json({ success: false, error: 'Report not found' });
    }
    const row = current.rows[0];
    if (!['draft', 'rejected'].includes(row.status)) {
      return res.status(400).json({ success: false, error: 'Only draft or rejected reports can be edited' });
    }

    const wb = wholeBloodUnits !== undefined ? Number(wholeBloodUnits) : row.whole_blood_units;
    const pl = plateletsUnits !== undefined ? Number(plateletsUnits) : row.platelets_units;
    const pm = plasmaUnits !== undefined ? Number(plasmaUnits) : row.plasma_units;
    const rbc = packedRbcUnits !== undefined ? Number(packedRbcUnits) : row.packed_rbc_units;
    const nd = newDonorsRegistered !== undefined ? Number(newDonorsRegistered) : row.new_donors_registered;
    const rd = repeatDonors !== undefined ? Number(repeatDonors) : row.repeat_donors;
    const df = donorFollowups !== undefined ? Number(donorFollowups) : row.donor_followups;
    const total = wb + pl + pm + rbc;

    const updated = await pool.query(
      `UPDATE collection_reports SET
         whole_blood_units      = $1,
         platelets_units        = $2,
         plasma_units           = $3,
         packed_rbc_units       = $4,
         new_donors_registered  = $5,
         repeat_donors          = $6,
         donor_followups        = $7,
         total_units            = $8,
         remarks                = $9,
         collection_time        = $10,
         gps_lat                = $11,
         gps_lng                = $12,
         invoice_price_per_unit = $13,
         gst_percent            = $14,
         total_invoice_price    = $15,
         part_a_invoice_price   = $16,
         part_b_invoice_price   = $17,
         part_c_invoice_price   = $18,
         include_gst            = $19,
         boxes_count            = $20,
         transport_mode         = $21,
         courier_name           = $22,
         warehouse_name         = $23,
         contact_person         = $24,
         contact_phone          = $25,
         plasma_price           = $26,
         sourcing_gst_percent   = $27,
         litres_collected       = $28,
         total_plasma_value     = $29,
         updated_at             = NOW()
       WHERE id = $30
       RETURNING *`,
      [
        wb, pl, pm, rbc, nd, rd, df, total,
        remarks ?? row.remarks,
        collectionTime ?? row.collection_time,
        gpsLat ?? row.gps_lat,
        gpsLng ?? row.gps_lng,
        Number(invoicePricePerUnit ?? row.invoice_price_per_unit ?? 0),
        Number(gstPercent ?? row.gst_percent ?? 0),
        Number(totalInvoicePrice ?? row.total_invoice_price ?? 0),
        Number(partAInvoicePrice ?? row.part_a_invoice_price ?? 0),
        Number(partBInvoicePrice ?? row.part_b_invoice_price ?? 0),
        Number(partCInvoicePrice ?? row.part_c_invoice_price ?? 0),
        includeGst ?? row.include_gst ?? false,
        Number(boxesCount ?? row.boxes_count ?? 0),
        transportMode ?? row.transport_mode,
        courierName ?? row.courier_name,
        warehouseName ?? row.warehouse_name,
        contactPerson ?? row.contact_person,
        contactPhone ?? row.contact_phone,
        Number(plasmaPrice ?? row.plasma_price ?? 0),
        Number(sourcingGstPercent ?? row.sourcing_gst_percent ?? 0),
        Number(litresCollected ?? row.litres_collected ?? 0),
        Number(totalPlasmaValue ?? row.total_plasma_value ?? 0),
        reportId
      ]
    );

    // Audit log
    const oldValues = {
      whole_blood_units: row.whole_blood_units,
      platelets_units: row.platelets_units,
      plasma_units: row.plasma_units,
      packed_rbc_units: row.packed_rbc_units,
      new_donors_registered: row.new_donors_registered,
      repeat_donors: row.repeat_donors,
      donor_followups: row.donor_followups,
      total_units: row.total_units,
      remarks: row.remarks,
    };
    const newValues = {
      whole_blood_units: wb, platelets_units: pl, plasma_units: pm,
      packed_rbc_units: rbc, new_donors_registered: nd, repeat_donors: rd,
      donor_followups: df, total_units: total,
      remarks: remarks ?? row.remarks,
    };
    await pool.query(
      `INSERT INTO collection_edits (collection_report_id, edited_by, old_values, new_values, edit_reason)
       VALUES ($1, $2, $3, $4, $5)`,
      [reportId, req.user.userId, JSON.stringify(oldValues), JSON.stringify(newValues), editReason ?? null]
    );

    res.json({ success: true, data: updated.rows[0] });
  } catch (err) {
    console.error('[Phase5] PUT /collection/:reportId error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// POST /api/report-visits/dcr/submit
// Submits the DCR for a given date — marks all draft collection_reports as
// 'submitted', upserts the daily_visit_reports header, and stores travel info.
// Supports multiple reports for the same day.
// Body: {
//   date: 'YYYY-MM-DD',
//   travelMode?: 'personal_vehicle' | 'bike' | 'bus' | 'train' | 'flight',
//   kmTravelled?: number,
//   travelRemarks?: string
// }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/dcr/submit', async (req, res) => {
  const { date, travelMode, kmTravelled, travelRemarks } = req.body;
  if (!date) {
    return res.status(400).json({ success: false, error: 'date is required (YYYY-MM-DD)' });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Mark all draft collection_reports as submitted
    await client.query(
      `UPDATE collection_reports
       SET status = 'submitted', submitted_at = NOW(), updated_at = NOW()
       WHERE user_id = $1
         AND report_date = $2
         AND status = 'draft'`,
      [req.user.userId, date]
    );

    // Aggregate totals for the DCR header
    const totals = await client.query(
      `SELECT
         COUNT(*)                                            AS total_visits,
         COALESCE(SUM(total_units) FILTER (WHERE visit_type = 'collection'), 0)  AS total_collection_units,
         COALESCE(SUM(new_donors_registered + repeat_donors) FILTER (WHERE visit_type = 'sourcing'), 0)
                                                            AS total_sourcing_contacts
       FROM collection_reports
       WHERE user_id = $1
         AND report_date = $2`,
      [req.user.userId, date]
    );

    const { total_visits, total_collection_units, total_sourcing_contacts } = totals.rows[0];

    // Pick the tour_plan_id from the collection reports for this day
    const tpResult = await client.query(
      `SELECT tour_plan_id FROM collection_reports
       WHERE user_id = $1 AND report_date = $2 AND tour_plan_id IS NOT NULL
       LIMIT 1`,
      [req.user.userId, date]
    );
    const tourPlanId = tpResult.rows[0]?.tour_plan_id ?? null;

    // Upsert daily_visit_reports
    const dvrResult = await client.query(
      `INSERT INTO daily_visit_reports
         (user_id, report_date, total_visits, total_collection_units, total_sourcing_contacts,
          dcr_status, submitted_at)
       VALUES ($1, $2, $3, $4, $5, 'submitted', NOW())
       ON CONFLICT (user_id, report_date) DO UPDATE SET
         total_visits            = EXCLUDED.total_visits,
         total_collection_units  = EXCLUDED.total_collection_units,
         total_sourcing_contacts = EXCLUDED.total_sourcing_contacts,
         dcr_status              = 'submitted',
         submitted_at            = NOW(),
         updated_at              = NOW()
       RETURNING *`,
      [req.user.userId, date, total_visits, total_collection_units, total_sourcing_contacts]
    );

    // Bridge: upsert dcr_submissions so it appears in RBE/CA approval queue.
    // status = 'pending' is the initial approval state (pending RBE review).
    // visit_date mirrors submission_date so the Flutter model's visitDate field works.
    const dvr = dvrResult.rows[0];
    const dcrResult = await client.query(
      `INSERT INTO dcr_submissions
         (agent_id, submission_date, visit_date, status,
          total_visits, blood_bank_count, submitted_at, tour_plan_id,
          travel_mode, km_travelled, travel_remarks)
       VALUES ($1, $2, $2, 'pending', $3, $4, NOW(), $5, $6, $7, $8)
       ON CONFLICT ON CONSTRAINT uq_dcr_agent_date DO UPDATE SET
         status           = 'pending',
         visit_date       = EXCLUDED.visit_date,
         total_visits     = EXCLUDED.total_visits,
         blood_bank_count = EXCLUDED.blood_bank_count,
         submitted_at     = NOW(),
         updated_at       = NOW(),
         tour_plan_id     = EXCLUDED.tour_plan_id,
         travel_mode      = EXCLUDED.travel_mode,
         km_travelled     = EXCLUDED.km_travelled,
         travel_remarks   = EXCLUDED.travel_remarks
       RETURNING id`,
      [
        req.user.userId,
        date,
        Number(dvr.total_visits),
        Number(dvr.total_collection_units),
        tourPlanId,
        travelMode || null,
        kmTravelled || null,
        travelRemarks || null,
      ]
    );

    const dcrSubmissionId = dcrResult.rows[0]?.id;

    if (!dcrSubmissionId) {
      console.error('[Phase5] DCR submission creation failed - no id returned');
      await client.query('ROLLBACK');
      return res.status(500).json({ success: false, error: 'Failed to create DCR submission' });
    }

    // ─────────────────────────────────────────────────────────────────────────────
    // Copy all collection_reports data to dcr_visits for approval workflow visibility
    // ─────────────────────────────────────────────────────────────────────────────
    try {
      const collectionReports = await client.query(
        `SELECT * FROM collection_reports
         WHERE user_id = $1 AND report_date = $2 AND status = 'submitted'
         ORDER BY id`,
        [req.user.userId, date]
      );

      if (collectionReports.rows.length > 0) {
        for (const report of collectionReports.rows) {
          await client.query(
            `INSERT INTO dcr_visits
               (dcr_submission_id, blood_bank_id, tour_plan_id, user_id, report_date,
                visit_type, facility_name, contact_person,
                whole_blood_units, platelets_units, plasma_units, packed_rbc_units, total_units,
                invoice_price_per_unit, gst_percent, total_invoice_price,
                part_a_invoice_price, part_b_invoice_price, part_c_invoice_price, include_gst,
                boxes_count, transport_mode, courier_name, warehouse_name, collection_time,
                new_donors_registered, repeat_donors, donor_followups,
                contact_person_sourcing, contact_phone_sourcing,
                plasma_price, sourcing_gst_percent, litres_collected, total_plasma_value,
                gps_lat, gps_lng, remarks, status, visit_date, visit_time)
             VALUES ($1, $2, $3, $4, $5,
                     $6, $7, $8,
                     $9, $10, $11, $12, $13,
                     $14, $15, $16,
                     $17, $18, $19, $20,
                     $21, $22, $23, $24, $25,
                     $26, $27, $28,
                     $29, $30,
                     $31, $32, $33, $34,
                     $35, $36, $37, $38, $39, $40)`,
            [
              dcrSubmissionId,
              report.blood_bank_id || null,
              report.tour_plan_id || null,
              report.user_id,
              report.report_date,
              report.visit_type || 'collection',
              report.facility_name || report.warehouse_name || null,
              report.contact_person || null,
              report.whole_blood_units || 0,
              report.platelets_units || 0,
              report.plasma_units || 0,
              report.packed_rbc_units || 0,
              report.total_units || 0,
              report.invoice_price_per_unit || 0,
              report.gst_percent || 0,
              report.total_invoice_price || 0,
              report.part_a_invoice_price || 0,
              report.part_b_invoice_price || 0,
              report.part_c_invoice_price || 0,
              report.include_gst || false,
              report.boxes_count || 0,
              report.transport_mode || null,
              report.courier_name || null,
              report.warehouse_name || null,
              report.collection_time || null,
              report.new_donors_registered || 0,
              report.repeat_donors || 0,
              report.donor_followups || 0,
              report.contact_person || null,
              report.contact_phone || null,
              report.plasma_price || 0,
              report.sourcing_gst_percent || 0,
              report.litres_collected || 0,
              report.total_plasma_value || 0,
              report.gps_lat || null,
              report.gps_lng || null,
              report.remarks || null,
              report.status || 'submitted',
              report.report_date,
              report.collection_time || null,
            ]
          );
        }
        console.log(`[Phase5] Copied ${collectionReports.rows.length} collection reports to dcr_visits for DCR ${dcrSubmissionId}`);
      }
    } catch (visitErr) {
      console.error('[Phase5] Error copying collection reports to dcr_visits:', visitErr.message);
      // Log but don't fail - approval workflow can still proceed with basic data
      console.log('[Phase5] Warning: detailed visit data not copied, approval can proceed with aggregated data');
    }

    // If travel info provided, upsert into tp_expenses linked to this DCR
    if (travelMode || kmTravelled || travelRemarks) {
      try {
        // Check if expense already exists for this DCR
        const existingExpense = await client.query(
          `SELECT id FROM tp_expenses
           WHERE user_id = $1 AND dcr_submission_id = $2 AND expense_date = $3
           LIMIT 1`,
          [req.user.userId, dcrSubmissionId, date]
        );

        if (existingExpense.rows.length > 0) {
          // Update existing
          await client.query(
            `UPDATE tp_expenses
             SET travel_mode = $1, km_travelled = $2, remarks = $3, updated_at = NOW()
             WHERE id = $4`,
            [travelMode || null, kmTravelled || null, travelRemarks || null, existingExpense.rows[0].id]
          );
        } else {
          // Insert new
          await client.query(
            `INSERT INTO tp_expenses
               (user_id, dcr_submission_id, expense_date, travel_mode, km_travelled,
                remarks, status)
             VALUES ($1, $2, $3, $4, $5, $6, 'pending')`,
            [
              req.user.userId,
              dcrSubmissionId,
              date,
              travelMode || null,
              kmTravelled || null,
              travelRemarks || null,
            ]
          );
        }
      } catch (travelErr) {
        console.error('[Phase5] Error saving travel info:', travelErr.message);
        // Don't fail the entire DCR submit if travel info fails, just log it
        console.log('[Phase5] Warning: travel info not saved', travelErr);
      }
    }

    await client.query('COMMIT');
    res.json({ success: true, data: dvr });
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('[Phase5] POST /dcr/submit error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  } finally {
    client.release();
  }
});

module.exports = router;
