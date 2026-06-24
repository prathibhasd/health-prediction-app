// Warehouse Onboarding — CRUD with file upload
const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');
const multer       = require('multer');
const path         = require('path');
const fs           = require('fs');

router.use(authenticate);

const canWrite = (roleId) => [1, 2].includes(roleId);

// ── Upload config ─────────────────────────────────────────────────────────────
const logoDir = path.join(__dirname, '../../uploads/warehouses/logos');
const docsDir = path.join(__dirname, '../../uploads/warehouses/docs');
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

const toStr = (v) => (v !== undefined && v !== '' ? v : null);
const toInt = (v) => (v !== undefined && v !== '' && !isNaN(Number(v)) ? parseInt(v, 10) : null);
const toBool = (v) => v === 'true' || v === true || v === '1' || v === 1;

// ── GET /api/onboard/warehouses ───────────────────────────────────────────────
router.get('/', async (req, res) => {
  const { page = 1, limit = 50, search } = req.query;
  const offset = (parseInt(page) - 1) * parseInt(limit);
  try {
    const conditions = [];
    const params = [];
    if (search) {
      params.push(`%${search}%`);
      conditions.push(`(w.name ILIKE $${params.length} OR w.entity_license_number ILIKE $${params.length} OR w.email ILIKE $${params.length})`);
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const countResult = await pool.query(
      `SELECT COUNT(*) FROM onboard_warehouses w ${where}`, params
    );
    const total = parseInt(countResult.rows[0].count);
    params.push(parseInt(limit));
    params.push(offset);
    const result = await pool.query(
      `SELECT w.*,
              c.name  AS country_name,
              s.state_name,
              ci.name AS city_name
         FROM onboard_warehouses w
         LEFT JOIN countries c  ON c.id  = w.country_id
         LEFT JOIN states    s  ON s.id  = w.state_id
         LEFT JOIN cities    ci ON ci.id = w.city_id
         ${where}
         ORDER BY w.id DESC
         LIMIT $${params.length - 1} OFFSET $${params.length}`,
      params
    );
    res.json({ success: true, data: result.rows, total, page: parseInt(page) });
  } catch (err) {
    console.error('[WarehouseOnboarding] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch warehouses' });
  }
});

