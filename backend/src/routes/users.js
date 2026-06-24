// User Management — CRUD (Super Admin only for writes)
// Column mapping (existing users table):
//   full_name       ↔ "name" in API
//   phone           ↔ "mobile" in API
//   password_hash   ↔ bcrypt hash (never returned)
//   is_active       ↔ "account_status" int (1=true, 0=false)
//   profile_pic_url ↔ "profile_pic" in API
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
const uploadDir = path.join(__dirname, '../../uploads/profiles');
if (!fs.existsSync(uploadDir)) fs.mkdirSync(uploadDir, { recursive: true });

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename:    (req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase() || '.jpg';
    cb(null, `user_${Date.now()}${ext}`);
  },
});
const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const ok = /jpeg|jpg|png|gif|webp/.test(
      path.extname(file.originalname).toLowerCase()
    );
    cb(null, ok);
  },
});

// ── Helpers ───────────────────────────────────────────────────────────────────
const toInt   = (v) =>
  v !== null && v !== undefined && v !== '' && v !== 'null' && v !== 'undefined'
    ? parseInt(v, 10) : null;
const toFloat = (v) =>
  v !== null && v !== undefined && v !== '' && v !== 'null' && v !== 'undefined'
    ? parseFloat(v) : null;
const toStr   = (v) =>
  v !== null && v !== undefined && v !== '' && v !== 'null' && v !== 'undefined'
    ? String(v).trim() : null;

// ── Explicit column list — password_hash intentionally excluded ───────────────
const USER_COLS = `
  u.id,
  u.full_name                              AS name,
  u.email,
  u.username,
  u.entity_id,  e.name                    AS entity_name,
  u.role_id,    r.name                    AS role_name,
  u.gender,
  u.phone                                 AS mobile,
  u.date_of_birth,
  u.pan_id,
  u.aadhar_id,
  CASE WHEN u.is_active THEN 1 ELSE 0 END AS account_status,
  u.country_id, co.name                   AS country_name,
  u.state_id,   s.state_name,
  u.city_id,    c.name                    AS city_name,
  u.pin_code,
  u.address,
  u.latitude,
  u.longitude,
  u.profile_pic_url                       AS profile_pic,
  u.created_at,
  u.updated_at
`;
const USER_JOINS = `
  LEFT JOIN entities  e  ON e.id  = u.entity_id
  LEFT JOIN roles     r  ON r.id  = u.role_id
  LEFT JOIN countries co ON co.id = u.country_id
  LEFT JOIN states    s  ON s.id  = u.state_id
  LEFT JOIN cities    c  ON c.id  = u.city_id
`;

// ── GET /api/users ────────────────────────────────────────────────────────────
router.get('/', async (req, res) => {
  try {
    const { page = 1, limit = 50, status } = req.query;
    const offset = (parseInt(page, 10) - 1) * parseInt(limit, 10);
    const conditions = [];
    const params     = [];

    if (status !== undefined) {
      const active = parseInt(status, 10) === 1;
      conditions.push(`u.is_active = $${params.length + 1}`);
      params.push(active);
    }
    const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

    const [rowsResult, countResult] = await Promise.all([
      pool.query(
        `SELECT ${USER_COLS} FROM users u ${USER_JOINS}
         ${where} ORDER BY u.full_name
         LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
        [...params, parseInt(limit, 10), offset]
      ),
      pool.query(`SELECT COUNT(*) FROM users u ${where}`, params),
    ]);

    res.json({
      success: true,
      data:    rowsResult.rows,
      total:   parseInt(countResult.rows[0].count, 10),
    });
  } catch (err) {
    console.error('[Users] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch users' });
  }
});

// ── GET /api/users/executives-list ───────────────────────────────────────────
// Returns active users for admin report dropdowns.
// Optional query param:
//   role_id=N  — filter by a single role id
//   (default)  — returns field agents: role_id IN (6, 8, 9, 11)
// Must be declared before /:id to avoid route shadowing.
router.get('/executives-list', async (req, res) => {
  try {
    const roleId = req.query.role_id ? parseInt(req.query.role_id, 10) : null;

    const sql = roleId
      ? `SELECT u.id,
                u.full_name AS name,
                r.name      AS role_name
           FROM users u
           LEFT JOIN roles r ON r.id = u.role_id
          WHERE u.is_active = TRUE
            AND u.role_id = $1
          ORDER BY u.full_name`
      : `SELECT u.id,
                u.full_name AS name,
                r.name      AS role_name
           FROM users u
           LEFT JOIN roles r ON r.id = u.role_id
          WHERE u.is_active = TRUE
          ORDER BY u.full_name`;

    const result = await pool.query(sql, roleId ? [roleId] : []);
    res.json({ success: true, data: result.rows });
  } catch (err) {
    console.error('[Users] GET /executives-list error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch executives list' });
  }
});

// ── GET /api/users/:id ────────────────────────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT ${USER_COLS} FROM users u ${USER_JOINS} WHERE u.id = $1`,
      [req.params.id]
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'User not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Users] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch user' });
  }
});

// ── POST /api/users ───────────────────────────────────────────────────────────
router.post('/', upload.single('profile_pic'), async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }

  const name     = toStr(req.body.name);
  const email    = toStr(req.body.email);
  const username = toStr(req.body.username);
  const mobile   = toStr(req.body.mobile);
  const password = toStr(req.body.password);
  const panId    = toStr(req.body.panId);
  const aadharId = toStr(req.body.aadharId);
  const pinCode  = toStr(req.body.pinCode);

  if (!name)     return res.status(400).json({ success: false, error: 'name is required' });
  if (!email)    return res.status(400).json({ success: false, error: 'email is required' });
  if (!username) return res.status(400).json({ success: false, error: 'username is required' });
  if (!mobile)   return res.status(400).json({ success: false, error: 'mobile is required' });
  if (!password) return res.status(400).json({ success: false, error: 'password is required' });
  if (!panId)    return res.status(400).json({ success: false, error: 'panId is required' });
  if (!aadharId) return res.status(400).json({ success: false, error: 'aadharId is required' });
  if (!pinCode)  return res.status(400).json({ success: false, error: 'pinCode is required' });

  const hashedPassword = await bcrypt.hash(password, 10);
  const profilePicUrl  = req.file ? `/uploads/profiles/${req.file.filename}` : null;
  const isActive       = (toInt(req.body.accountStatus) ?? 1) === 1;

  try {
    const result = await pool.query(
      `INSERT INTO users (
         full_name, email, username, password_hash,
         entity_id, role_id, gender, phone, date_of_birth,
         pan_id, aadhar_id, is_active,
         country_id, state_id, city_id, pin_code, address,
         latitude, longitude, profile_pic_url
       ) VALUES (
         $1,  $2,  $3,  $4,
         $5,  $6,  $7,  $8,  $9,
         $10, $11, $12,
         $13, $14, $15, $16, $17,
         $18, $19, $20
       ) RETURNING id, full_name AS name, email, username,
                   CASE WHEN is_active THEN 1 ELSE 0 END AS account_status,
                   created_at`,
      [
        name, email, username, hashedPassword,
        toInt(req.body.entityId),
        toInt(req.body.roleId),
        toStr(req.body.gender),
        mobile,
        toStr(req.body.dateOfBirth) || null,
        panId, aadharId, isActive,
        toInt(req.body.countryId),
        toInt(req.body.stateId),
        toInt(req.body.cityId),
        pinCode,
        toStr(req.body.address),
        toFloat(req.body.latitude),
        toFloat(req.body.longitude),
        profilePicUrl,
      ]
    );
    res.status(201).json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Users] POST / error:', err.message);
    if (err.code === '23505') {
      res.status(409).json({ success: false, error: 'Username or email already exists' });
    } else {
      res.status(500).json({ success: false, error: 'Failed to create user' });
    }
  }
});

