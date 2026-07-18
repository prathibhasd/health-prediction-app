// Tour Plans — RBE creates plans; extended with transport, visits, expenses sub-routes
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const RBE_ROLE_ID    = 6;
const CA_ROLE_ID     = 2;
const SOURCING_AGENT_ROLE_ID = 8;
const AGENT_ROLES   = [8, 9, 11]; // Sourcing, Collecting, Both
const ADMIN_ROLES   = [1, 2, 3];
const canAdmin      = (r) => ADMIN_ROLES.includes(r);

// ── Helper Functions ──────────────────────────────────────────────────────────

// Check if a date is Sunday (0 = Sunday in JavaScript)
function isSunday(dateStr) {
  const date = new Date(dateStr);
  return date.getDay() === 0;
}

// ── GET /agents ───────────────────────────────────────────────────────────────
// RBE: returns field agents (role 8,9,11).
// Company Admin (role 2): returns all active users except super admin (role 1).
router.get('/agents', async (req, res) => {
  const { roleId } = req.user;
  if (roleId !== RBE_ROLE_ID && roleId !== 2) {
    return res.status(403).json({ success: false, error: 'Access denied' });
  }
  try {
    let result;
    if (roleId === 2) {
      result = await pool.query(
        `SELECT u.id, u.full_name, u.username, u.role_id,
                COALESCE(r.name, u.role_name) AS role_name,
                u.employee_id, u.city, u.department
           FROM users u
           LEFT JOIN roles r ON r.id = u.role_id
          WHERE u.role_id <> 1 AND u.is_active = TRUE
          ORDER BY u.role_id, u.full_name`
      );
    } else {
      result = await pool.query(
        `SELECT id, full_name, username, role_id, role_name, employee_id, city, department
           FROM users
          WHERE role_id = ANY($1::int[]) AND is_active = TRUE
          ORDER BY role_id, full_name`,
        [AGENT_ROLES]
      );
    }
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[TourPlans] GET /agents error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch agents' });
  }
});

// ── GET /dropdowns ────────────────────────────────────────────────────────────
// ── GET /check ────────────────────────────────────────────────────────────────
// Check whether the calling user has an active tour plan for a given date.
// Query: date=YYYY-MM-DD
// Returns: { has_tour_plan, tour_plan_id, blood_bank_name, city, check_in_time }
router.get('/check', async (req, res) => {
  const { date } = req.query;
  if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    return res.status(400).json({ success: false, error: 'date param required (YYYY-MM-DD)' });
  }
  try {
    const r = await pool.query(
      `SELECT tp.id,
              tp.blood_bank_name,
              tp.city,
              TO_CHAR(tp.plan_date, 'HH24:MI') AS check_in_time,
              tp.status
         FROM tour_plans tp
        WHERE tp.user_id   = $1
          AND tp.plan_date::date = $2::date
          AND tp.status NOT IN ('cancelled', 'rejected')
        ORDER BY tp.created_at DESC
        LIMIT 1`,
      [req.user.userId, date]
    );
    const plan = r.rows[0] ?? null;
    res.json({
      success: true,
      data: {
        has_tour_plan:  plan !== null,
        tour_plan_id:   plan?.id         ?? null,
        blood_bank_name: plan?.blood_bank_name ?? null,
        city:           plan?.city        ?? null,
        check_in_time:  plan?.check_in_time ?? null,
      },
    });
  } catch (err) {
    console.error('[TourPlans] GET /check error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to check tour plan' });
  }
});

