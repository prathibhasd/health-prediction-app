// Core Sourcing Blood Banks — master list
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

const ADMIN_ROLES = [1, 2, 3];
const canWrite = (roleId) => ADMIN_ROLES.includes(roleId);

// ── GET /api/core-sourcing-blood-banks ────────────────────────────────────────
router.get('/', async (req, res) => {
  const { cityId, active } = req.query;
  try {
    const conditions = [];
    const params     = [];
    if (cityId) {
      conditions.push(`csbb.city_id = $${params.length + 1}`);
      params.push(cityId);
    }
    if (active !== undefined) {
      conditions.push(`csbb.is_active = $${params.length + 1}`);
      params.push(active === 'true');
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';
    const result = await pool.query(
      `SELECT csbb.id,
              csbb.sourcing_blood_bank_name,
              csbb.sourcing_contact_person,
              csbb.sourcing_mobile_number,
              csbb.sourcing_email,
              csbb.sourcing_address,
              csbb.sourcing_ffp_company,
              csbb.sourcing_plasma_price,
              csbb.sourcing_potential_per_month,
              csbb.sourcing_payment_terms,
              csbb.sourcing_remarks,
              csbb.sourcing_slab1_price,
              csbb.sourcing_slab2_price,
              csbb.sourcing_slab3_price,
              csbb.city_id,
              c.name AS city_name,
              csbb.is_active,
              csbb.created_at
         FROM core_sourcing_blood_banks csbb
         LEFT JOIN cities c ON c.id = csbb.city_id
         ${where}
         ORDER BY csbb.sourcing_blood_bank_name`,
      params
    );
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[CoreSourcingBB] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch core sourcing blood banks' });
  }
});

// ── GET /api/core-sourcing-blood-banks/:id ────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT csbb.*, c.name AS city_name
         FROM core_sourcing_blood_banks csbb
         LEFT JOIN cities c ON c.id = csbb.city_id
        WHERE csbb.id = $1`,
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[CoreSourcingBB] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch record' });
  }
});

// ── POST /api/core-sourcing-blood-banks ───────────────────────────────────────
router.post('/', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const {
    bloodBankName, contactPerson, mobileNumber, email, address, ffpCompany,
    plasmaPrice, potentialPerMonth, paymentTerms, remarks,
    slab1Price, slab2Price, slab3Price, cityId,
  } = req.body;
  if (!bloodBankName) {
    return res.status(400).json({ success: false, error: 'bloodBankName is required' });
  }
  try {
    const result = await pool.query(
      `INSERT INTO core_sourcing_blood_banks
         (sourcing_blood_bank_name, sourcing_contact_person, sourcing_mobile_number,
          sourcing_email, sourcing_address, sourcing_ffp_company,
          sourcing_plasma_price, sourcing_potential_per_month, sourcing_payment_terms,
          sourcing_remarks, sourcing_slab1_price, sourcing_slab2_price,
          sourcing_slab3_price, city_id)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14)
       RETURNING *`,
      [
        bloodBankName.trim(), contactPerson || null, mobileNumber || null,
        email || null, address || null, ffpCompany || null,
        plasmaPrice || 0, potentialPerMonth || 0, paymentTerms || null,
        remarks || null, slab1Price || 0, slab2Price || 0,
        slab3Price || 0, cityId || null,
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[CoreSourcingBB] POST / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create record' });
  }
});

// ── PATCH /api/core-sourcing-blood-banks/:id ──────────────────────────────────
router.patch('/:id', async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }
  const {
    bloodBankName, contactPerson, mobileNumber, email, address, ffpCompany,
    plasmaPrice, potentialPerMonth, paymentTerms, remarks,
    slab1Price, slab2Price, slab3Price, cityId, isActive,
  } = req.body;
  try {
    const result = await pool.query(
      `UPDATE core_sourcing_blood_banks SET
         sourcing_blood_bank_name    = COALESCE($1,  sourcing_blood_bank_name),
         sourcing_contact_person     = COALESCE($2,  sourcing_contact_person),
         sourcing_mobile_number      = COALESCE($3,  sourcing_mobile_number),
         sourcing_email              = COALESCE($4,  sourcing_email),
         sourcing_address            = COALESCE($5,  sourcing_address),
         sourcing_ffp_company        = COALESCE($6,  sourcing_ffp_company),
         sourcing_plasma_price       = COALESCE($7,  sourcing_plasma_price),
         sourcing_potential_per_month= COALESCE($8,  sourcing_potential_per_month),
         sourcing_payment_terms      = COALESCE($9,  sourcing_payment_terms),
         sourcing_remarks            = COALESCE($10, sourcing_remarks),
         sourcing_slab1_price        = COALESCE($11, sourcing_slab1_price),
         sourcing_slab2_price        = COALESCE($12, sourcing_slab2_price),
         sourcing_slab3_price        = COALESCE($13, sourcing_slab3_price),
         city_id                     = COALESCE($14, city_id),
         is_active                   = COALESCE($15, is_active),
         updated_at                  = NOW()
       WHERE id = $16
       RETURNING *`,
      [
        bloodBankName || null, contactPerson || null, mobileNumber || null,
        email || null, address || null, ffpCompany || null,
        plasmaPrice !== undefined ? plasmaPrice : null,
        potentialPerMonth !== undefined ? potentialPerMonth : null,
        paymentTerms || null, remarks || null,
        slab1Price !== undefined ? slab1Price : null,
        slab2Price !== undefined ? slab2Price : null,
        slab3Price !== undefined ? slab3Price : null,
        cityId || null, isActive !== undefined ? isActive : null,
        req.params.id,
      ]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'Not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[CoreSourcingBB] PATCH /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update record' });
  }
});

module.exports = router;
