const express      = require('express');
const router       = express.Router();
const pool         = require('../config/db');
const authenticate = require('../middleware/auth');
const NotificationService = require('../services/notificationService');

router.use(authenticate);

// ── GET /api/air-ticket-request ────────────────────────────────────────────────
router.get('/', async (req, res) => {
  const { status, date, employee_id } = req.query;
  const roleId = req.user.roleId;
  const userId = req.user.userId;

  let query = `
    SELECT atr.*, u.full_name as employee_name, u.employee_id as employee_code
    FROM air_ticket_requests atr
    JOIN users u ON atr.employee_id = u.id
  `;

  const conditions = [];
  const params = [];

  // Filter based on role: Admins (1,2) and Managers (6) see filtered/all, employees see own
  if (roleId !== 1 && roleId !== 2 && roleId !== 6) {
      conditions.push(`atr.employee_id = $${params.length + 1}`);
      params.push(userId);
  }

  if (status) {
    conditions.push(`atr.status = $${params.length + 1}`);
    params.push(status);
  }
  if (employee_id) {
    conditions.push(`atr.employee_id = $${params.length + 1}`);
    params.push(employee_id);
  }

  if (conditions.length > 0) {
    query += ' WHERE ' + conditions.join(' AND ');
  }

  // Prioritize urgent requests at the top (use COALESCE for backward compatibility)
  query += ' ORDER BY COALESCE(atr.is_urgent, FALSE) DESC, atr.created_at DESC';

  try {
    const result = await pool.query(query, params);
    res.json({ success: true, data: result.rows, total: result.rows.length });
  } catch (err) {
    console.error('[AirTicket] GET / error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch requests' });
  }
});