router.get('/dropdowns', async (req, res) => {
  const safeQuery = async (sql) => {
    try { return (await pool.query(sql)).rows; } catch (_) { return []; }
  };
  try {
    const [types, regions, purposes, bloodBanks, warehouses, transportPartners, gstRates, cities] = await Promise.all([
      safeQuery('SELECT id, label, color FROM tour_plan_types ORDER BY id'),
      safeQuery('SELECT id, name, state FROM tour_plan_regions ORDER BY state, name'),
      safeQuery('SELECT id, name FROM tour_plan_purposes WHERE active = TRUE ORDER BY name'),
      safeQuery('SELECT id, name, city FROM blood_banks WHERE is_active = TRUE ORDER BY name'),
      safeQuery(`SELECT id, name, city FROM collection_warehouses WHERE account_status = 'active' ORDER BY name`),
      safeQuery('SELECT id, name, contact_number FROM transport_partners WHERE is_active = TRUE ORDER BY name'),
      safeQuery('SELECT id, rate, label FROM gst_rates ORDER BY rate'),
      safeQuery(`SELECT c.id, c.name, s.state_name FROM cities c LEFT JOIN states s ON s.id = c.state_id WHERE c.is_active = TRUE ORDER BY c.name`),
    ]);
    res.json({ success: true, data: { types, regions, purposes, bloodBanks, warehouses, transportPartners, gstRates, cities } });
  } catch (err) {
    console.error('[TourPlans] GET /dropdowns error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch dropdowns' });
  }
});

