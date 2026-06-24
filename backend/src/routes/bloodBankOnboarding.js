// Blood Bank Onboarding — CRUD with file upload
const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');
const multer       = require('multer');
const path         = require('path');
const fs           = require('fs');

router.use(authenticate);

// Role 2 (Company Admin) can write; role 1 (Super Admin) can also write
const canWrite = (roleId) => [1, 2].includes(roleId);

// ── Upload config ─────────────────────────────────────────────────────────────
const logoDir = path.join(__dirname, '../../uploads/bloodbanks/logos');
const docsDir = path.join(__dirname, '../../uploads/bloodbanks/docs');
[logoDir, docsDir].forEach(d => { if (!fs.existsSync(d)) fs.mkdirSync(d, { recursive: true }); });

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, file.fieldname === 'logo' ? logoDir : docsDir);
  },
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase() || '.bin';
    cb(null, `${file.fieldname}_${Date.now()}${ext}`);
  },
});
const upload = multer({ storage, limits: { fileSize: 10 * 1024 * 1024 } });
const uploadFields = upload.fields([
  { name: 'logo',      maxCount: 1  },
  { name: 'documents', maxCount: 10 },
]);

// ── Helpers ───────────────────────────────────────────────────────────────────
const toInt   = (v) => v !== null && v !== undefined && v !== '' && v !== 'null' ? parseInt(v, 10)    : null;
const toFloat = (v) => v !== null && v !== undefined && v !== '' && v !== 'null' ? parseFloat(v)      : null;
const toStr   = (v) => v !== null && v !== undefined && v !== '' && v !== 'null' ? String(v).trim()   : null;

const BB_COLS = `
  bb.id, bb.name, bb.entity_license_number, bb.license_validity,
  bb.entity_contact_person, bb.blood_bank_code, bb.email, bb.mobile_no,
  bb.gstin, bb.pan_id,
  bb.country_id, co.name           AS country_name,
  bb.state_id,   s.state_name,
  bb.city_id,    c.name            AS city_name,
  bb.address, bb.pincode,
  bb.ffp_procurement_company, bb.final_accepted_offer, bb.payment_terms,
  bb.fax_number, bb.bank_account_number, bb.ifsc_code,
  bb.logo, bb.entity_customer_care_no, bb.billing_address,
  bb.latitude, bb.longitude, bb.documents,
  bb.account_status, bb.created_at, bb.updated_at
`;
const BB_JOINS = `
  LEFT JOIN countries co ON co.id = bb.country_id
  LEFT JOIN states    s  ON s.id  = bb.state_id
  LEFT JOIN cities    c  ON c.id  = bb.city_id
`;

// ── GET /api/bloodbanks ───────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  try {
    const { page = 1, limit = 50, status } = req.query;
    const offset = (parseInt(page, 10) - 1) * parseInt(limit, 10);
    const conditions = [];
    const params     = [];

    if (status) {
      conditions.push(`bb.account_status = $${params.length + 1}`);
      params.push(status);
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

    const [rowsRes, countRes] = await Promise.all([
      pool.query(
        `SELECT ${BB_COLS} FROM onboard_blood_banks bb ${BB_JOINS}
         ${where} ORDER BY bb.id DESC
         LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
        [...params, parseInt(limit, 10), offset]
      ),
      pool.query(`SELECT COUNT(*) FROM onboard_blood_banks bb ${where}`, params),
    ]);

    res.json({ success: true, data: rowsRes.rows, total: parseInt(countRes.rows[0].count, 10) });
  } catch (err) {
    console.error('[BBOnboard] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch blood banks' });
  }
});

// ── GET /api/bloodbanks/:id ───────────────────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT ${BB_COLS} FROM onboard_blood_banks bb ${BB_JOINS} WHERE bb.id = $1`,
      [req.params.id]
    );
    if (!result.rows.length) return res.status(404).json({ success: false, error: 'Not found' });
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[BBOnboard] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch blood bank' });
  }
});

