// Phase 9 — Profile & Polish
const express = require('express');
const router  = express.Router();
const pool    = require('../config/db');

// authenticate is applied via app.use in app.js — req.user.userId available here

// ── GET /api/profile ──────────────────────────────────────────────────────────
// Returns current user's full profile.
router.get('/', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT
         id, full_name, display_name, username, email, phone,
         avatar_url, cover_url, bio, city, country,
         date_of_birth, timezone, language,
         role_id, role_name, company_id,
         employee_id, department,
         social_instagram, social_facebook,
         social_twitter, social_linkedin,
         created_at, profile_updated_at
       FROM users
       WHERE id = $1`,
      [req.user.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, error: 'User not found' });
    }
    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('GET /profile error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ── PUT /api/profile ──────────────────────────────────────────────────────────
// Updates editable profile fields.
router.put('/', async (req, res) => {
  const {
    displayName, phone, bio, city, country,
    dateOfBirth, timezone, language,
    socialInstagram, socialFacebook, socialTwitter, socialLinkedin,
  } = req.body;

  // Validate required
  if (displayName !== undefined && displayName.trim() === '') {
    return res.status(400).json({ success: false, error: 'Display name cannot be empty' });
  }

  // Validate phone format if provided
  if (phone && !/^[+\d\s\-().]{0,20}$/.test(phone)) {
    return res.status(400).json({ success: false, error: 'Invalid phone format' });
  }

  try {
    const result = await pool.query(
      `UPDATE users SET
         display_name       = COALESCE($1,  display_name),
         phone              = COALESCE($2,  phone),
         bio                = COALESCE($3,  bio),
         city               = COALESCE($4,  city),
         country            = COALESCE($5,  country),
         date_of_birth      = COALESCE($6,  date_of_birth),
         timezone           = COALESCE($7,  timezone),
         language           = COALESCE($8,  language),
         social_instagram   = COALESCE($9,  social_instagram),
         social_facebook    = COALESCE($10, social_facebook),
         social_twitter     = COALESCE($11, social_twitter),
         social_linkedin    = COALESCE($12, social_linkedin),
         profile_updated_at = NOW()
       WHERE id = $13
       RETURNING
         id, full_name, display_name, username, email, phone,
         avatar_url, cover_url, bio, city, country,
         date_of_birth, timezone, language,
         role_id, role_name,
         social_instagram, social_facebook,
         social_twitter, social_linkedin,
         created_at, profile_updated_at`,
      [
        displayName ?? null,
        phone       ?? null,
        bio         ?? null,
        city        ?? null,
        country     ?? null,
        dateOfBirth ?? null,
        timezone    ?? null,
        language    ?? null,
        socialInstagram ?? null,
        socialFacebook  ?? null,
        socialTwitter   ?? null,
        socialLinkedin  ?? null,
        req.user.userId,
      ]
    );
    res.json({
      success: true,
      data:    result.rows[0],
      message: 'Profile updated',
    });
  } catch (err) {
    console.error('PUT /profile error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ── POST /api/profile/avatar ──────────────────────────────────────────────────
// Updates avatar_url (URL-based; file upload handled client-side to cloud storage).
router.post('/avatar', async (req, res) => {
  const { avatarUrl } = req.body;
  if (!avatarUrl || typeof avatarUrl !== 'string') {
    return res.status(400).json({ success: false, error: 'avatarUrl is required' });
  }
  try {
    await pool.query(
      `UPDATE users SET avatar_url = $1, profile_updated_at = NOW() WHERE id = $2`,
      [avatarUrl.trim(), req.user.userId]
    );
    res.json({ success: true, data: { avatarUrl: avatarUrl.trim() }, message: 'Avatar updated' });
  } catch (err) {
    console.error('POST /profile/avatar error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ── POST /api/profile/cover ───────────────────────────────────────────────────
// Updates cover_url.
router.post('/cover', async (req, res) => {
  const { coverUrl } = req.body;
  if (!coverUrl || typeof coverUrl !== 'string') {
    return res.status(400).json({ success: false, error: 'coverUrl is required' });
  }
  try {
    await pool.query(
      `UPDATE users SET cover_url = $1, profile_updated_at = NOW() WHERE id = $2`,
      [coverUrl.trim(), req.user.userId]
    );
    res.json({ success: true, data: { coverUrl: coverUrl.trim() }, message: 'Cover updated' });
  } catch (err) {
    console.error('POST /profile/cover error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ── GET /api/profile/stats ────────────────────────────────────────────────────
// Returns aggregated activity counts for the current user.
router.get('/stats', async (req, res) => {
  const userId = req.user.userId;
  try {
    const [tourRes, dcrRes, expRes] = await Promise.all([
      pool.query(
        'SELECT COUNT(*) FROM tour_plans WHERE user_id = $1',
        [userId]
      ),
      pool.query(
        'SELECT COUNT(*) FROM dcr_submissions WHERE agent_id = $1',
        [userId]
      ),
      pool.query(
        `SELECT COUNT(*) AS count,
                COALESCE(SUM(total_amount), 0) AS total_amount
         FROM expenses WHERE user_id = $1`,
        [userId]
      ),
    ]);

    res.json({
      success: true,
      data: {
        toursCount:    parseInt(tourRes.rows[0].count),
        dcrsCount:     parseInt(dcrRes.rows[0].count),
        expensesCount: parseInt(expRes.rows[0].count),
        expensesTotal: parseFloat(expRes.rows[0].total_amount),
      },
    });
  } catch (err) {
    console.error('GET /profile/stats error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

// ── GET /api/profile/app-version ─────────────────────────────────────────────
// Returns current app version for a given platform.
// Query: ?platform=ios|android|web
router.get('/app-version', async (req, res) => {
  const { platform, current } = req.query;

  if (!platform || !['ios', 'android', 'web'].includes(platform)) {
    return res.status(400).json({
      success: false,
      error: 'platform must be one of: ios, android, web',
    });
  }

  try {
    const result = await pool.query(
      `SELECT version, release_notes, force_update, min_version
       FROM app_versions
       WHERE platform = $1 AND is_current = true
       LIMIT 1`,
      [platform]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, error: 'No version record found' });
    }

    const row      = result.rows[0];
    const isLatest = !current || current === row.version;

    res.json({
      success: true,
      data: {
        version:      row.version,
        isLatest,
        releaseNotes: row.release_notes,
        forceUpdate:  row.force_update,
        minVersion:   row.min_version,
      },
    });
  } catch (err) {
    console.error('GET /profile/app-version error:', err);
    res.status(500).json({ success: false, error: 'Server error' });
  }
});

module.exports = router;