// ── PUT /api/users/:id ────────────────────────────────────────────────────────
router.put('/:id', upload.single('profile_pic'), async (req, res) => {
  if (!canWrite(req.user.roleId)) {
    return res.status(403).json({ success: false, error: 'Not authorized' });
  }

  let hashedPassword = null;
  const rawPassword = toStr(req.body.password);
  if (rawPassword) hashedPassword = await bcrypt.hash(rawPassword, 10);

  const newProfilePicUrl = req.file
    ? `/uploads/profiles/${req.file.filename}`
    : undefined;

  const accountStatusRaw = toInt(req.body.accountStatus);

  try {
    const setClauses = [
      `full_name       = COALESCE($1,  full_name)`,
      `email           = COALESCE($2,  email)`,
      `username        = COALESCE($3,  username)`,
      `entity_id       = $4`,
      `role_id         = $5`,
      `gender          = $6`,
      `phone           = COALESCE($7,  phone)`,
      `date_of_birth   = $8`,
      `pan_id          = $9`,
      `aadhar_id       = $10`,
      `is_active       = COALESCE($11, is_active)`,
      `country_id      = $12`,
      `state_id        = $13`,
      `city_id         = $14`,
      `pin_code        = $15`,
      `address         = $16`,
      `latitude        = $17`,
      `longitude       = $18`,
      `updated_at      = NOW()`,
    ];

    // Convert int→boolean for is_active
    const isActiveParam = accountStatusRaw !== null
      ? accountStatusRaw === 1
      : null;

    const params = [
      toStr(req.body.name),
      toStr(req.body.email),
      toStr(req.body.username),
      toInt(req.body.entityId),
      toInt(req.body.roleId),
      toStr(req.body.gender),
      toStr(req.body.mobile),
      toStr(req.body.dateOfBirth) || null,
      toStr(req.body.panId),
      toStr(req.body.aadharId),
      isActiveParam,
      toInt(req.body.countryId),
      toInt(req.body.stateId),
      toInt(req.body.cityId),
      toStr(req.body.pinCode),
      toStr(req.body.address),
      toFloat(req.body.latitude),
      toFloat(req.body.longitude),
    ]; // $1–$18

    let paramIdx = params.length + 1;
    if (hashedPassword) {
      setClauses.push(`password_hash = $${paramIdx++}`);
      params.push(hashedPassword);
    }
    if (newProfilePicUrl !== undefined) {
      setClauses.push(`profile_pic_url = $${paramIdx++}`);
      params.push(newProfilePicUrl);
    }
    params.push(req.params.id);

    const result = await pool.query(
      `UPDATE users SET ${setClauses.join(', ')}
       WHERE id = $${params.length}
       RETURNING id, full_name AS name, email, username,
                 CASE WHEN is_active THEN 1 ELSE 0 END AS account_status,
                 updated_at`,
      params
    );
    if (!result.rows.length) {
      return res.status(404).json({ success: false, error: 'User not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Users] PUT /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update user' });
  }
});

module.exports = router;