// ── GET /api/onboard/warehouses/:id ──────────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT w.*,
              c.name  AS country_name,
              s.state_name,
              ci.name AS city_name
         FROM onboard_warehouses w
         LEFT JOIN countries c  ON c.id  = w.country_id
         LEFT JOIN states    s  ON s.id  = w.state_id
         LEFT JOIN cities    ci ON ci.id = w.city_id
        WHERE w.id = $1`,
      [req.params.id]
    );
    if (!result.rows.length) return res.status(404).json({ success: false, error: 'Warehouse not found' });
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[WarehouseOnboarding] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch warehouse' });
  }
});

// ── POST /api/onboard/warehouses ──────────────────────────────────────────────
router.post('/', uploadFields, async (req, res) => {
  if (!canWrite(req.user.roleId)) return res.status(403).json({ success: false, error: 'Not authorized' });
  const b = req.body;
  if (!b.name || !b.name.trim()) return res.status(400).json({ success: false, error: 'name is required' });

  const logoPath = req.files?.logo?.[0]
    ? `/uploads/warehouses/logos/${req.files.logo[0].filename}`
    : null;
  const docPaths = (req.files?.documents || []).map(f => `/uploads/warehouses/docs/${f.filename}`);

  try {
    const result = await pool.query(
      `INSERT INTO onboard_warehouses
         (name, entity_license_number, license_validity, entity_contact_person,
          email, mobile_no, gstin, pan_id,
          country_id, state_id, city_id, address, pincode,
          ffp_procurement_company, final_accepted_offer, payment_terms,
          fax_number, bank_account_number, ifsc_code, entity_customer_care_no,
          billing_address, latitude, longitude, is_plant_warehouse,
          logo, documents, account_status, created_by, entity_type_id)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21,$22,$23,$24,$25,$26,$27,$28,$29)
       RETURNING *`,
      [
        b.name.trim(),
        toStr(b.entityLicenseNumber),
        toStr(b.licenseValidity),
        toStr(b.entityContactPerson),
        toStr(b.email),
        toStr(b.mobileNo),
        toStr(b.gstin),
        toStr(b.panId),
        toInt(b.countryId),
        toInt(b.stateId),
        toInt(b.cityId),
        toStr(b.address),
        toStr(b.pincode),
        toStr(b.ffpProcurementCompany),
        toStr(b.finalAcceptedOffer),
        toStr(b.paymentTerms),
        toStr(b.faxNumber),
        toStr(b.bankAccountNumber),
        toStr(b.ifscCode),
        toStr(b.entityCustomerCareNo),
        toStr(b.billingAddress),
        toStr(b.latitude),
        toStr(b.longitude),
        toBool(b.isPlantWarehouse),
        logoPath,
        JSON.stringify(docPaths),
        toStr(b.accountStatus) || 'active',
        req.user.userId,
        3,
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[WarehouseOnboarding] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create warehouse' });
  }
});

// ── PUT /api/onboard/warehouses/:id ──────────────────────────────────────────
router.put('/:id', uploadFields, async (req, res) => {
  if (!canWrite(req.user.roleId)) return res.status(403).json({ success: false, error: 'Not authorized' });
  const b = req.body;

  // fetch existing to preserve logo/docs if not replaced
  const existing = await pool.query('SELECT logo, documents FROM onboard_warehouses WHERE id = $1', [req.params.id]);
  if (!existing.rows.length) return res.status(404).json({ success: false, error: 'Warehouse not found' });

  const logoPath = req.files?.logo?.[0]
    ? `/uploads/warehouses/logos/${req.files.logo[0].filename}`
    : existing.rows[0].logo;

  let docPaths;
  if (req.files?.documents?.length) {
    docPaths = (req.files.documents).map(f => `/uploads/warehouses/docs/${f.filename}`);
  } else {
    const raw = existing.rows[0].documents;
    docPaths = Array.isArray(raw) ? raw : (typeof raw === 'string' ? JSON.parse(raw) : []);
  }

  try {
    const result = await pool.query(
      `UPDATE onboard_warehouses SET
         name                     = COALESCE($1,  name),
         entity_license_number    = $2,
         license_validity         = $3,
         entity_contact_person    = $4,
         email                    = $5,
         mobile_no                = $6,
         gstin                    = $7,
         pan_id                   = $8,
         country_id               = $9,
         state_id                 = $10,
         city_id                  = $11,
         address                  = $12,
         pincode                  = $13,
         ffp_procurement_company  = $14,
         final_accepted_offer     = $15,
         payment_terms            = $16,
         fax_number               = $17,
         bank_account_number      = $18,
         ifsc_code                = $19,
         entity_customer_care_no  = $20,
         billing_address          = $21,
         latitude                 = $22,
         longitude                = $23,
         is_plant_warehouse       = $24,
         logo                     = $25,
         documents                = $26,
         account_status           = COALESCE($27, account_status),
         modified_by              = $28,
         updated_at               = NOW()
       WHERE id = $29
       RETURNING *`,
      [
        b.name?.trim() || null,
        toStr(b.entityLicenseNumber),
        toStr(b.licenseValidity),
        toStr(b.entityContactPerson),
        toStr(b.email),
        toStr(b.mobileNo),
        toStr(b.gstin),
        toStr(b.panId),
        toInt(b.countryId),
        toInt(b.stateId),
        toInt(b.cityId),
        toStr(b.address),
        toStr(b.pincode),
        toStr(b.ffpProcurementCompany),
        toStr(b.finalAcceptedOffer),
        toStr(b.paymentTerms),
        toStr(b.faxNumber),
        toStr(b.bankAccountNumber),
        toStr(b.ifscCode),
        toStr(b.entityCustomerCareNo),
        toStr(b.billingAddress),
        toStr(b.latitude),
        toStr(b.longitude),
        toBool(b.isPlantWarehouse),
        logoPath,
        JSON.stringify(docPaths),
        toStr(b.accountStatus),
        req.user.userId,
        req.params.id,
      ]
    );
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[WarehouseOnboarding] PUT /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update warehouse' });
  }
});

// ── DELETE /api/onboard/warehouses/:id ────────────────────────────────────────
router.delete('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) return res.status(403).json({ success: false, error: 'Not authorized' });
  try {
    const result = await pool.query('DELETE FROM onboard_warehouses WHERE id = $1 RETURNING id', [req.params.id]);
    if (!result.rows.length) return res.status(404).json({ success: false, error: 'Warehouse not found' });
    res.json({ success: true, message: 'Deleted' });
  } catch (err) {
    console.error('[WarehouseOnboarding] DELETE /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to delete warehouse' });
  }
});

module.exports = router;
