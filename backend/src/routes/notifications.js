// Notifications Endpoints
// Handles notification retrieval, marking as read, and filtering

const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');

router.use(authenticate);

// ── GET /api/notifications ────────────────────────────────────────────────────
// Get all notifications for the current user
router.get('/', async (req, res) => {
  const userId = req.user.userId;
  const { priority, type, unread_only } = req.query;

  let query = `
    SELECT id, notification_type, entity_id, title, message, priority, 
           event_type, metadata, read_at, created_at
    FROM notifications
    WHERE user_id = $1
  `;

  const params = [userId];
  const conditions = [];

  if (priority) {
    conditions.push(`priority = $${params.length + 1}`);
    params.push(priority);
  }

  if (type) {
    conditions.push(`notification_type = $${params.length + 1}`);
    params.push(type);
  }

  if (unread_only === 'true') {
    conditions.push(`read_at IS NULL`);
  }

  if (conditions.length > 0) {
    query += ' AND ' + conditions.join(' AND ');
  }

  query += ' ORDER BY created_at DESC LIMIT 50';

  try {
    const result = await pool.query(query, params);
    res.json({ success: true, data: result.rows, total: result.rows.length });
  } catch (err) {
    console.error('[Notifications] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch notifications' });
  }
});

// ── GET /api/notifications/unread-count ────────────────────────────────────────
// Get count of unread notifications
router.get('/unread-count', async (req, res) => {
  const userId = req.user.userId;

  try {
    const result = await pool.query(
      'SELECT COUNT(*) as count FROM notifications WHERE user_id = $1 AND read_at IS NULL',
      [userId]
    );
    const count = parseInt(result.rows[0].count);
    res.json({ success: true, unread_count: count });
  } catch (err) {
    console.error('[Notifications] GET /unread-count error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to get unread count' });
  }
});

// ── PUT /api/notifications/:id/read ────────────────────────────────────────────
// Mark a notification as read
router.put('/:id/read', async (req, res) => {
  const userId = req.user.userId;
  const notificationId = req.params.id;

  try {
    const result = await pool.query(
      `UPDATE notifications 
       SET read_at = NOW() 
       WHERE id = $1 AND user_id = $2 
       RETURNING id, read_at`,
      [notificationId, userId]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, error: 'Notification not found' });
    }

    res.json({ success: true, data: result.rows[0] });
  } catch (err) {
    console.error('[Notifications] PUT /:id/read error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to mark as read' });
  }
});

// ── PUT /api/notifications/mark-all-read ────────────────────────────────────────
// Mark all unread notifications as read
router.put('/mark-all-read', async (req, res) => {
  const userId = req.user.userId;

  try {
    const result = await pool.query(
      `UPDATE notifications 
       SET read_at = NOW() 
       WHERE user_id = $1 AND read_at IS NULL 
       RETURNING id`,
      [userId]
    );

    res.json({ success: true, marked_count: result.rows.length });
  } catch (err) {
    console.error('[Notifications] PUT /mark-all-read error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to mark notifications as read' });
  }
});

module.exports = router;