// ── GET / ─────────────────────────────────────────────────────────────────────
// RBE sees all plans they created (with agent name).
// Field agents see only their own plans.
// CA (role 2) sees all pending plans created by sourcing agents (role 8).
// RBE (role 6) sees all pending plans created by sourcing agents (role 8) + plans they created.
router.get('/', async (req, res) => {
  try {
    const { status, agentId, date, month, year } = req.query;
    const userId = req.user.userId;
    const roleId = req.user.roleId;
    const isRbe  = roleId === RBE_ROLE_ID;
    const isCa   = roleId === CA_ROLE_ID;

    const conditions = [];
    const params     = [];
    let   idx        = 1;

    if (isRbe) {
      // RBE sees: (1) plans they created OR (2) pending plans from role 8 agents
      conditions.push(`(tp.created_by = $${idx++} OR (tp.status = 'pending' AND tp.user_id IN (SELECT id FROM users WHERE role_id = $${idx++})))`);
      params.push(userId);
      params.push(SOURCING_AGENT_ROLE_ID);
      if (agentId) {
        conditions.push(`tp.user_id = $${idx++}`);
        params.push(agentId);
      }
    } else if (isCa) {
      // CA sees: pending plans from role 8 agents
      conditions.push(`(tp.status = 'pending' AND tp.user_id IN (SELECT id FROM users WHERE role_id = $${idx++}))`);
      params.push(SOURCING_AGENT_ROLE_ID);
      if (agentId) {
        conditions.push(`tp.user_id = $${idx++}`);
        params.push(agentId);
      }
    } else {
      // Field agents see only their own plans
      conditions.push(`tp.user_id = $${idx++}`);
      params.push(userId);
    }

    if (status) {
      conditions.push(`tp.status = $${idx++}`);
      params.push(status);
    }

    // Filter by exact date (YYYY-MM-DD) or by month+year
    if (date) {
      conditions.push(`tp.plan_date::date = $${idx++}::date`);
      params.push(date);
    } else if (month && year) {
      conditions.push(`EXTRACT(MONTH FROM tp.plan_date) = $${idx++}`);
      params.push(parseInt(month, 10));
      conditions.push(`EXTRACT(YEAR  FROM tp.plan_date) = $${idx++}`);
      params.push(parseInt(year,  10));
    }

    const where = conditions.join(' AND ');

    const result = await pool.query(
      `SELECT tp.id,
              tp.blood_bank_name,
              tp.blood_bank_id,
              tp.city,
              TO_CHAR(tp.plan_date, 'YYYY-MM-DD') AS plan_date,
              tp.status,
              tp.tour_plan_type,
              tp.remarks,
              tp.quantity,
              tp.plan_time,
              tp.rejection_remarks,
              tp.submitted_at,
              tp.approved_at,
              tp.created_at,
              tp.updated_at,
              tp.user_id    AS agent_id,
              a.full_name   AS agent_name,
              a.role_name   AS agent_role,
              a.role_id     AS agent_role_id,
              a.employee_id AS agent_employee_id
         FROM tour_plans tp
         LEFT JOIN users a ON a.id = tp.user_id
        WHERE ${where}
        ORDER BY tp.plan_date DESC, tp.created_at DESC
        LIMIT 100`,
      params
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[TourPlans] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch tour plans' });
  }
});

// ── POST / ────────────────────────────────────────────────────────────────────
// RBE & Agent Roles: RBE creates plans for agents; agents create plans for themselves.
router.post('/', async (req, res) => {
  const isRbe   = req.user.roleId === RBE_ROLE_ID;
  const isAgent = AGENT_ROLES.includes(req.user.roleId);

  if (!isRbe && !isAgent) {
    return res.status(403).json({ success: false, error: 'Only RBE and field agents can create tour plans' });
  }

  const {
    agentId, bloodBankName, city, planDate,
    tourPlanType, regionId, purposeId, purposeNotes,
    // New migration-015 fields:
    bloodBankId, quantity, availableQuantity, remainingQuantity,
    price, partAInvoicePrice, partBInvoicePrice, partCInvoicePrice,
    includeGst, gstRateId, collectionTotalPlasmaPrice,
    latitude, longitude, remarks, sourcingCityId,
    numBoxes, numUnits, numLitres,
    otherTransportation, transportationName, transportationContactPerson, transportationContactNumber,
    collectionWarehouseId, planTime,
  } = req.body;
  const rbeId = req.user.userId;
  const currentUserId = req.user.userId;

  // Determine the actual agent ID
  let actualAgentId = agentId;
  if (isAgent) {
    // Field agents create plans for themselves
    actualAgentId = currentUserId;
  } else if (isRbe && !agentId) {
    return res.status(400).json({ success: false, error: 'agentId is required' });
  }

  if (!bloodBankName) {
    return res.status(400).json({ success: false, error: 'bloodBankName is required' });
  }
  if (!planDate) {
    return res.status(400).json({ success: false, error: 'planDate is required' });
  }

  try {
    // Verify the agent exists and has a valid field role
    const agentRes = await pool.query(
      'SELECT id, full_name, role_id FROM users WHERE id = $1 AND is_active = TRUE',
      [actualAgentId]
    );
    if (!agentRes.rows.length || !AGENT_ROLES.includes(agentRes.rows[0].role_id)) {
      return res.status(400).json({ success: false, error: 'Invalid agent selected' });
    }

    // Determine initial status: RBE-created plans auto-approved, field agent plans pending approval
    const initialStatus = isRbe ? 'accepted' : 'pending';

    const result = await pool.query(
      `INSERT INTO tour_plans
         (user_id, created_by, blood_bank_name, city, plan_date, status,
          tour_plan_type, region_id, purpose_id, purpose_notes,
          blood_bank_id, quantity, available_quantity, remaining_quantity,
          price, part_a_invoice_price, part_b_invoice_price, part_c_invoice_price,
          include_gst, gst_rate_id, collection_total_plasma_price,
          latitude, longitude, remarks, sourcing_city_id,
          num_boxes, num_units, num_litres,
          other_transportation, transportation_name,
          transportation_contact_person, transportation_contact_number,
          collection_warehouse_id, plan_time, approved_by, approved_at)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,
               $11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21,
               $22,$23,$24,$25,$26,$27,$28,$29,$30,$31,$32,$33,
               CASE WHEN $6 = 'accepted' THEN $34 ELSE NULL END,
               CASE WHEN $6 = 'accepted' THEN NOW() ELSE NULL END)
       RETURNING *`,
      [
        actualAgentId, currentUserId, bloodBankName, city || null, planDate,
        initialStatus, tourPlanType || null, regionId || null, purposeId || null, purposeNotes || null,
        bloodBankId || null,
        quantity || 0, availableQuantity || 0, remainingQuantity || 0,
        price || 0, partAInvoicePrice || 0, partBInvoicePrice || 0, partCInvoicePrice || 0,
        includeGst || false, gstRateId || null, collectionTotalPlasmaPrice || 0,
        latitude || null, longitude || null, remarks || null, sourcingCityId || null,
        numBoxes || 0, numUnits || 0, numLitres || 0,
        otherTransportation || false, transportationName || null,
        transportationContactPerson || null, transportationContactNumber || null,
        collectionWarehouseId || null, planTime || null, currentUserId,
      ]
    );

    res.status(201).json({
      success: true,
      data:    result.rows[0],
      message: `Tour plan created for ${agentRes.rows[0].full_name}`,
    });
  } catch (err) {
    console.error('[TourPlans] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create tour plan' });
  }
});

