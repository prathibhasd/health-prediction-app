// ── T&E Policy Configuration Engine ──────────────────────────────────────────
// Phase: T&E Policy (Migration 025)
//
// Admin APIs  — role 1 (Super Admin) or role 2 (Company Admin)
//   POST   /policy/company/create
//   GET    /policy/config/:company_id
//   PUT    /policy/config/:company_id
//   POST   /policy/config/:company_id/activate
//   GET    /policy/versions/:company_id
//   GET    /policy/audit/:company_id
//   POST   /policy/exception
//
// Mobile APIs — all authenticated users
//   GET    /policy/active
//   GET    /policy/version
//   GET    /policy/entitlement
//   POST   /policy/validate
//   GET    /policy/expense-types
//   GET    /policy/approval-chain
//
// company_id isolation: the JWT only carries userId + roleId.
// Every handler fetches company_id via _getCompanyId() from the users table.
// Admin endpoints additionally verify the requested company_id matches (unless
// the caller is Super Admin role 1 who can access any company).
// ─────────────────────────────────────────────────────────────────────────────

const express  = require('express');
const router   = express.Router();
const pool     = require('../config/db');
const authenticate = require('../middleware/auth');
const { validateExpensePolicy } = require('../utils/policyValidator');

router.use(authenticate);

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

/** Fetch the company_id (entity id) for the authenticated user. */
async function _getCompanyId(userId) {
  const r = await pool.query(
    'SELECT company_id FROM users WHERE id = $1',
    [userId]
  );
  return r.rows[0]?.company_id ?? null;
}

/**
 * Write one row to policy_exceptions_log.
 * All params optional except companyId, action, tableName.
 */
async function _audit(client, {
  companyId, policyVersionId = null, tableName, recordId = null,
  action, fieldName = null, oldValue = null, newValue = null,
  changedBy, reason = null, metadata = null, ip = null,
}) {
  await client.query(
    `INSERT INTO policy_exceptions_log
       (company_id, policy_version_id, table_name, record_id, action,
        field_name, old_value, new_value, changed_by, reason, metadata, ip_address)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)`,
    [companyId, policyVersionId, tableName, recordId, action,
     fieldName, oldValue, newValue, changedBy, reason,
     metadata ? JSON.stringify(metadata) : null, ip]
  );
}

/** Assert the caller may manage the requested company_id. */
function _assertCompanyAccess(req, companyId, callerCompanyId) {
  const isSuperAdmin = req.user.roleId === 1;
  if (isSuperAdmin) return; // Super Admin can access any company
  if (callerCompanyId == null || parseInt(companyId) !== callerCompanyId) {
    const err = new Error('Access denied: company_id mismatch');
    err.status = 403;
    throw err;
  }
}

/** Fetch the current ACTIVE policy version for a company, or null. */
async function _getActiveVersion(companyId) {
  const r = await pool.query(
    `SELECT * FROM policy_versions
      WHERE company_id = $1 AND status = 'active'
      ORDER BY version_number DESC LIMIT 1`,
    [companyId]
  );
  return r.rows[0] ?? null;
}

/** Fetch the current DRAFT policy version for a company, or null. */
async function _getDraftVersion(companyId) {
  const r = await pool.query(
    `SELECT * FROM policy_versions
      WHERE company_id = $1 AND status = 'draft'
      ORDER BY version_number DESC LIMIT 1`,
    [companyId]
  );
  return r.rows[0] ?? null;
}

/** Fetch the designation for a user based on their role mapping. */
async function _getDesignationForUser(userId, companyId, policyVersionId) {
  // Map user's role_id to designation inside this policy version
  const r = await pool.query(
    `SELECT dm.*
       FROM designation_master dm
       JOIN users u ON u.role_id::text = dm.code
      WHERE u.id = $1
        AND dm.policy_version_id = $2
        AND dm.company_id = $3
        AND dm.is_active = TRUE
      LIMIT 1`,
    [userId, policyVersionId, companyId]
  );
  // Fallback: lowest grade designation
  if (!r.rows.length) {
    const fb = await pool.query(
      `SELECT * FROM designation_master
        WHERE policy_version_id = $1 AND company_id = $2 AND is_active = TRUE
        ORDER BY grade_level ASC LIMIT 1`,
      [policyVersionId, companyId]
    );
    return fb.rows[0] ?? null;
  }
  return r.rows[0];
}

