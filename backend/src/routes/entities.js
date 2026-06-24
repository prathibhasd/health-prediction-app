// Entity Management — CRUD for entities (Super Admin only for writes)
const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');
const bcrypt       = require('bcryptjs');
const multer       = require('multer');
const path         = require('path');
const fs           = require('fs');

router.use(authenticate);

const SUPER_ADMIN = 1;
const canWrite = (roleId) => roleId === SUPER_ADMIN;

// ── File upload config ────────────────────────────────────────────────────────
const uploadDir = path.join(__dirname, '../../uploads/logos');
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename:    (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase() || '.jpg';
    cb(null, `entity_${Date.now()}${ext}`);
  },
});
const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const allowed = /jpeg|jpg|png|gif|webp/;
    const extOk  = allowed.test(path.extname(file.originalname).toLowerCase());
    const mimeOk = allowed.test((file.mimetype || '').split('/')[1] || '');
    cb(null, extOk || mimeOk);
  },
});

// ── Helpers ───────────────────────────────────────────────────────────────────
const toInt   = (v) => (v !== null && v !== undefined && v !== '' && v !== 'null' && v !== 'undefined')
                       ? parseInt(v, 10) : null;
const toFloat = (v) => (v !== null && v !== undefined && v !== '' && v !== 'null' && v !== 'undefined')
                       ? parseFloat(v) : null;
const toStr   = (v) => (v !== null && v !== undefined && v !== '' && v !== 'null' && v !== 'undefined')
                       ? String(v).trim() : null;

// Explicit column list — password intentionally excluded from all SELECT responses
const ENTITY_COLS = `
  e.id, e.name,
  e.entity_type_id,  et.name  AS entity_type_name,
  e.parent_entity_id, pe.name AS parent_entity_name,
  e.entity_license_number, e.pan_id,
  e.country_id,
  e.state_id,  s.state_name,
  e.city_id,   c.name AS city_name,
  e.address, e.pincode, e.fax_number, e.email, e.mobile_no,
  e.bank_account_number, e.ifsc_code, e.entity_customer_care_no,
  e.gstin, e.billing_address, e.license_validity,
  e.latitude, e.longitude, e.account_status,
  e.manufacturer_marketing, e.username, e.logo_url,
  e.created_at, e.updated_at
`;
const ENTITY_JOINS = `
  LEFT JOIN entity_types et ON et.id = e.entity_type_id
  LEFT JOIN entities    pe ON pe.id  = e.parent_entity_id
  LEFT JOIN cities       c  ON  c.id = e.city_id
  LEFT JOIN states       s  ON  s.id = e.state_id
`;

// ── GET /api/entities ─────────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  try {
    const { page = 1, limit = 50, status } = req.query;
    const offset = (parseInt(page, 10) - 1) * parseInt(limit, 10);
    const conditions = [];
    const params     = [];

    if (status !== undefined) {
      conditions.push(`e.account_status = $${params.length + 1}`);
      params.push(parseInt(status, 10));
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

    const [rowsResult, countResult] = await Promise.all([
      pool.query(
        `SELECT ${ENTITY_COLS} FROM entities e ${ENTITY_JOINS}
         ${where} ORDER BY e.name
         LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
        [...params, parseInt(limit, 10), offset]
      ),
      pool.query(`SELECT COUNT(*) FROM entities e ${where}`, params),
    ]);

    res.json({
      success: true,
      data:    rowsResult.rows,
      total:   parseInt(countResult.rows[0].count, 10),
    });
  } catch (err) {
    console.error('[Entities] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch entities' });
  }
});

// ── GET /api/entities/parents ─────────────────────────────────────────────────
router.get('/parents', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT e.id, e.name, et.name AS entity_type_name
         FROM entities e
         LEFT JOIN entity_types et ON et.id = e.entity_type_id
        WHERE e.account_status = 1
        ORDER BY e.name`
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Entities] GET /parents error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch parent entities' });
  }
});

// ── GET /api/entities/:id ─────────────────────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT ${ENTITY_COLS} FROM entities e ${ENTITY_JOINS} WHERE e.id = $1`,
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Entity not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Entities] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch entity' });
  }
});