// ── GET /:id ──────────────────────────────────────────────────────────────────
// RBE can view plans they created or pending plans from role 8 agents.
// CA can view pending plans from role 8 agents.
// Agents can view their own plans.
router.get('/:id', async (req, res) => {
  try {
    const userId = req.user.userId;
    const roleId = req.user.roleId;
    const isRbe  = roleId === RBE_ROLE_ID;
    const isCa   = roleId === CA_ROLE_ID;

    // First, fetch the plan with agent info
    const planResult = await pool.query(
      `SELECT tp.*,
              TO_CHAR(tp.plan_date, 'YYYY-MM-DD') AS plan_date,
              a.full_name   AS agent_name,
              a.role_name   AS agent_role,
              a.role_id     AS agent_role_id,
              a.employee_id AS agent_employee_id
         FROM tour_plans tp
         LEFT JOIN users a ON a.id = tp.user_id
        WHERE tp.id = $1`,
      [req.params.id]
    );

    if (!planResult.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found' });
    }

    const plan = planResult.rows[0];
    const isAgentOwner = plan.user_id === userId;
    const isCreator = plan.created_by === userId;
    const isSourcedByRole8 = plan.agent_role_id === SOURCING_AGENT_ROLE_ID;
    const isPending = plan.status === 'pending';

    // Access check: agent owner, or (RBE/CA can view pending plans from role 8)
    const canView = isAgentOwner || isCreator || 
                    (isPending && isSourcedByRole8 && (isRbe || isCa));

    if (!canView) {
      return res.status(403).json({ success: false, error: 'Access denied' });
    }

    res.json({ success: true, data: plan });
  } catch (err) {
    console.error('[TourPlans] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch tour plan' });
  }
});

// ── PATCH /:id/accept ─────────────────────────────────────────────────────────
// RBE and CA accept pending tour plans.
// Note: RBE-created plans are auto-approved (status='accepted'), only field agent plans need acceptance.
router.patch('/:id/accept', async (req, res) => {
  const roleId = req.user.roleId;
  const userId = req.user.userId;
  const isRbe = roleId === RBE_ROLE_ID;
  const isCa = roleId === CA_ROLE_ID;

  if (!isRbe && !isCa) {
    return res.status(403).json({ success: false, error: 'Only RBE and CA can accept tour plans' });
  }

  try {
    // First, fetch the plan with agent role info
    const planResult = await pool.query(
      `SELECT tp.*, a.role_id as agent_role_id
         FROM tour_plans tp
         LEFT JOIN users a ON a.id = tp.user_id
        WHERE tp.id = $1 AND tp.status = 'pending'`,
      [req.params.id]
    );

    if (!planResult.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found or not pending' });
    }

    const plan = planResult.rows[0];
    const isSourcedByRole8 = plan.agent_role_id === SOURCING_AGENT_ROLE_ID;

    // Access check: 
    // - RBE can accept plans they created OR pending plans from role 8 agents
    // - CA can accept pending plans from role 8 agents
    const canAccept = (isRbe && (plan.created_by === userId || isSourcedByRole8)) || 
                      (isCa && isSourcedByRole8);

    if (!canAccept) {
      return res.status(403).json({ success: false, error: 'You do not have permission to accept this plan' });
    }

    const result = await pool.query(
      `UPDATE tour_plans
          SET status = 'accepted', approved_by = $1, approved_at = NOW(), updated_at = NOW()
        WHERE id = $2 AND status = 'pending'
        RETURNING *`,
      [userId, req.params.id]
    );

    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found or not pending' });
    }

    res.json({ success: true, data: result.rows[0], message: 'Tour plan accepted' });
  } catch (err) {
    console.error('[TourPlans] PATCH /:id/accept error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to accept tour plan' });
  }
});