// ─────────────────────────────────────────────────────────────────────────────
// ── ADMIN: POST /policy/company/create ───────────────────────────────────────
// Initialise a fresh draft policy version 1 for a company.
// Body: { company_id, policy_name?, description? }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/company/create', async (req, res) => {
  const { company_id, policy_name, description } = req.body;
  if (!company_id) {
    return res.status(400).json({ success: false, error: 'company_id is required' });
  }

  try {
    const callerCompanyId = await _getCompanyId(req.user.userId);
    _assertCompanyAccess(req, company_id, callerCompanyId);

    // Check an active/draft already exists
    const existing = await pool.query(
      `SELECT id, status FROM policy_versions WHERE company_id = $1 AND status IN ('draft','active')`,
      [company_id]
    );
    if (existing.rows.length) {
      return res.status(409).json({
        success: false,
        error: `A ${existing.rows[0].status} policy already exists. Use PUT to edit or activate.`,
      });
    }

    const client = await pool.connect();
    try {
      await client.query('BEGIN');

      // Create policy_versions row
      const pv = await client.query(
        `INSERT INTO policy_versions
           (company_id, version_number, status, policy_name, description, created_by)
         VALUES ($1, 1, 'draft', $2, $3, $4)
         RETURNING *`,
        [company_id, policy_name || 'Default T&E Policy', description || null, req.user.userId]
      );
      const version = pv.rows[0];

      // Create default company_profile row
      await client.query(
        `INSERT INTO company_profile (policy_version_id, company_id) VALUES ($1, $2)`,
        [version.id, company_id]
      );

      await _audit(client, {
        companyId: company_id,
        policyVersionId: version.id,
        tableName: 'policy_versions',
        recordId: version.id,
        action: 'INSERT',
        newValue: `version 1 draft created`,
        changedBy: req.user.userId,
      });

      await client.query('COMMIT');
      res.status(201).json({ success: true, data: version, message: 'Policy draft v1 created' });
    } catch (e) {
      await client.query('ROLLBACK');
      throw e;
    } finally {
      client.release();
    }
  } catch (err) {
    console.error('[Policy] POST /company/create error:', err.message);
    if (err.status === 403) return res.status(403).json({ success: false, error: err.message });
    res.status(500).json({ success: false, error: 'Failed to create policy' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── ADMIN: GET /policy/config/:company_id ────────────────────────────────────
// Return the full config for the latest draft (or active if no draft).
// ─────────────────────────────────────────────────────────────────────────────
router.get('/config/:company_id', async (req, res) => {
  const { company_id } = req.params;
  try {
    const callerCompanyId = await _getCompanyId(req.user.userId);
    _assertCompanyAccess(req, company_id, callerCompanyId);

    // Prefer draft, fall back to active
    let version = await _getDraftVersion(company_id);
    if (!version) version = await _getActiveVersion(company_id);
    if (!version) {
      return res.status(404).json({ success: false, error: 'No policy found for this company' });
    }

    const vid = version.id;
    const [cpRes, dmRes, tzRes, ccRes, arRes, lrRes, brRes, trRes, awRes, etRes, srRes] =
      await Promise.all([
        pool.query('SELECT * FROM company_profile      WHERE policy_version_id = $1', [vid]),
        pool.query('SELECT * FROM designation_master   WHERE policy_version_id = $1 ORDER BY grade_level', [vid]),
        pool.query('SELECT * FROM travel_zones         WHERE policy_version_id = $1', [vid]),
        pool.query('SELECT * FROM city_classification  WHERE policy_version_id = $1', [vid]),
        pool.query('SELECT * FROM allowance_rules      WHERE policy_version_id = $1', [vid]),
        pool.query('SELECT * FROM lodging_rules        WHERE policy_version_id = $1', [vid]),
        pool.query('SELECT * FROM boarding_rules       WHERE policy_version_id = $1', [vid]),
        pool.query('SELECT * FROM transport_rules      WHERE policy_version_id = $1', [vid]),
        pool.query('SELECT aw.*, r.name AS approver_role_name FROM approval_workflows aw LEFT JOIN roles r ON r.id = aw.approver_role_id WHERE aw.policy_version_id = $1 ORDER BY aw.level', [vid]),
        pool.query('SELECT * FROM expense_types        WHERE policy_version_id = $1 ORDER BY sort_order, name', [vid]),
        pool.query('SELECT * FROM submission_rules     WHERE policy_version_id = $1', [vid]),
      ]);

    res.json({
      success: true,
      data: {
        version,
        companyProfile:       cpRes.rows[0] ?? null,
        designations:         dmRes.rows,
        travelZones:          tzRes.rows,
        cityClassifications:  ccRes.rows,
        allowanceRules:       arRes.rows,
        lodgingRules:         lrRes.rows,
        boardingRules:        brRes.rows,
        transportRules:       trRes.rows,
        approvalWorkflows:    awRes.rows,
        expenseTypes:         etRes.rows,
        submissionRules:      srRes.rows,
      },
    });
  } catch (err) {
    console.error('[Policy] GET /config error:', err.message);
    if (err.status === 403) return res.status(403).json({ success: false, error: err.message });
    res.status(500).json({ success: false, error: 'Failed to fetch policy config' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── ADMIN: PUT /policy/config/:company_id ────────────────────────────────────
// Update any section of the DRAFT policy.
// Active policies are immutable — this endpoint creates a new draft copy.
// Body: { section, data, reason? }
// Sections: company_profile | designations | travel_zones | city_classification |
//            allowance_rules | lodging_rules | boarding_rules | transport_rules |
//            approval_workflows | expense_types | submission_rules
// ─────────────────────────────────────────────────────────────────────────────
router.put('/config/:company_id', async (req, res) => {
  const { company_id } = req.params;
  const { section, data, reason } = req.body;

  if (!section || !data) {
    return res.status(400).json({ success: false, error: 'section and data are required' });
  }

  const VALID_SECTIONS = [
    'company_profile','designations','travel_zones','city_classification',
    'allowance_rules','lodging_rules','boarding_rules','transport_rules',
    'approval_workflows','expense_types','submission_rules',
  ];
  if (!VALID_SECTIONS.includes(section)) {
    return res.status(400).json({ success: false, error: `Invalid section. Must be one of: ${VALID_SECTIONS.join(', ')}` });
  }

  const client = await pool.connect();
  try {
    const callerCompanyId = await _getCompanyId(req.user.userId);
    _assertCompanyAccess(req, company_id, callerCompanyId);

    await client.query('BEGIN');

    // Ensure we have a draft — if only active exists, fork it
    let draftVersion = await _getDraftVersion(company_id);
    if (!draftVersion) {
      const activeVersion = await _getActiveVersion(company_id);
      if (!activeVersion) {
        await client.query('ROLLBACK');
        return res.status(404).json({ success: false, error: 'No policy found. Call POST /policy/company/create first.' });
      }
      // Fork: create new draft version incrementing version_number
      const nextNum = activeVersion.version_number + 1;
      const forked = await client.query(
        `INSERT INTO policy_versions
           (company_id, version_number, status, policy_name, description, created_by)
         VALUES ($1, $2, 'draft', $3, $4, $5)
         RETURNING *`,
        [company_id, nextNum, activeVersion.policy_name, activeVersion.description, req.user.userId]
      );
      draftVersion = forked.rows[0];

      // Copy all child tables to the new draft
      const tables = [
        'company_profile','designation_master','travel_zones','city_classification',
        'allowance_rules','lodging_rules','boarding_rules','transport_rules',
        'approval_workflows','expense_types','submission_rules',
      ];
      for (const tbl of tables) {
        const cols = await client.query(
          `SELECT column_name FROM information_schema.columns
            WHERE table_name = $1 AND column_name NOT IN ('id','created_at','updated_at')
            ORDER BY ordinal_position`,
          [tbl]
        );
        const colNames = cols.rows.map(r => r.column_name);
        const newCols  = colNames.map(c =>
          c === 'policy_version_id' ? `${draftVersion.id}` : `"${c}"`
        );
        await client.query(
          `INSERT INTO ${tbl} (${colNames.map(c => `"${c}"`).join(',')})
           SELECT ${newCols.join(',')}
           FROM ${tbl}
           WHERE policy_version_id = $1`,
          [activeVersion.id]
        );
      }

      await _audit(client, {
        companyId: company_id, policyVersionId: draftVersion.id,
        tableName: 'policy_versions', recordId: draftVersion.id,
        action: 'INSERT', newValue: `forked from v${activeVersion.version_number}`,
        changedBy: req.user.userId, reason,
      });
    }

    const vid = draftVersion.id;

    // Apply the section update
    switch (section) {

      case 'company_profile': {
        const { currency, fiscal_year_start_month, advance_request_allowed,
                receipt_required_above, max_claim_period_days, auto_approve_below, notes } = data;
        const old = await client.query('SELECT * FROM company_profile WHERE policy_version_id = $1', [vid]);
        await client.query(
          `INSERT INTO company_profile
             (policy_version_id, company_id, currency, fiscal_year_start_month,
              advance_request_allowed, receipt_required_above,
              max_claim_period_days, auto_approve_below, notes)
           VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)
           ON CONFLICT (policy_version_id) DO UPDATE SET
             currency = EXCLUDED.currency,
             fiscal_year_start_month = EXCLUDED.fiscal_year_start_month,
             advance_request_allowed = EXCLUDED.advance_request_allowed,
             receipt_required_above  = EXCLUDED.receipt_required_above,
             max_claim_period_days   = EXCLUDED.max_claim_period_days,
             auto_approve_below      = EXCLUDED.auto_approve_below,
             notes                   = EXCLUDED.notes,
             updated_at              = NOW()`,
          [vid, company_id, currency ?? 'INR', fiscal_year_start_month ?? 4,
           advance_request_allowed ?? true, receipt_required_above ?? 500,
           max_claim_period_days ?? 30, auto_approve_below ?? 0, notes ?? null]
        );
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'company_profile',
          action: 'UPDATE', oldValue: JSON.stringify(old.rows[0]),
          newValue: JSON.stringify(data), changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'designations': {
        // data = array of { code, name, grade_level, is_active }
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'designations data must be an array' });
        }
        await client.query('DELETE FROM designation_master WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO designation_master (policy_version_id, company_id, code, name, grade_level, is_active)
             VALUES ($1,$2,$3,$4,$5,$6)`,
            [vid, company_id, d.code, d.name, d.grade_level ?? 1, d.is_active ?? true]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'designation_master',
          action: 'UPDATE', newValue: `${data.length} rows replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'travel_zones': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'travel_zones data must be an array' });
        }
        await client.query('DELETE FROM travel_zones WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO travel_zones (policy_version_id, company_id, zone_code, zone_name, states, is_active)
             VALUES ($1,$2,$3,$4,$5,$6)`,
            [vid, company_id, d.zone_code, d.zone_name, d.states ?? [], d.is_active ?? true]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'travel_zones',
          action: 'UPDATE', newValue: `${data.length} zones replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'city_classification': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'city_classification data must be an array' });
        }
        await client.query('DELETE FROM city_classification WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO city_classification
               (policy_version_id, company_id, city_id, city_name, classification, zone_id)
             VALUES ($1,$2,$3,$4,$5,$6)`,
            [vid, company_id, d.city_id ?? null, d.city_name, d.classification ?? 'tier2', d.zone_id ?? null]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'city_classification',
          action: 'UPDATE', newValue: `${data.length} cities replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'allowance_rules': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'allowance_rules data must be an array' });
        }
        await client.query('DELETE FROM allowance_rules WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO allowance_rules
               (policy_version_id, company_id, designation_id, zone_id, city_class,
                da_per_day, da_half_day, incidental_per_day, is_active)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
            [vid, company_id, d.designation_id, d.zone_id ?? null, d.city_class ?? null,
             d.da_per_day ?? 0, d.da_half_day ?? 0, d.incidental_per_day ?? 0, d.is_active ?? true]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'allowance_rules',
          action: 'UPDATE', newValue: `${data.length} rules replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'lodging_rules': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'lodging_rules data must be an array' });
        }
        await client.query('DELETE FROM lodging_rules WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO lodging_rules
               (policy_version_id, company_id, designation_id, city_class,
                max_per_night, receipt_required, gst_claimable, notes, is_active)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
            [vid, company_id, d.designation_id, d.city_class ?? 'tier2',
             d.max_per_night ?? 0, d.receipt_required ?? true, d.gst_claimable ?? true,
             d.notes ?? null, d.is_active ?? true]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'lodging_rules',
          action: 'UPDATE', newValue: `${data.length} rules replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'boarding_rules': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'boarding_rules data must be an array' });
        }
        await client.query('DELETE FROM boarding_rules WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO boarding_rules
               (policy_version_id, company_id, designation_id, meal_type,
                max_amount, receipt_required, is_active)
             VALUES ($1,$2,$3,$4,$5,$6,$7)`,
            [vid, company_id, d.designation_id, d.meal_type,
             d.max_amount ?? 0, d.receipt_required ?? false, d.is_active ?? true]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'boarding_rules',
          action: 'UPDATE', newValue: `${data.length} rules replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'transport_rules': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'transport_rules data must be an array' });
        }
        await client.query('DELETE FROM transport_rules WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO transport_rules
               (policy_version_id, company_id, designation_id, transport_mode,
                rate_per_km, max_per_trip, entitle_class, receipt_required, is_active, notes)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10)`,
            [vid, company_id, d.designation_id, d.transport_mode,
             d.rate_per_km ?? null, d.max_per_trip ?? null, d.entitle_class ?? null,
             d.receipt_required ?? false, d.is_active ?? true, d.notes ?? null]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'transport_rules',
          action: 'UPDATE', newValue: `${data.length} rules replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'approval_workflows': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'approval_workflows data must be an array' });
        }
        await client.query('DELETE FROM approval_workflows WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO approval_workflows
               (policy_version_id, company_id, workflow_name, expense_type_code,
                amount_from, amount_to, level, approver_role_id, auto_approve,
                escalation_days, is_active)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)`,
            [vid, company_id, d.workflow_name, d.expense_type_code ?? null,
             d.amount_from ?? 0, d.amount_to ?? null, d.level ?? 1,
             d.approver_role_id ?? null, d.auto_approve ?? false,
             d.escalation_days ?? 3, d.is_active ?? true]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'approval_workflows',
          action: 'UPDATE', newValue: `${data.length} workflows replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'expense_types': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'expense_types data must be an array' });
        }
        await client.query('DELETE FROM expense_types WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO expense_types
               (policy_version_id, company_id, code, name, description, gl_code,
                max_per_claim, max_per_month, receipt_required, taxable, is_active, sort_order)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)`,
            [vid, company_id, d.code, d.name, d.description ?? null, d.gl_code ?? null,
             d.max_per_claim ?? null, d.max_per_month ?? null,
             d.receipt_required ?? true, d.taxable ?? false, d.is_active ?? true, d.sort_order ?? 0]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'expense_types',
          action: 'UPDATE', newValue: `${data.length} types replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }

      case 'submission_rules': {
        if (!Array.isArray(data)) {
          await client.query('ROLLBACK');
          return res.status(400).json({ success: false, error: 'submission_rules data must be an array' });
        }
        await client.query('DELETE FROM submission_rules WHERE policy_version_id = $1', [vid]);
        for (const d of data) {
          await client.query(
            `INSERT INTO submission_rules
               (policy_version_id, company_id, rule_type, days_limit,
                reference_event, grace_days, penalty_type, description, is_active)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
            [vid, company_id, d.rule_type, d.days_limit ?? 30,
             d.reference_event ?? null, d.grace_days ?? 0,
             d.penalty_type ?? 'flag', d.description ?? null, d.is_active ?? true]
          );
        }
        await _audit(client, {
          companyId: company_id, policyVersionId: vid, tableName: 'submission_rules',
          action: 'UPDATE', newValue: `${data.length} rules replaced`, changedBy: req.user.userId, reason,
        });
        break;
      }
    }

    await client.query('UPDATE policy_versions SET updated_at = NOW() WHERE id = $1', [vid]);
    await client.query('COMMIT');

    // Return updated config
    const updatedVersion = await pool.query('SELECT * FROM policy_versions WHERE id = $1', [vid]);
    res.json({ success: true, data: updatedVersion.rows[0], message: `Section '${section}' updated` });

  } catch (err) {
    await client.query('ROLLBACK').catch(() => {});
    console.error('[Policy] PUT /config error:', err.message);
    if (err.status === 403) return res.status(403).json({ success: false, error: err.message });
    res.status(500).json({ success: false, error: 'Failed to update policy config' });
  } finally {
    client.release();
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── ADMIN: POST /policy/config/:company_id/activate ──────────────────────────
// Activate the current draft. Archives the previous active version.
// Once activated the version is IMMUTABLE — subsequent edits create a new draft.
// ─────────────────────────────────────────────────────────────────────────────
router.post('/config/:company_id/activate', async (req, res) => {
  const { company_id } = req.params;
  const { effective_from, reason } = req.body;

  const client = await pool.connect();
  try {
    const callerCompanyId = await _getCompanyId(req.user.userId);
    _assertCompanyAccess(req, company_id, callerCompanyId);

    await client.query('BEGIN');

    const draft = await _getDraftVersion(company_id);
    if (!draft) {
      await client.query('ROLLBACK');
      return res.status(404).json({ success: false, error: 'No draft policy found to activate' });
    }

    // Archive any existing active version
    const prevActive = await _getActiveVersion(company_id);
    if (prevActive) {
      await client.query(
        `UPDATE policy_versions
            SET status = 'archived', archived_by = $1, archived_at = NOW(), updated_at = NOW()
          WHERE id = $2`,
        [req.user.userId, prevActive.id]
      );
      await _audit(client, {
        companyId: company_id, policyVersionId: prevActive.id,
        tableName: 'policy_versions', recordId: prevActive.id,
        action: 'ARCHIVE', oldValue: 'active', newValue: 'archived',
        changedBy: req.user.userId, reason,
      });
    }

    // Activate the draft
    await client.query(
      `UPDATE policy_versions
          SET status = 'active', activated_by = $1, activated_at = NOW(),
              effective_from = COALESCE($2, CURRENT_DATE), updated_at = NOW()
        WHERE id = $3`,
      [req.user.userId, effective_from ?? null, draft.id]
    );

    await _audit(client, {
      companyId: company_id, policyVersionId: draft.id,
      tableName: 'policy_versions', recordId: draft.id,
      action: 'ACTIVATE', oldValue: 'draft', newValue: 'active',
      changedBy: req.user.userId, reason,
    });

    await client.query('COMMIT');

    const activated = await pool.query('SELECT * FROM policy_versions WHERE id = $1', [draft.id]);
    res.json({ success: true, data: activated.rows[0], message: `Policy v${draft.version_number} is now active` });

  } catch (err) {
    await client.query('ROLLBACK').catch(() => {});
    console.error('[Policy] POST /activate error:', err.message);
    if (err.status === 403) return res.status(403).json({ success: false, error: err.message });
    res.status(500).json({ success: false, error: 'Failed to activate policy' });
  } finally {
    client.release();
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── ADMIN: GET /policy/versions/:company_id ───────────────────────────────────
// List all policy versions (paginated).
// ─────────────────────────────────────────────────────────────────────────────
router.get('/versions/:company_id', async (req, res) => {
  const { company_id } = req.params;
  try {
    const callerCompanyId = await _getCompanyId(req.user.userId);
    _assertCompanyAccess(req, company_id, callerCompanyId);

    const result = await pool.query(
      `SELECT pv.*,
              uc.full_name  AS created_by_name,
              ua.full_name  AS activated_by_name,
              uar.full_name AS archived_by_name
         FROM policy_versions pv
         LEFT JOIN users uc  ON uc.id  = pv.created_by
         LEFT JOIN users ua  ON ua.id  = pv.activated_by
         LEFT JOIN users uar ON uar.id = pv.archived_by
        WHERE pv.company_id = $1
        ORDER BY pv.version_number DESC`,
      [company_id]
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Policy] GET /versions error:', err.message);
    if (err.status === 403) return res.status(403).json({ success: false, error: err.message });
    res.status(500).json({ success: false, error: 'Failed to fetch versions' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── ADMIN: GET /policy/audit/:company_id ─────────────────────────────────────
// Full audit log with pagination.
// Query params: page (default 1), limit (default 50), action, table_name
// ─────────────────────────────────────────────────────────────────────────────
router.get('/audit/:company_id', async (req, res) => {
  const { company_id } = req.params;
  const { page = '1', limit = '50', action, table_name } = req.query;

  const pageNum  = Math.max(1, parseInt(page) || 1);
  const limitNum = Math.min(200, Math.max(1, parseInt(limit) || 50));
  const offset   = (pageNum - 1) * limitNum;

  try {
    const callerCompanyId = await _getCompanyId(req.user.userId);
    _assertCompanyAccess(req, company_id, callerCompanyId);

    const conditions = ['pel.company_id = $1'];
    const params     = [company_id];
    let   idx        = 2;

    if (action) { conditions.push(`pel.action = $${idx++}`); params.push(action); }
    if (table_name) { conditions.push(`pel.table_name = $${idx++}`); params.push(table_name); }

    const where = conditions.join(' AND ');

    const [dataRes, countRes] = await Promise.all([
      pool.query(
        `SELECT pel.*,
                u.full_name  AS changed_by_name,
                pv.version_number
           FROM policy_exceptions_log pel
           LEFT JOIN users           u  ON u.id  = pel.changed_by
           LEFT JOIN policy_versions pv ON pv.id = pel.policy_version_id
          WHERE ${where}
          ORDER BY pel.changed_at DESC
          LIMIT $${idx} OFFSET $${idx + 1}`,
        [...params, limitNum, offset]
      ),
      pool.query(`SELECT COUNT(*) FROM policy_exceptions_log pel WHERE ${where}`, params),
    ]);

    const total = parseInt(countRes.rows[0].count);
    res.json({
      success: true,
      data: dataRes.rows,
      pagination: { page: pageNum, limit: limitNum, total, pages: Math.ceil(total / limitNum) },
    });
  } catch (err) {
    console.error('[Policy] GET /audit error:', err.message);
    if (err.status === 403) return res.status(403).json({ success: false, error: err.message });
    res.status(500).json({ success: false, error: 'Failed to fetch audit log' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── ADMIN: POST /policy/exception ────────────────────────────────────────────
// Log a manual policy exception grant (e.g. approved over-limit claim).
// Body: { company_id, policy_version_id?, expense_ref?, amount?, reason }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/exception', async (req, res) => {
  const { company_id, policy_version_id, expense_ref, amount, reason } = req.body;
  if (!company_id || !reason) {
    return res.status(400).json({ success: false, error: 'company_id and reason are required' });
  }
  try {
    const callerCompanyId = await _getCompanyId(req.user.userId);
    _assertCompanyAccess(req, company_id, callerCompanyId);

    const client = await pool.connect();
    try {
      await client.query('BEGIN');
      await _audit(client, {
        companyId: company_id,
        policyVersionId: policy_version_id ?? null,
        tableName: 'expense_types',
        recordId: expense_ref ?? null,
        action: 'EXCEPTION_GRANT',
        newValue: amount != null ? String(amount) : null,
        changedBy: req.user.userId,
        reason,
        metadata: { expense_ref, amount },
      });
      await client.query('COMMIT');
      res.status(201).json({ success: true, message: 'Exception logged' });
    } catch (e) {
      await client.query('ROLLBACK');
      throw e;
    } finally {
      client.release();
    }
  } catch (err) {
    console.error('[Policy] POST /exception error:', err.message);
    if (err.status === 403) return res.status(403).json({ success: false, error: err.message });
    res.status(500).json({ success: false, error: 'Failed to log exception' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── MOBILE: GET /policy/active ────────────────────────────────────────────────
// Return lightweight summary of the active policy for the caller's company.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/active', async (req, res) => {
  try {
    const companyId = await _getCompanyId(req.user.userId);
    if (!companyId) return res.status(404).json({ success: false, error: 'User has no company' });

    const version = await _getActiveVersion(companyId);
    if (!version) {
      return res.status(404).json({ success: false, error: 'No active policy for your company' });
    }

    const cpRes = await pool.query(
      'SELECT * FROM company_profile WHERE policy_version_id = $1',
      [version.id]
    );
    res.json({
      success: true,
      data: { version, companyProfile: cpRes.rows[0] ?? null },
    });
  } catch (err) {
    console.error('[Policy] GET /active error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch active policy' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── MOBILE: GET /policy/version ───────────────────────────────────────────────
// Return active policy version metadata (for cache-busting on the device).
// ─────────────────────────────────────────────────────────────────────────────
router.get('/version', async (req, res) => {
  try {
    const companyId = await _getCompanyId(req.user.userId);
    if (!companyId) return res.status(404).json({ success: false, error: 'User has no company' });

    const version = await _getActiveVersion(companyId);
    if (!version) {
      return res.status(404).json({ success: false, error: 'No active policy for your company' });
    }
    res.json({
      success: true,
      data: {
        version_number: version.version_number,
        activated_at:   version.activated_at,
        effective_from: version.effective_from,
        policy_name:    version.policy_name,
      },
    });
  } catch (err) {
    console.error('[Policy] GET /version error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch version' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── MOBILE: GET /policy/date-entitlement ─────────────────────────────────────
// Date-aware entitlement for the DateZonePickerScreen.
// Query: date=YYYY-MM-DD, lat?, lng?
// Returns flat structure: zone, km, daily_allowance, fuel_rate, lodging limits,
//                         boarding_limit, is_sunday_warning, has_tour_plan.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/date-entitlement', async (req, res) => {
  const { date, lat, lng } = req.query;
  if (!date || !/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    return res.status(400).json({ success: false, error: 'date param required (YYYY-MM-DD)' });
  }

  try {
    const userId    = req.user.userId;
    const companyId = await _getCompanyId(userId);
    if (!companyId) return res.status(404).json({ success: false, error: 'User has no company' });

    const version = await _getActiveVersion(companyId);
    if (!version) {
      // No active policy — return a graceful default
      return res.json({
        success: true,
        data: {
          zone: 'hq', one_way_km: 0, daily_allowance: 0, da_half_day: 0,
          fuel_rate: null, lodging_limit_metro: null, lodging_limit_non_metro: null,
          boarding_limit: 0, flat_rate_amount: null,
          is_sunday_warning: new Date(date).getDay() === 0,
          has_tour_plan: false, tour_plan_name: null, designation_name: null,
        },
      });
    }

    const designation = await _getDesignationForUser(userId, companyId, version.id);
    const did = designation?.id ?? null;

    // ── Tour plan check ──────────────────────────────────────────────────────
    const tpRes = await pool.query(
      `SELECT id, blood_bank_name AS name, city,
              COALESCE(tp.zone_type::text, '') AS zone_type
         FROM tour_plans tp
        WHERE tp.user_id = $1
          AND tp.plan_date::date = $2::date
          AND tp.status NOT IN ('cancelled','rejected')
        LIMIT 1`,
      [userId, date]
    );
    const tourPlan = tpRes.rows[0] ?? null;

    // ── Zone detection ───────────────────────────────────────────────────────
    // Priority: tour plan zone_type → GPS distance → HQ default
    let zone = 'hq';
    let oneWayKm = 0;

    if (tourPlan?.zone_type) {
      const zt = tourPlan.zone_type.toLowerCase();
      if (zt === 'outstation') zone = 'outstation';
      else if (zt === 'ex_hq' || zt === 'ex hq') zone = 'ex_hq';
      else zone = 'hq';
    } else if (lat && lng) {
      // Use km_mapping to get the closest known distance
      const kmRes = await pool.query(
        `SELECT km_distance FROM km_mapping
          WHERE user_id = $1
          ORDER BY ABS(km_distance - (
            6371 * acos(
              cos(radians($2::float)) * cos(radians(lat::float)) *
              cos(radians(lng::float) - radians($3::float)) +
              sin(radians($2::float)) * sin(radians(lat::float))
            )
          )) ASC
          LIMIT 1`,
        [userId, parseFloat(lat), parseFloat(lng)]
      ).catch(() => ({ rows: [] }));

      // Simple distance calculation (straight-line, approximate)
      const hqRes = await pool.query(
        `SELECT hq_lat, hq_lng FROM entities WHERE id = $1 LIMIT 1`,
        [companyId]
      ).catch(() => ({ rows: [] }));

      if (hqRes.rows[0]?.hq_lat && hqRes.rows[0]?.hq_lng) {
        const R = 6371;
        const dLat = (parseFloat(lat) - hqRes.rows[0].hq_lat) * Math.PI / 180;
        const dLng = (parseFloat(lng) - hqRes.rows[0].hq_lng) * Math.PI / 180;
        const a = Math.sin(dLat / 2) ** 2 +
          Math.cos(parseFloat(lat) * Math.PI / 180) *
          Math.cos(hqRes.rows[0].hq_lat * Math.PI / 180) *
          Math.sin(dLng / 2) ** 2;
        oneWayKm = Math.round(2 * R * Math.asin(Math.sqrt(a)));
      } else if (kmRes.rows[0]) {
        oneWayKm = kmRes.rows[0].km_distance;
      }

      if (oneWayKm > 50) zone = 'outstation';
      else if (oneWayKm > 0) zone = 'ex_hq';
    }

    // ── Allowance lookup ─────────────────────────────────────────────────────
    // Match by zone_id if possible, else fallback to first rule for designation.
    const zoneRow = zone !== 'hq' ? await pool.query(
      `SELECT id FROM travel_zones
        WHERE policy_version_id = $1
          AND LOWER(zone_code) LIKE $2
          AND is_active = TRUE
        LIMIT 1`,
      [version.id, `%${zone.replace('_', '%')}%`]
    ).then(r => r.rows[0]) : null;

    const [arRes, lrMetroRes, lrNonMetroRes, brRes, trRes] = await Promise.all([
      did ? pool.query(
        `SELECT da_per_day, da_half_day, incidental_per_day
           FROM allowance_rules
          WHERE policy_version_id = $1 AND designation_id = $2 AND is_active = TRUE
            ${zoneRow ? 'AND (zone_id = $3 OR zone_id IS NULL)' : ''}
          ORDER BY zone_id NULLS LAST LIMIT 1`,
        zoneRow ? [version.id, did, zoneRow.id] : [version.id, did]
      ) : Promise.resolve({ rows: [] }),

      did ? pool.query(
        `SELECT max_per_night FROM lodging_rules
          WHERE policy_version_id = $1 AND designation_id = $2
            AND city_class = 'metro' AND is_active = TRUE LIMIT 1`,
        [version.id, did]
      ) : Promise.resolve({ rows: [] }),

      did ? pool.query(
        `SELECT max_per_night FROM lodging_rules
          WHERE policy_version_id = $1 AND designation_id = $2
            AND city_class = 'tier2' AND is_active = TRUE LIMIT 1`,
        [version.id, did]
      ) : Promise.resolve({ rows: [] }),

      did ? pool.query(
        `SELECT COALESCE(SUM(max_amount), 0) AS total
           FROM boarding_rules
          WHERE policy_version_id = $1 AND designation_id = $2 AND is_active = TRUE`,
        [version.id, did]
      ) : Promise.resolve({ rows: [{ total: 0 }] }),

      did ? pool.query(
        `SELECT rate_per_km, max_per_trip FROM transport_rules
          WHERE policy_version_id = $1 AND designation_id = $2
            AND transport_mode = 'own_vehicle' AND is_active = TRUE LIMIT 1`,
        [version.id, did]
      ) : Promise.resolve({ rows: [] }),
    ]);

    const ar      = arRes.rows[0];
    const trOwn   = trRes.rows[0];
    const isSunday = new Date(date).getDay() === 0;

    res.json({
      success: true,
      data: {
        zone,
        one_way_km:             oneWayKm,
        daily_allowance:        parseFloat(ar?.da_per_day        ?? 0),
        da_half_day:            parseFloat(ar?.da_half_day       ?? 0),
        incidental_per_day:     parseFloat(ar?.incidental_per_day ?? 0),
        fuel_rate:              zone !== 'hq' ? parseFloat(trOwn?.rate_per_km ?? 0) : null,
        lodging_limit_metro:    zone === 'outstation' ? parseFloat(lrMetroRes.rows[0]?.max_per_night ?? 0) : null,
        lodging_limit_non_metro:zone === 'outstation' ? parseFloat(lrNonMetroRes.rows[0]?.max_per_night ?? 0) : null,
        boarding_limit:         parseFloat(brRes.rows[0]?.total ?? 0),
        flat_rate_amount:       zone !== 'hq' ? parseFloat(trOwn?.max_per_trip ?? 0) || null : null,
        is_sunday_warning:      isSunday,
        has_tour_plan:          tourPlan !== null,
        tour_plan_name:         tourPlan?.name ?? null,
        designation_name:       designation?.name ?? null,
      },
    });
  } catch (err) {
    console.error('[Policy] GET /date-entitlement error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch date entitlement' });
  }
});

// ── MOBILE: GET /policy/entitlement ──────────────────────────────────────────
// Return allowance + lodging + boarding + transport rules for the caller's
// designation under the active policy.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/entitlement', async (req, res) => {
  try {
    const companyId = await _getCompanyId(req.user.userId);
    if (!companyId) return res.status(404).json({ success: false, error: 'User has no company' });

    const version = await _getActiveVersion(companyId);
    if (!version) return res.status(404).json({ success: false, error: 'No active policy' });

    const designation = await _getDesignationForUser(req.user.userId, companyId, version.id);
    if (!designation) {
      return res.json({ success: true, data: { designation: null, allowances: [], lodging: [], boarding: [], transport: [] } });
    }

    const did = designation.id;
    const [arRes, lrRes, brRes, trRes] = await Promise.all([
      pool.query('SELECT * FROM allowance_rules   WHERE policy_version_id=$1 AND designation_id=$2 AND is_active=TRUE', [version.id, did]),
      pool.query('SELECT * FROM lodging_rules     WHERE policy_version_id=$1 AND designation_id=$2 AND is_active=TRUE', [version.id, did]),
      pool.query('SELECT * FROM boarding_rules    WHERE policy_version_id=$1 AND designation_id=$2 AND is_active=TRUE', [version.id, did]),
      pool.query('SELECT * FROM transport_rules   WHERE policy_version_id=$1 AND designation_id=$2 AND is_active=TRUE', [version.id, did]),
    ]);

    res.json({
      success: true,
      data: {
        designation,
        allowances: arRes.rows,
        lodging:    lrRes.rows,
        boarding:   brRes.rows,
        transport:  trRes.rows,
      },
    });
  } catch (err) {
    console.error('[Policy] GET /entitlement error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch entitlement' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── MOBILE: POST /policy/validate ────────────────────────────────────────────
// Validate a proposed expense against the active policy rules.
// Body: { expense_type_code, amount, city_class?, transport_mode?, meal_type? }
// Returns: { allowed: bool, limit: number|null, requires_receipt: bool, notes: [] }
// ─────────────────────────────────────────────────────────────────────────────
router.post('/validate', async (req, res) => {
  const { expense_type_code, amount, city_class, transport_mode, meal_type } = req.body;
  if (expense_type_code == null || amount == null) {
    return res.status(400).json({ success: false, error: 'expense_type_code and amount are required' });
  }

  try {
    const companyId = await _getCompanyId(req.user.userId);
    if (!companyId) return res.status(404).json({ success: false, error: 'User has no company' });

    const version = await _getActiveVersion(companyId);
    if (!version) return res.status(404).json({ success: false, error: 'No active policy' });

    const designation = await _getDesignationForUser(req.user.userId, companyId, version.id);
    const amountNum = parseFloat(amount);
    const notes     = [];
    let   allowed   = true;
    let   limit     = null;
    let   requiresReceipt = false;

    // Check company-level auto_approve and receipt threshold
    const cpRes = await pool.query(
      'SELECT * FROM company_profile WHERE policy_version_id = $1',
      [version.id]
    );
    const cp = cpRes.rows[0];
    if (cp) {
      if (amountNum > parseFloat(cp.receipt_required_above || 500)) {
        requiresReceipt = true;
        notes.push(`Receipt required for amounts above ₹${cp.receipt_required_above}`);
      }
    }

    // Check expense type limits
    const etRes = await pool.query(
      `SELECT * FROM expense_types
        WHERE policy_version_id = $1 AND code = $2 AND is_active = TRUE`,
      [version.id, expense_type_code]
    );
    if (etRes.rows.length) {
      const et = etRes.rows[0];
      if (et.receipt_required) requiresReceipt = true;
      if (et.max_per_claim != null && amountNum > parseFloat(et.max_per_claim)) {
        allowed = false;
        limit   = parseFloat(et.max_per_claim);
        notes.push(`Exceeds per-claim limit of ₹${et.max_per_claim} for ${et.name}`);
      }
    }

    // Check lodging limit if applicable
    if (expense_type_code === 'LODGING' && designation && city_class) {
      const lr = await pool.query(
        `SELECT * FROM lodging_rules
          WHERE policy_version_id=$1 AND designation_id=$2 AND city_class=$3 AND is_active=TRUE`,
        [version.id, designation.id, city_class]
      );
      if (lr.rows.length) {
        const rule = lr.rows[0];
        if (rule.receipt_required) requiresReceipt = true;
        if (amountNum > parseFloat(rule.max_per_night)) {
          allowed = false;
          limit   = parseFloat(rule.max_per_night);
          notes.push(`Lodging limit for ${city_class} is ₹${rule.max_per_night}/night`);
        }
      }
    }

    // Check transport rate if applicable
    if (expense_type_code === 'TRANSPORT' && designation && transport_mode) {
      const tr = await pool.query(
        `SELECT * FROM transport_rules
          WHERE policy_version_id=$1 AND designation_id=$2 AND transport_mode=$3 AND is_active=TRUE`,
        [version.id, designation.id, transport_mode]
      );
      if (tr.rows.length) {
        const rule = tr.rows[0];
        if (rule.receipt_required) requiresReceipt = true;
        if (rule.max_per_trip != null && amountNum > parseFloat(rule.max_per_trip)) {
          allowed = false;
          limit   = parseFloat(rule.max_per_trip);
          notes.push(`Transport limit for ${transport_mode} is ₹${rule.max_per_trip}/trip`);
        }
      }
    }

    res.json({
      success: true,
      data: { allowed, limit, requires_receipt: requiresReceipt, notes },
    });
  } catch (err) {
    console.error('[Policy] POST /validate error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to validate expense' });
  }
});

// ── MOBILE: POST /policy/validate-comprehensive ──────────────────────────────
// Deep validation including frequency, documents, and duplicates.
// ─────────────────────────────────────────────────────────────────────────────
router.post('/validate-comprehensive', async (req, res) => {
  try {
    const policy = await validateExpensePolicy(req.user.userId, req.body);
    res.json({ success: true, ...policy });
  } catch (err) {
    console.error('[Policy] POST /validate-comprehensive error:', err.message);
    res.status(500).json({ success: false, error: 'Policy validation failed' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── MOBILE: GET /policy/expense-types ────────────────────────────────────────
// Return active expense types for the caller's company policy.
// ─────────────────────────────────────────────────────────────────────────────
router.get('/expense-types', async (req, res) => {
  try {
    const companyId = await _getCompanyId(req.user.userId);
    if (!companyId) return res.status(404).json({ success: false, error: 'User has no company' });

    const version = await _getActiveVersion(companyId);
    if (!version) return res.status(404).json({ success: false, error: 'No active policy' });

    const result = await pool.query(
      `SELECT * FROM expense_types
        WHERE policy_version_id = $1 AND is_active = TRUE
        ORDER BY sort_order, name`,
      [version.id]
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Policy] GET /expense-types error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch expense types' });
  }
});

// ─────────────────────────────────────────────────────────────────────────────
// ── MOBILE: GET /policy/approval-chain ───────────────────────────────────────
// Return the approval chain for a given amount and optional expense type.
// Query params: amount (required), expense_type_code (optional)
// ─────────────────────────────────────────────────────────────────────────────
router.get('/approval-chain', async (req, res) => {
  const { amount, expense_type_code } = req.query;
  if (!amount) {
    return res.status(400).json({ success: false, error: 'amount query param is required' });
  }

  try {
    const companyId = await _getCompanyId(req.user.userId);
    if (!companyId) return res.status(404).json({ success: false, error: 'User has no company' });

    const version = await _getActiveVersion(companyId);
    if (!version) return res.status(404).json({ success: false, error: 'No active policy' });

    const amountNum = parseFloat(amount);
    const conditions = [
      'aw.policy_version_id = $1',
      'aw.is_active = TRUE',
      'aw.amount_from <= $2',
      '(aw.amount_to IS NULL OR aw.amount_to >= $2)',
    ];
    const params = [version.id, amountNum];
    let idx = 3;

    if (expense_type_code) {
      conditions.push(`(aw.expense_type_code IS NULL OR aw.expense_type_code = $${idx++})`);
      params.push(expense_type_code);
    }

    const result = await pool.query(
      `SELECT aw.*, r.name AS approver_role_name
         FROM approval_workflows aw
         LEFT JOIN roles r ON r.id = aw.approver_role_id
        WHERE ${conditions.join(' AND ')}
        ORDER BY aw.level ASC`,
      params
    );

    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Policy] GET /approval-chain error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch approval chain' });
  }
});

module.exports = router;
