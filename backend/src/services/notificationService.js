// Notification Service for Urgent Air Ticket Requests
// Handles notifications for COO approval queues

const pool = require('../config/db');

class NotificationService {
  /**
   * Send urgent air ticket notification to COO
   * @param {number} requestId - Air ticket request ID
   * @param {string} eventType - 'pending_coo' | 'coo_approved' | 'coo_rejected'
   * @param {object} options - { employeeName, tripType, purpose, urgentJustification }
   */
  static async notifyUrgentAirTicket(requestId, eventType, options = {}) {
    try {
      const cooRoleIds = [1, 2, 3]; // Super Admin, Company Admin, Director

      // Get all COO users
      const cooUsers = await pool.query(
        `SELECT id, full_name, employee_id FROM users 
         WHERE role_id = ANY($1) AND active = true`,
        [cooRoleIds]
      );

      if (cooUsers.rows.length === 0) {
        console.log('[Notification] No active COO users found for notification');
        return;
      }

      const timestamp = new Date();
      const message = this._buildMessage(eventType, options);
      const priority = 'high'; // High priority for urgent requests
      const notificationType = 'urgent_air_ticket';

      // Log notification in system (for audit trail)
      for (const cooUser of cooUsers.rows) {
        try {
          await pool.query(
            `INSERT INTO notifications (
              user_id, 
              notification_type, 
              entity_id, 
              title, 
              message, 
              priority,
              event_type,
              metadata,
              created_at
            ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
            ON CONFLICT DO NOTHING`,
            [
              cooUser.id,
              notificationType,
              requestId,
              `Urgent Air Ticket Request - ${message.title}`,
              message.body,
              priority,
              eventType,
              JSON.stringify({
                employee_name: options.employeeName,
                trip_type: options.tripType,
                purpose: options.purpose,
                urgent_justification: options.urgentJustification,
              }),
              timestamp,
            ]
          );

          console.log(`[Notification] Sent notification to COO: ${cooUser.full_name} (ID: ${cooUser.id})`);

          // TODO: FCM Push Notification Integration
          // Once FCM tokens are stored, send push notification here:
          // await this._sendFCMNotification(cooUser.id, message, priority);
        } catch (err) {
          console.error(`[Notification] Error notifying COO ${cooUser.id}:`, err.message);
        }
      }
    } catch (err) {
      console.error('[NotificationService] notifyUrgentAirTicket error:', err.message);
    }
  }

  /**
   * Build notification message based on event type
   */
  static _buildMessage(eventType, options) {
    const defaultMessages = {
      pending_coo: {
        title: 'New Urgent Request',
        body: `${options.employeeName} has submitted an urgent ${options.tripType} travel request for ${options.purpose}. Action required.`,
      },
      coo_approved: {
        title: 'Request Approved',
        body: `Urgent travel request #${options.requestId} has been approved. Forwarding to Admin for booking.`,
      },
      coo_rejected: {
        title: 'Request Rejected',
        body: `Urgent travel request #${options.requestId} has been rejected. Reason: ${options.rejectionReason || 'See details in system'}.`,
      },
    };

    return defaultMessages[eventType] || defaultMessages.pending_coo;
  }

  /**
   * Send FCM Push Notification (placeholder for future implementation)
   * Requires FCM tokens to be stored in database
   */
  static async _sendFCMNotification(userId, message, priority) {
    // Placeholder for FCM integration
    // This would:
    // 1. Fetch user's FCM tokens from database
    // 2. Use Firebase Admin SDK to send push notification
    // 3. Log delivery status
    console.log(`[FCM] Push notification queued for user ${userId} with priority: ${priority}`);
  }
}

module.exports = NotificationService;