// ── PATCH /:id/reject ─────────────────────────────────────────────────────────
// RBE and CA reject pending tour plans.
// Note: RBE-created plans are auto-approved (status='accepted'), only field agent plans need rejection.
router.patch('/:id/reject', async (req, res) => {
  const { remarks } = req.body;
  if (!remarks || !remarks.trim()) {
    return res.status(400).json({ success: false, error: 'Rejection remarks are required' });
  }

  const roleId = req.user.roleId;
  const userId = req.user.userId;
  const isRbe = roleId === RBE_ROLE_ID;
  const isCa = roleId === CA_ROLE_ID;

  if (!isRbe && !isCa) {
    return res.status(403).json({ success: false, error: 'Only RBE and CA can reject tour plans' });
  }

  try {
    // First, fetch the plan with agent role info
    const planResult = await pool.query(
      `SELECT tp.*, a.role_id as agent_role_id
         FROM tour_plans tp
         LEFT JOIN users a ON a.id = tp.user_id
        WHERE tp.id = $1 AND tp.status = 'pending'`,
      [req.params.id]
    );

    if (!planResult.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found or not pending' });
    }

    const plan = planResult.rows[0];
    const isSourcedByRole8 = plan.agent_role_id === SOURCING_AGENT_ROLE_ID;

    // Access check:
    // - RBE can reject plans they created OR pending plans from role 8 agents
    // - CA can reject pending plans from role 8 agents
    const canReject = (isRbe && (plan.created_by === userId || isSourcedByRole8)) || 
                      (isCa && isSourcedByRole8);

    if (!canReject) {
      return res.status(403).json({ success: false, error: 'You do not have permission to reject this plan' });
    }

    const result = await pool.query(
      `UPDATE tour_plans
          SET status = 'rejected', rejection_remarks = $1,
              approved_by = $2, updated_at = NOW()
        WHERE id = $3 AND status = 'pending'
        RETURNING *`,
      [remarks.trim(), userId, req.params.id]
    );

    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found or not pending' });
    }

    res.json({ success: true, data: result.rows[0], message: 'Tour plan rejected' });
  } catch (err) {
    console.error('[TourPlans] PATCH /:id/reject error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject tour plan' });
  }
});

// ── GET /api/tour-plans/:id/transport ─────────────────────────────────────────
router.get('/:id/transport', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT tpt.*, tp.name AS partner_name, w.name AS warehouse_name
         FROM tour_plan_transport tpt
         LEFT JOIN transport_partners tp ON tp.id = tpt.transport_partner_id
         LEFT JOIN collection_warehouses w ON w.id = tpt.warehouse_id
        WHERE tpt.tour_plan_id = $1`,
      [req.params.id]
    );
    res.json({ success: true, data: result.rows[0] || null });
  } catch (err) {
    console.error('[TourPlans] GET /:id/transport error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch transport details' });
  }
});

// ── PUT /api/tour-plans/:id/transport ─────────────────────────────────────────
// Upsert transport details for a tour plan (RBE or admin)
router.put('/:id/transport', async (req, res) => {
  const roleId = req.user.roleId;
  if (roleId !== RBE_ROLE_ID && !canAdmin(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const {
    vehicleNumber, driverName, contactNumber, alternativeContactNumber,
    email, remarks, warehouseId, transportPartnerId,
  } = req.body;
  try {
    const result = await pool.query(
      `INSERT INTO tour_plan_transport
         (tour_plan_id, vehicle_number, driver_name, contact_number,
          alternative_contact_number, email, remarks, warehouse_id, transport_partner_id)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)
       ON CONFLICT (tour_plan_id) DO UPDATE SET
         vehicle_number             = EXCLUDED.vehicle_number,
         driver_name                = EXCLUDED.driver_name,
         contact_number             = EXCLUDED.contact_number,
         alternative_contact_number = EXCLUDED.alternative_contact_number,
         email                      = EXCLUDED.email,
         remarks                    = EXCLUDED.remarks,
         warehouse_id               = EXCLUDED.warehouse_id,
         transport_partner_id       = EXCLUDED.transport_partner_id,
         updated_at                 = NOW()
       RETURNING *`,
      [
        req.params.id,
        vehicleNumber || null, driverName || null, contactNumber || null,
        alternativeContactNumber || null, email || null, remarks || null,
        warehouseId || null, transportPartnerId || null,
      ]
    );
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TourPlans] PUT /:id/transport error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to save transport details' });
  }
});

// ── GET /api/tour-plans/:id/visits ────────────────────────────────────────────
// Sourcing visit line items for a tour plan
router.get('/:id/visits', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT tpv.*, gr.rate AS gst_rate_value
         FROM tour_plan_visits tpv
         LEFT JOIN gst_rates gr ON gr.id = tpv.gst_rate_id
        WHERE tpv.tour_plan_id = $1
        ORDER BY tpv.created_at`,
      [req.params.id]
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[TourPlans] GET /:id/visits error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch plan visits' });
  }
});