// ── POST /api/bloodbanks ──────────────────────────────────────────────────────
router.post('/', uploadFields, async (req, res) => {
  if (!canWrite(req.user.roleId)) return res.status(403).json({ success: false, error: 'Not authorized' });

  const name    = toStr(req.body.name);
  const license = toStr(req.body.entityLicenseNumber);
  if (!name)    return res.status(400).json({ success: false, error: 'name is required' });
  if (!license) return res.status(400).json({ success: false, error: 'entityLicenseNumber is required' });

  const logoUrl  = req.files?.logo?.[0]  ? `/uploads/bloodbanks/logos/${req.files.logo[0].filename}`  : null;
  const docPaths = (req.files?.documents || []).map(f => `/uploads/bloodbanks/docs/${f.filename}`);

  try {
    const result = await pool.query(
      `INSERT INTO onboard_blood_banks (
         name, entity_license_number, license_validity, entity_contact_person,
         blood_bank_code, email, mobile_no, gstin, pan_id,
         country_id, state_id, city_id, address, pincode,
         ffp_procurement_company, final_accepted_offer, payment_terms,
         fax_number, bank_account_number, ifsc_code,
         logo, entity_customer_care_no, billing_address,
         latitude, longitude, documents, account_status
       ) VALUES (
         $1,$2,$3,$4,$5,$6,$7,$8,$9,
         $10,$11,$12,$13,$14,$15,$16,$17,
         $18,$19,$20,$21,$22,$23,$24,$25,$26,$27
       ) RETURNING id, name, entity_license_number, account_status, created_at`,
      [
        name, license,
        toStr(req.body.licenseValidity)   || null,
        toStr(req.body.entityContactPerson),
        toStr(req.body.bloodBankCode),
        toStr(req.body.email),
        toStr(req.body.mobileNo),
        toStr(req.body.gstin),
        toStr(req.body.panId),
        toInt(req.body.countryId),
        toInt(req.body.stateId),
        toInt(req.body.cityId),
        toStr(req.body.address),
        toStr(req.body.pincode),
        toStr(req.body.ffpProcurementCompany),
        toStr(req.body.finalAcceptedOffer),
        toStr(req.body.paymentTerms),
        toStr(req.body.faxNumber),
        toStr(req.body.bankAccountNumber),
        toStr(req.body.ifscCode),
        logoUrl,
        toStr(req.body.entityCustomerCareNo),
        toStr(req.body.billingAddress),
        toFloat(req.body.latitude),
        toFloat(req.body.longitude),
        JSON.stringify(docPaths),
        toStr(req.body.accountStatus) || 'active',
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[BBOnboard] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create blood bank' });
  }
});

// ── PUT /api/bloodbanks/:id ───────────────────────────────────────────────────
router.put('/:id', uploadFields, async (req, res) => {
  if (!canWrite(req.user.roleId)) return res.status(403).json({ success: false, error: 'Not authorized' });

  const newLogoUrl = req.files?.logo?.[0] ? `/uploads/bloodbanks/logos/${req.files.logo[0].filename}` : undefined;
  const newDocPaths = req.files?.documents?.length
    ? (req.files.documents).map(f => `/uploads/bloodbanks/docs/${f.filename}`)
    : undefined;

  try {
    // Fetch existing docs to merge if needed
    let existingDocs = [];
    if (newDocPaths === undefined) {
      const existing = await pool.query('SELECT documents FROM onboard_blood_banks WHERE id = $1', [req.params.id]);
      if (existing.rows.length) existingDocs = existing.rows[0].documents || [];
    }
    const finalDocs = newDocPaths !== undefined ? newDocPaths : existingDocs;

    const setClauses = [
      `name                    = COALESCE($1,  name)`,
      `entity_license_number   = COALESCE($2,  entity_license_number)`,
      `license_validity        = $3`,
      `entity_contact_person   = $4`,
      `blood_bank_code         = $5`,
      `email                   = $6`,
      `mobile_no               = $7`,
      `gstin                   = $8`,
      `pan_id                  = $9`,
      `country_id              = $10`,
      `state_id                = $11`,
      `city_id                 = $12`,
      `address                 = $13`,
      `pincode                 = $14`,
      `ffp_procurement_company = $15`,
      `final_accepted_offer    = $16`,
      `payment_terms           = $17`,
      `fax_number              = $18`,
      `bank_account_number     = $19`,
      `ifsc_code               = $20`,
      `entity_customer_care_no = $21`,
      `billing_address         = $22`,
      `latitude                = $23`,
      `longitude               = $24`,
      `documents               = $25`,
      `account_status          = COALESCE($26, account_status)`,
      `updated_at              = NOW()`,
    ];

    const params = [
      toStr(req.body.name),
      toStr(req.body.entityLicenseNumber),
      toStr(req.body.licenseValidity) || null,
      toStr(req.body.entityContactPerson),
      toStr(req.body.bloodBankCode),
      toStr(req.body.email),
      toStr(req.body.mobileNo),
      toStr(req.body.gstin),
      toStr(req.body.panId),
      toInt(req.body.countryId),
      toInt(req.body.stateId),
      toInt(req.body.cityId),
      toStr(req.body.address),
      toStr(req.body.pincode),
      toStr(req.body.ffpProcurementCompany),
      toStr(req.body.finalAcceptedOffer),
      toStr(req.body.paymentTerms),
      toStr(req.body.faxNumber),
      toStr(req.body.bankAccountNumber),
      toStr(req.body.ifscCode),
      toStr(req.body.entityCustomerCareNo),
      toStr(req.body.billingAddress),
      toFloat(req.body.latitude),
      toFloat(req.body.longitude),
      JSON.stringify(finalDocs),
      toStr(req.body.accountStatus),
    ]; // $1-$26

    let paramIdx = params.length + 1;
    if (newLogoUrl !== undefined) {
      setClauses.push(`logo = $${paramIdx++}`);
      params.push(newLogoUrl);
    }
    params.push(req.params.id);

    const result = await pool.query(
      `UPDATE onboard_blood_banks SET ${setClauses.join(', ')}
       WHERE id = $${params.length}
       RETURNING id, name, entity_license_number, account_status, updated_at`,
      params
    );
    if (!result.rows.length) return res.status(404).json({ success: false, error: 'Not found' });
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[BBOnboard] PUT /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update blood bank' });
  }
});

// ── DELETE /api/bloodbanks/:id ────────────────────────────────────────────────
router.delete('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) return res.status(403).json({ success: false, error: 'Not authorized' });
  try {
    const result = await pool.query('DELETE FROM onboard_blood_banks WHERE id = $1 RETURNING id', [req.params.id]);
    if (!result.rows.length) return res.status(404).json({ success: false, error: 'Not found' });
    res.json({ success: true, message: 'Blood bank deleted' });
  } catch (err) {
    console.error('[BBOnboard] DELETE /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete blood bank' });
  }
});

module.exports = router;