// ── POST /api/entities ────────────────────────────────────────────────────────
router.post('/', upload.single('logo'), async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }

  const name     = toStr(req.body.name);
  const mobileNo = toStr(req.body.mobileNo);
  const username = toStr(req.body.username);
  const password = toStr(req.body.password);

  if (!name)     return res.status(400).json({ success: false, error: 'name is required' });
  if (!mobileNo) return res.status(400).json({ success: false, error: 'mobileNo is required' });
  if (!username) return res.status(400).json({ success: false, error: 'username is required' });
  if (!password) return res.status(400).json({ success: false, error: 'password is required' });

  const hashedPassword = await bcrypt.hash(password, 10);
  const logoUrl = req.file ? `/uploads/logos/${req.file.filename}` : null;

  try {
    const result = await pool.query(
      `INSERT INTO entities (
         name, entity_type_id, parent_entity_id, entity_license_number, pan_id,
         country_id, state_id, city_id, address, pincode, fax_number, email, mobile_no,
         bank_account_number, ifsc_code, entity_customer_care_no, gstin, billing_address,
         license_validity, latitude, longitude, account_status,
         manufacturer_marketing, username, password, logo_url
       ) VALUES (
         $1,  $2,  $3,  $4,  $5,
         $6,  $7,  $8,  $9,  $10, $11, $12, $13,
         $14, $15, $16, $17, $18,
         $19, $20, $21, $22,
         $23, $24, $25, $26
       ) RETURNING id, name, username, logo_url, account_status, created_at`,
      [
        name,
        toInt(req.body.entityTypeId),
        toInt(req.body.parentEntityId),
        toStr(req.body.entityLicenseNumber),
        toStr(req.body.panId),
        toInt(req.body.countryId) || 1,
        toInt(req.body.stateId),
        toInt(req.body.cityId),
        toStr(req.body.address),
        toStr(req.body.pincode),
        toStr(req.body.faxNumber),
        toStr(req.body.email),
        mobileNo,
        toStr(req.body.bankAccountNumber),
        toStr(req.body.ifscCode),
        toStr(req.body.entityCustomerCareNo),
        toStr(req.body.gstin),
        toStr(req.body.billingAddress),
        toStr(req.body.licenseValidity),
        toFloat(req.body.latitude),
        toFloat(req.body.longitude),
        toInt(req.body.accountStatus) ?? 1,
        toStr(req.body.manufacturerMarketing),
        username,
        hashedPassword,
        logoUrl,
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Entities] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create entity' });
  }
});

// ── PUT /api/entities/:id ─────────────────────────────────────────────────────
router.put('/:id', upload.single('logo'), async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }

  // Only hash if a new password is provided
  let hashedPassword = null;
  const rawPassword = toStr(req.body.password);
  if (rawPassword) {
    hashedPassword = await bcrypt.hash(rawPassword, 10);
  }

  // Only update logo if a new file was uploaded
  const logoUrl = req.file ? `/uploads/logos/${req.file.filename}` : undefined;

  try {
    // Build dynamic update
    const setClauses = [
      `name                    = COALESCE($1, name)`,
      `entity_type_id          = $2`,
      `parent_entity_id        = $3`,
      `entity_license_number   = $4`,
      `pan_id                  = $5`,
      `country_id              = COALESCE($6, country_id)`,
      `state_id                = $7`,
      `city_id                 = $8`,
      `address                 = $9`,
      `pincode                 = $10`,
      `fax_number              = $11`,
      `email                   = $12`,
      `mobile_no               = COALESCE($13, mobile_no)`,
      `bank_account_number     = $14`,
      `ifsc_code               = $15`,
      `entity_customer_care_no = $16`,
      `gstin                   = $17`,
      `billing_address         = $18`,
      `license_validity        = $19`,
      `latitude                = $20`,
      `longitude               = $21`,
      `account_status          = COALESCE($22, account_status)`,
      `manufacturer_marketing  = $23`,
      `username                = COALESCE($24, username)`,
      `updated_at              = NOW()`,
    ];

    const params = [
      toStr(req.body.name),
      toInt(req.body.entityTypeId),
      toInt(req.body.parentEntityId),
      toStr(req.body.entityLicenseNumber),
      toStr(req.body.panId),
      toInt(req.body.countryId),
      toInt(req.body.stateId),
      toInt(req.body.cityId),
      toStr(req.body.address),
      toStr(req.body.pincode),
      toStr(req.body.faxNumber),
      toStr(req.body.email),
      toStr(req.body.mobileNo),
      toStr(req.body.bankAccountNumber),
      toStr(req.body.ifscCode),
      toStr(req.body.entityCustomerCareNo),
      toStr(req.body.gstin),
      toStr(req.body.billingAddress),
      toStr(req.body.licenseValidity),
      toFloat(req.body.latitude),
      toFloat(req.body.longitude),
      toInt(req.body.accountStatus),
      toStr(req.body.manufacturerMarketing),
      toStr(req.body.username),
    ]; // $1–$24

    // Conditionally append password and logo
    let paramIdx = params.length + 1; // starts at 25
    if (hashedPassword) {
      setClauses.push(`password = $${paramIdx++}`);
      params.push(hashedPassword);
    }
    if (logoUrl !== undefined) {
      setClauses.push(`logo_url = $${paramIdx++}`);
      params.push(logoUrl);
    }

    params.push(req.params.id); // last param = WHERE id = $N

    const result = await pool.query(
      `UPDATE entities SET ${setClauses.join(', ')}
       WHERE id = $${params.length}
       RETURNING id, name, username, logo_url, account_status, updated_at`,
      params
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Entity not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Entities] PUT /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update entity' });
  }
});

module.exports = router;