// ── GET /api/air-ticket-request/:id ───────────────────────────────────────────
router.get('/:id', async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT atr.*, u.full_name as employee_name, u.employee_id as employee_code
      FROM air_ticket_requests atr
      JOIN users u ON atr.employee_id = u.id
      WHERE atr.id = $1
    `, [req.params.id]);

    if (result.rows.length === 0) {
      return res.status(404).json({ success: false, error: 'Request not found' });
    }

    const request = result.rows[0];

    // Fetch segments
    const segments = await pool.query(
      'SELECT * FROM journey_segments WHERE request_id = $1 ORDER BY segment_order ASC',
      [request.id]
    );
    request.segments = segments.rows;

    // Fetch attachments
    const attaches = await pool.query(
      'SELECT * FROM attachments WHERE request_id = $1',
      [request.id]
    );
    request.attachments = attaches.rows;

    // Fetch logs
    const logs = await pool.query(
      `SELECT al.*, u.full_name as user_name
       FROM approvals_log al
       JOIN users u ON al.action_by = u.id
       WHERE al.request_id = $1 ORDER BY al.action_date DESC`,
      [request.id]
    );
    request.logs = logs.rows;

    res.json({ success: true, data: request });
  } catch (err) {
    console.error('[AirTicket] GET /:id error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch request' });
  }
});

// ── POST /api/air-ticket-request ──────────────────────────────────────────────
router.post('/', async (req, res) => {
  const userId = req.user.userId;
  const {
    trip_type, purpose, justification,
    preferred_airline, seat_preference, meal_preference,
    extra_baggage, hotel_required, transport_required,
    is_urgent, urgent_justification,
    segments, attachment_urls
  } = req.body;

  if (!trip_type || !purpose || !justification) {
    return res.status(400).json({ success: false, error: 'Mandatory fields are missing' });
  }

  // If urgent, urgent_justification is mandatory
  if (is_urgent && !urgent_justification) {
    return res.status(400).json({ success: false, error: 'Urgent justification is required for urgent requests' });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Try to insert with urgent fields first (if migration has run)
    let ins;
    try {
      ins = await client.query(
        `INSERT INTO air_ticket_requests
           (employee_id, trip_type, purpose, justification,
            preferred_airline, seat_preference, meal_preference,
            extra_baggage, hotel_required, transport_required,
            is_urgent, urgent_justification, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
         RETURNING id`,
        [
          userId, trip_type, purpose, justification,
          preferred_airline || null, seat_preference || null, meal_preference || null,
          extra_baggage || false, hotel_required || false, transport_required || false,
          is_urgent || false, urgent_justification || null,
          'pending_manager'
        ]
      );
    } catch (migrationErr) {
      // Fallback: insert without urgent fields (for pre-migration databases)
      if (migrationErr.message.includes('is_urgent')) {
        ins = await client.query(
          `INSERT INTO air_ticket_requests
             (employee_id, trip_type, purpose, justification,
              preferred_airline, seat_preference, meal_preference,
              extra_baggage, hotel_required, transport_required, status)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
           RETURNING id`,
          [
            userId, trip_type, purpose, justification,
            preferred_airline || null, seat_preference || null, meal_preference || null,
            extra_baggage || false, hotel_required || false, transport_required || false,
            'pending_manager'
          ]
        );
      } else {
        throw migrationErr;
      }
    }

    const requestId = ins.rows[0].id;

    // 1. Insert segments
    if (Array.isArray(segments)) {
      for (let i = 0; i < segments.length; i++) {
        const s = segments[i];
        await client.query(
          `INSERT INTO journey_segments (request_id, from_city, to_city, journey_date, time_preference, segment_order)
           VALUES ($1, $2, $3, $4, $5, $6)`,
          [requestId, s.from_city, s.to_city, s.journey_date, s.time_preference, i]
        );
      }
    }

    // 2. Insert attachments
    if (Array.isArray(attachment_urls)) {
      for (const url of attachment_urls) {
        await client.query(
          `INSERT INTO attachments (request_id, file_path) VALUES ($1, $2)`,
          [requestId, url]
        );
      }
    }

    // 3. Log action
    await client.query(
      `INSERT INTO approvals_log (request_id, action_by, action_type, remarks)
       VALUES ($1, $2, $3, $4)`,
      [requestId, userId, 'SUBMITTED', 'Request submitted by employee']
    );

    await client.query('COMMIT');
    res.status(201).json({ success: true, data: { id: requestId }, message: 'Ticket request submitted' });
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('[AirTicket] POST error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to create request' });
  } finally {
    client.release();
  }
});

// ── PUT /api/air-ticket-request/:id ───────────────────────────────────────────
router.put('/:id', async (req, res) => {
  let { 
    status, // 'pending_coo' (if urgent), 'pending_admin', 'booked', 'rejected'
    remarks,
    airline_name, pnr_number, ticket_cost
  } = req.body;

  const userId = req.user.userId;
  const roleId = req.user.roleId;

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    // Try to fetch with urgent fields first
    let current;
    try {
      current = await client.query(
        'SELECT status, is_urgent, manager_approved FROM air_ticket_requests WHERE id = $1', 
        [req.params.id]
      );
    } catch (migrationErr) {
      // Fallback: fetch without urgent fields (for pre-migration databases)
      if (migrationErr.message.includes('is_urgent')) {
        current = await client.query(
          'SELECT status FROM air_ticket_requests WHERE id = $1', 
          [req.params.id]
        );
      } else {
        throw migrationErr;
      }
    }
    
    if (current.rows.length === 0) {
        await client.query('ROLLBACK');
        return res.status(404).json({ success: false, error: 'Request not found' });
    }
    
    const { status: oldStatus, is_urgent = false, manager_approved = false } = current.rows[0];
    let updateQuery = 'UPDATE air_ticket_requests SET updated_at = NOW()';
    const params = [];
    let newStatus = status; // Track the actual status to be set

    // ── Manager Approval Flow ──────────────────────────────────────────
    if (status === 'pending_admin' && oldStatus === 'pending_manager') {
      // Manager approves: route to COO if urgent, else to Admin
      if (is_urgent) {
        // For urgent: move to COO review
        newStatus = 'pending_coo';
      }
      updateQuery += `, status = $1, manager_approved = TRUE`;
      params.push(newStatus);
    } 
    // ── COO Approval Flow ──────────────────────────────────────────────
    else if (status === 'pending_admin' && oldStatus === 'pending_coo') {
      // COO approves: move to Admin
      const cooRoleIds = [1, 2, 3]; // Super Admin, Company Admin, Director
      if (!cooRoleIds.includes(roleId)) {
        await client.query('ROLLBACK');
        return res.status(403).json({ success: false, error: 'COO approval required' });
      }
      updateQuery += `, status = $1, coo_approved = TRUE, coo_id = $2, coo_approval_date = NOW(), coo_remarks = $3`;
      params.push(status, userId, remarks || null);
    }
    else if (status === 'rejected' && oldStatus === 'pending_coo') {
      // COO rejects
      const cooRoleIds = [1, 2, 3];
      if (!cooRoleIds.includes(roleId)) {
        await client.query('ROLLBACK');
        return res.status(403).json({ success: false, error: 'COO approval required' });
      }
      updateQuery += `, status = $1, coo_approved = FALSE, coo_id = $2, coo_approval_date = NOW(), coo_remarks = $3`;
      params.push(status, userId, remarks || null);
    }
    // ── Admin Booking Flow ─────────────────────────────────────────────
    else if (status === 'booked' && (oldStatus === 'pending_admin' || oldStatus === 'pending_coo')) {
      // Admin books: check COO approval if urgent
      if (is_urgent && oldStatus === 'pending_coo') {
        // Urgent request still in COO stage - not allowed to book yet
        await client.query('ROLLBACK');
        return res.status(400).json({ success: false, error: 'Urgent request must be approved by COO first' });
      }
      if (is_urgent && !manager_approved) {
        await client.query('ROLLBACK');
        return res.status(400).json({ success: false, error: 'Manager approval required' });
      }
      
      const cost = ticket_cost ? parseFloat(ticket_cost) : null;
      updateQuery += `, status = $1, airline_name = $2, pnr_number = $3, ticket_cost = $4, admin_id = $5`;
      params.push(status, airline_name, pnr_number, cost, userId);
    } 
    // ── Rejection Flow ─────────────────────────────────────────────────
    else if (status === 'rejected' || status === 'cancelled') {
      updateQuery += `, status = $1`;
      params.push(status);
    } else {
      await client.query('ROLLBACK');
      return res.status(400).json({ success: false, error: 'Invalid status transition' });
    }

    params.push(req.params.id);
    updateQuery += ` WHERE id = $${params.length}`;

    // Try to update with all columns first, fallback to status-only update for pre-migration
    try {
      await client.query(updateQuery, params);
    } catch (updateErr) {
      if (updateErr.message.includes('manager_approved') || 
          updateErr.message.includes('coo_approved') ||
          updateErr.message.includes('coo_id') ||
          updateErr.message.includes('admin_id')) {
        // Fallback: update just the status for pre-migration database
        const fallbackQuery = `UPDATE air_ticket_requests SET updated_at = NOW(), status = $1 WHERE id = $2`;
        await client.query(fallbackQuery, [status, req.params.id]);
      } else {
        throw updateErr;
      }
    }

    // Add to log
    await client.query(
      `INSERT INTO approvals_log (request_id, action_by, action_type, remarks)
       VALUES ($1, $2, $3, $4)`,
      [req.params.id, userId, newStatus.toUpperCase(), remarks || null]
    );

    // ── Send Notifications ─────────────────────────────────────────────
    // Notify COO if this is an urgent request moving to pending_coo
    if (is_urgent && newStatus === 'pending_coo' && oldStatus === 'pending_manager') {
      try {
        const requestData = await client.query(
          `SELECT atr.trip_type, atr.purpose, atr.urgent_justification, u.full_name
           FROM air_ticket_requests atr
           JOIN users u ON atr.employee_id = u.id
           WHERE atr.id = $1`,
          [req.params.id]
        );
        
        if (requestData.rows.length > 0) {
          const req_data = requestData.rows[0];
          // Call notification service (non-blocking)
          NotificationService.notifyUrgentAirTicket(
            req.params.id,
            'pending_coo',
            {
              employeeName: req_data.full_name,
              tripType: req_data.trip_type,
              purpose: req_data.purpose,
              urgentJustification: req_data.urgent_justification || null,
            }
          ).catch(err => console.error('Notification error:', err));
        }
      } catch (notifErr) {
        // Silently fail notification if column doesn't exist yet (pre-migration)
        console.warn('Could not send notification (pre-migration?):', notifErr.message);
      }
    }
    // Notify COO/Admin if urgent request is approved
    else if (is_urgent && newStatus === 'pending_admin' && oldStatus === 'pending_coo') {
      NotificationService.notifyUrgentAirTicket(
        req.params.id,
        'coo_approved',
        { requestId: req.params.id }
      ).catch(err => console.error('Notification error:', err));
    }
    // Notify on COO rejection
    else if (is_urgent && newStatus === 'rejected' && oldStatus === 'pending_coo') {
      NotificationService.notifyUrgentAirTicket(
        req.params.id,
        'coo_rejected',
        { requestId: req.params.id, rejectionReason: remarks }
      ).catch(err => console.error('Notification error:', err));
    }

    await client.query('COMMIT');
    res.json({ success: true, message: `Request updated to ${newStatus}` });
  } catch (err) {
    await client.query('ROLLBACK');
    console.error('[AirTicket] PUT error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to update request' });
  } finally {
    client.release();
  }
});

// ── GET /api/air-ticket-request/urgent/pending-coo ─────────────────────────────
// Get urgent pending COO approvals
router.get('/urgent/pending-coo', async (req, res) => {
  const roleId = req.user.roleId;
  const cooRoleIds = [1, 2, 3]; // Super Admin, Company Admin, Director

  if (!cooRoleIds.includes(roleId)) {
    return res.status(403).json({ success: false, error: 'COO access required' });
  }

  try {
    let result;
    try {
      result = await pool.query(`
        SELECT 
          atr.*,
          u.full_name as employee_name,
          u.employee_id as employee_code,
          mgr.full_name as manager_name
        FROM air_ticket_requests atr
        JOIN users u ON atr.employee_id = u.id
        LEFT JOIN users mgr ON mgr.id = u.manager_id
        WHERE atr.status = 'pending_coo' AND COALESCE(atr.is_urgent, FALSE) = TRUE
        ORDER BY atr.created_at ASC
      `);
    } catch (colErr) {
      // Fallback: query just by status for pre-migration
      if (colErr.message.includes('is_urgent')) {
        result = await pool.query(`
          SELECT 
            atr.*,
            u.full_name as employee_name,
            u.employee_id as employee_code,
            mgr.full_name as manager_name
          FROM air_ticket_requests atr
          JOIN users u ON atr.employee_id = u.id
          LEFT JOIN users mgr ON mgr.id = u.manager_id
          WHERE atr.status = 'pending_coo'
          ORDER BY atr.created_at ASC
        `);
      } else {
        throw colErr;
      }
    }

    res.json({ success: true, data: result.rows, total: result.rows.length });
  } catch (err) {
    console.error('[AirTicket] GET /urgent/pending-coo error:', err.message);
    res.status(500).json({ success: false, error: 'Failed to fetch COO pending requests' });
  }
});

module.exports = router;