// ── POST /api/tour-plans/:id/visits ───────────────────────────────────────────
router.post('/:id/visits', async (req, res) => {
  const roleId = req.user.roleId;
  if (roleId !== RBE_ROLE_ID && !canAdmin(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const {
    tourPlanType, bloodBankName, sourcingContactPerson, sourcingMobileNumber,
    sourcingEmail, sourcingAddress, sourcingFfpCompany,
    sourcingPlasmaPrice, sourcingPotentialPerMonth, sourcingPaymentTerms, sourcingRemarks,
    sourcingPartAPrice, sourcingPartBPrice, sourcingPartCPrice,
    includeGst, gstRateId, sourcingTotalPlasmaPrice, reportingTime,
  } = req.body;
  try {
    const result = await pool.query(
      `INSERT INTO tour_plan_visits
         (tour_plan_id, tour_plan_type, blood_bank_name, sourcing_contact_person,
          sourcing_mobile_number, sourcing_email, sourcing_address, sourcing_ffp_company,
          sourcing_plasma_price, sourcing_potential_per_month, sourcing_payment_terms,
          sourcing_remarks, sourcing_part_a_price, sourcing_part_b_price, sourcing_part_c_price,
          include_gst, gst_rate_id, sourcing_total_plasma_price, reporting_time, created_by)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20)
       RETURNING *`,
      [
        req.params.id, tourPlanType || 1, bloodBankName || null,
        sourcingContactPerson || null, sourcingMobileNumber || null,
        sourcingEmail || null, sourcingAddress || null, sourcingFfpCompany || null,
        sourcingPlasmaPrice || 0, sourcingPotentialPerMonth || 0,
        sourcingPaymentTerms || null, sourcingRemarks || null,
        sourcingPartAPrice || 0, sourcingPartBPrice || 0, sourcingPartCPrice || 0,
        includeGst || false, gstRateId || null, sourcingTotalPlasmaPrice || 0,
        reportingTime || null, req.user.userId,
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[TourPlans] POST /:id/visits error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to add plan visit' });
  }
});

// ── DELETE /api/tour-plans/:id/visits/:visitId ────────────────────────────────
router.delete('/:id/visits/:visitId', async (req, res) => {
  const roleId = req.user.roleId;
  if (roleId !== RBE_ROLE_ID && !canAdmin(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  try {
    const result = await pool.query(
      'DELETE FROM tour_plan_visits WHERE id = $1 AND tour_plan_id = $2 RETURNING id',
      [req.params.visitId, req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Visit not found' });
    }
    res.json({ success: true, message: 'Visit removed' });
  } catch (err) {
    console.error('[TourPlans] DELETE /:id/visits/:visitId error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete visit' });
  }
});

// ── GET /api/tour-plans/:id/pending-docs ──────────────────────────────────────
router.get('/:id/pending-docs', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT tppd.id, tppd.pending_document_id, pd.name AS document_name, tppd.created_at
         FROM tour_plan_pending_docs tppd
         JOIN pending_documents pd ON pd.id = tppd.pending_document_id
        WHERE tppd.tour_plan_id = $1
        ORDER BY pd.name`,
      [req.params.id]
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[TourPlans] GET /:id/pending-docs error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch pending docs' });
  }
});

// ── POST /api/tour-plans/:id/pending-docs ─────────────────────────────────────
// Body: { pendingDocumentIds: [1,2,3] } — replaces existing set
router.post('/:id/pending-docs', async (req, res) => {
  const roleId = req.user.roleId;
  if (roleId !== RBE_ROLE_ID && !canAdmin(roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const { pendingDocumentIds = [] } = req.body;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query('DELETE FROM tour_plan_pending_docs WHERE tour_plan_id = $1', [req.params.id]);
    if (pendingDocumentIds.length > 0) {
      const vals = pendingDocumentIds.map((_, i) => `($1, $${i + 2})`).join(', ');
      await client.query(
        `INSERT INTO tour_plan_pending_docs (tour_plan_id, pending_document_id) VALUES ${vals}
         ON CONFLICT DO NOTHING`,
        [req.params.id, ...pendingDocumentIds]
      );
    }
    await client.query('COMMIT');
    res.json({ success: true, message: 'Pending docs updated' });
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('[TourPlans] POST /:id/pending-docs error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update pending docs' });
  } finally {
    client.release();
  }
});

// ── POST /api/tour-plans/:id/request-sunday-approval ──────────────────────────
// Agent requests exception approval for Sunday travel
router.post('/:id/request-sunday-approval', async (req, res) => {
  const { remarks } = req.body;
  const userId = req.user.userId;
  
  try {
    // Verify the tour plan exists and belongs to this user
    const planRes = await pool.query(
      'SELECT id, plan_date, user_id, approval_status FROM tour_plans WHERE id = $1',
      [req.params.id]
    );
    
    if (!planRes.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found' });
    }
    
    const plan = planRes.rows[0];
    
    // Verify it's a Sunday
    if (!isSunday(plan.plan_date)) {
      return res.status(400).json({ success: false, error: 'This plan is not on a Sunday' });
    }
    
    // Verify ownership
    if (plan.user_id !== userId) {
      return res.status(403).json({ success: false, error: 'Access denied' });
    }
    
    // Update approval status to PENDING
    const result = await pool.query(
      `UPDATE tour_plans 
       SET approval_status = 'PENDING', exception_request_date = NOW()
       WHERE id = $1
       RETURNING *`,
      [req.params.id]
    );
    
    res.json({
      success: true,
      data: result.rows[0],
      message: 'Approval request submitted. Awaiting Head PS and COO approval.'
    });
  } catch (err) {
    console.error('[TourPlans] POST /:id/request-sunday-approval error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to request approval' });
  }
});

// ── POST /api/tour-plans/:id/approve-sunday-head-ps ───────────────────────────
// Head PS approves Sunday travel
router.post('/:id/approve-sunday-head-ps', async (req, res) => {
  const { remarks } = req.body;
  const userId = req.user.userId;
  const roleId = req.user.roleId;
  
  // Only Head PS (role 18) or Admin (roles 1, 2, 3) can approve
  const canApprove = roleId === 18 || ADMIN_ROLES.includes(roleId);
  if (!canApprove) {
    return res.status(403).json({ success: false, error: 'Only Head PS or Admin can approve' });
  }
  
  try {
    // Verify the tour plan exists
    const planRes = await pool.query(
      'SELECT id, plan_date, approval_status FROM tour_plans WHERE id = $1',
      [req.params.id]
    );
    
    if (!planRes.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found' });
    }
    
    const plan = planRes.rows[0];
    
    // Verify it's a Sunday and pending approval
    if (!isSunday(plan.plan_date)) {
      return res.status(400).json({ success: false, error: 'Not a Sunday travel' });
    }
    
    if (plan.approval_status !== 'PENDING') {
      return res.status(400).json({ success: false, error: `Cannot approve: status is ${plan.approval_status}` });
    }
    
    // Update with Head PS approval
    const result = await pool.query(
      `UPDATE tour_plans 
       SET approved_by_head_ps = TRUE, head_ps_approval_date = NOW(), approval_remarks = $1
       WHERE id = $2
       RETURNING *`,
      [remarks || null, req.params.id]
    );
    
    // Log the approval
    await pool.query(
      `INSERT INTO sunday_travel_approvals (tour_plan_id, requester_id, approval_type, status, remarks, approved_by)
       VALUES ($1, (SELECT user_id FROM tour_plans WHERE id = $1), 'HEAD_PS', 'APPROVED', $2, $3)`,
      [req.params.id, remarks || null, userId]
    );
    
    res.json({
      success: true,
      data: result.rows[0],
      message: 'Head PS approval recorded. Awaiting COO approval.'
    });
  } catch (err) {
    console.error('[TourPlans] POST /:id/approve-sunday-head-ps error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to record approval' });
  }
});

// ── POST /api/tour-plans/:id/approve-sunday-coo ───────────────────────────────
// COO approves Sunday travel and finalizes approval
router.post('/:id/approve-sunday-coo', async (req, res) => {
  const { remarks } = req.body;
  const userId = req.user.userId;
  const roleId = req.user.roleId;
  
  // Only COO (role 19) or Admin (roles 1, 2, 3) can approve
  const canApprove = roleId === 19 || ADMIN_ROLES.includes(roleId);
  if (!canApprove) {
    return res.status(403).json({ success: false, error: 'Only COO or Admin can approve' });
  }
  
  try {
    // Verify the tour plan exists
    const planRes = await pool.query(
      'SELECT id, plan_date, approval_status, approved_by_head_ps FROM tour_plans WHERE id = $1',
      [req.params.id]
    );
    
    if (!planRes.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found' });
    }
    
    const plan = planRes.rows[0];
    
    // Verify it's a Sunday with pending approval
    if (!isSunday(plan.plan_date)) {
      return res.status(400).json({ success: false, error: 'Not a Sunday travel' });
    }
    
    if (plan.approval_status !== 'PENDING') {
      return res.status(400).json({ success: false, error: `Cannot approve: status is ${plan.approval_status}` });
    }
    
    // Require Head PS approval first
    if (!plan.approved_by_head_ps) {
      return res.status(400).json({ success: false, error: 'Requires Head PS approval first' });
    }
    
    // Update with COO approval and finalize to APPROVED
    const result = await pool.query(
      `UPDATE tour_plans 
       SET approved_by_coo = TRUE, coo_approval_date = NOW(), approval_status = 'APPROVED', approval_remarks = $1
       WHERE id = $2
       RETURNING *`,
      [remarks || null, req.params.id]
    );
    
    // Log the approval
    await pool.query(
      `INSERT INTO sunday_travel_approvals (tour_plan_id, requester_id, approval_type, status, remarks, approved_by)
       VALUES ($1, (SELECT user_id FROM tour_plans WHERE id = $1), 'COO', 'APPROVED', $2, $3)`,
      [req.params.id, remarks || null, userId]
    );
    
    res.json({
      success: true,
      data: result.rows[0],
      message: 'Sunday travel approved by both Head PS and COO.'
    });
  } catch (err) {
    console.error('[TourPlans] POST /:id/approve-sunday-coo error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to record approval' });
  }
});

// ── POST /api/tour-plans/:id/reject-sunday-approval ──────────────────────────
// Head PS or COO can reject Sunday travel request
router.post('/:id/reject-sunday-approval', async (req, res) => {
  const { remarks } = req.body;
  const userId = req.user.userId;
  const roleId = req.user.roleId;
  
  // Head PS (18), COO (19), or Admin (1, 2, 3) can reject
  const canApprove = [18, 19].includes(roleId) || ADMIN_ROLES.includes(roleId);
  if (!canApprove) {
    return res.status(403).json({ success: false, error: 'Only Head PS, COO or Admin can reject' });
  }
  
  try {
    // Verify the tour plan exists
    const planRes = await pool.query(
      'SELECT id, plan_date, approval_status FROM tour_plans WHERE id = $1',
      [req.params.id]
    );
    
    if (!planRes.rows.length) {
      return res.status(404).json({ success: false, error: 'Tour plan not found' });
    }
    
    const plan = planRes.rows[0];
    
    // Verify it's a Sunday
    if (!isSunday(plan.plan_date)) {
      return res.status(400).json({ success: false, error: 'Not a Sunday travel' });
    }
    
    // Update status to REJECTED
    const result = await pool.query(
      `UPDATE tour_plans 
       SET approval_status = 'REJECTED', approval_remarks = $1
       WHERE id = $2
       RETURNING *`,
      [remarks || null, req.params.id]
    );
    
    // Log the rejection
    await pool.query(
      `INSERT INTO sunday_travel_approvals (tour_plan_id, requester_id, approval_type, status, remarks, approved_by)
       VALUES ($1, (SELECT user_id FROM tour_plans WHERE id = $1), 'REJECTION', 'REJECTED', $2, $3)`,
      [req.params.id, remarks || null, userId]
    );
    
    res.json({
      success: true,
      data: result.rows[0],
      message: 'Sunday travel request rejected.'
    });
  } catch (err) {
    console.error('[TourPlans] POST /:id/reject-sunday-approval error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to reject approval' });
  }
});

module.exports = router;
