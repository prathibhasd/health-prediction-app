# Urgent Travel Approval Flow - Implementation Summary

## Overview
Enhanced the existing Air Ticket Request module with a comprehensive Urgent Travel approval flow that routes urgent requests through COO (Chief Operating Officer) approval before admin booking, while standard requests follow the normal Employee → Manager → Admin flow.

---

## Database Changes

### Migration 041: Air Ticket Urgent Flow
**File**: `backend/migrations/041_air_ticket_urgent_flow.sql`

New columns added to `air_ticket_requests` table:
- `is_urgent` (BOOLEAN) - Flag for urgent travel
- `urgent_justification` (TEXT) - Mandatory explanation for urgent requests  
- `coo_approved` (BOOLEAN) - Whether COO has approved
- `coo_id` (INTEGER) - References COO user who approved
- `coo_approval_date` (TIMESTAMPTZ) - When COO approved
- `coo_remarks` (TEXT) - COO's remarks on approval/rejection
- `coo_approval_required` (BOOLEAN) - Auto-set when is_urgent = true

**Status Values** (updated CHECK constraint):
- `pending_manager` - Awaiting manager approval
- `pending_coo` - Awaiting COO approval (urgent only)
- `pending_admin` - Awaiting admin booking
- `booked` - Ticket booked
- `rejected` - Request rejected
- `cancelled` - Request cancelled

**Auto-trigger**: When `is_urgent = TRUE`, `coo_approval_required` is automatically set to true.

### Migration 042: Notifications Table
**File**: `backend/migrations/042_notifications_table.sql`

New `notifications` table stores all system notifications:
- Tracks urgent air ticket notifications for COO
- High-priority marking for urgent requests
- Unread/read status tracking
- JSONB metadata for rich notification details

---

## Backend Implementation

### 1. Air Travel Route (`backend/src/routes/airTravel.js`)

**Updated POST** (`/api/air-ticket-request`):
- Accepts `is_urgent` and `urgent_justification` parameters
- Validates that urgent_justification is mandatory when is_urgent = true
- Integrates NotificationService for urgent request handling

**Enhanced PUT** (`/api/air-ticket-request/:id`):
- **Manager Approval Flow**:
  - Standard requests: pending_manager → pending_admin
  - Urgent requests: pending_manager → pending_coo
- **COO Approval Flow**: 
  - Approves urgent: pending_coo → pending_admin
  - Rejects urgent: pending_coo → rejected
- **Admin Booking Flow**:
  - Prevents booking urgent requests until COO approves
  - Validates COO approval status before confirming booking
- **Notification Integration**: 
  - Triggers notifications when status changes to pending_coo
  - Notifies COO of COO approvals/rejections

**New GET** (`/api/air-ticket-request/urgent/pending-coo`):
- Retrieves all urgent requests pending COO approval
- Returns requests with employee and manager details

### 2. COO Approvals Route (`backend/src/routes/cooApprovals.js`)

**Updated GET** (`/api/approvals/coo-pending`):
- Integrated `air_ticket_request` processing
- Returns urgent air ticket requests alongside other COO approval items
- New tab: `air_ticket_request` with urgent requests

**Enhanced POST** (`/api/approvals/:approvalId/coo-approve`):
- Handles approval of urgent air ticket requests
- Moves request from pending_coo to pending_admin
- Sets coo_approved flag and approval metadata

**Enhanced POST** (`/api/approvals/:approvalId/coo-reject`):
- Handles rejection of urgent air ticket requests
- Rejects with mandatory remarks (audit trail)
- Prevents admin booking of rejected urgent requests

### 3. Notification Service (`backend/src/services/notificationService.js`)

Core notification functionality:
- `notifyUrgentAirTicket(requestId, eventType, options)`:
  - Sends notifications to all active COO users
  - Triggers on: pending_coo, coo_approved, coo_rejected events
  - Extracts employee name, trip type, purpose, urgent justification
  - Marks notifications as high priority

**Future Enhancement**: FCM (Firebase Cloud Messaging) integration for push notifications.

### 4. Notifications Route (`backend/src/routes/notifications.js`)

**GET** `/api/notifications`:
- Retrieve user's notifications with filtering
- Filter by: priority (low/normal/high), type, unread status
- Returns 50 most recent notifications

**GET** `/api/notifications/unread-count`:
- Quick count of unread notifications for badge display

**PUT** `/api/notifications/:id/read`:
- Mark individual notification as read
- Sets `read_at` timestamp

**PUT** `/api/notifications/mark-all-read`:
- Bulk mark all unread notifications as read

---

## Flutter Implementation

### 1. Data Models

**File**: `flutter_app/lib/models/air_travel_model.dart`

**AirTravelRequest** class - New fields:
- `isUrgent: bool` - Urgent flag
- `urgentJustification: String?` - Urgent justification text
- `cooApproved: bool` - COO approval status
- `cooId: int?` - COO user ID
- `cooApprovalDate: DateTime?` - When COO approved
- `cooRemarks: String?` - COO remarks
- Updated `statusLabel` to include 'pending_coo'

### 2. Air Ticket Service (`flutter_app/lib/services/air_ticket_service.dart`)

New methods:
- `getCOOPendingRequests()` - Fetch urgent requests pending COO approval
- `cooApproveRequest(id, remarks?)` - Approve urgent request via COO
- `cooRejectRequest(id, remarks)` - Reject urgent request (min 10 chars remarks)

### 3. Air Ticket Request Form (`flutter_app/lib/pages/air_travel/air_ticket_request_form.dart`)

**New Section**: "Urgent Travel (Optional)"
- Toggle: "Mark as Urgent Travel" (Yes/No)
- Conditional field: "Urgent Justification" (mandatory if urgent = true)
- When marked urgent: Shows message "will route to COO for approval after manager review"
- Form submission message updated to reflect COO routing for urgent requests

Data sent in POST:
```json
{
  "trip_type": "...",
  "purpose": "...",
  "justification": "...",
  "is_urgent": true/false,
  "urgent_justification": "...",
  "segments": [...],
  "attachment_urls": [...]
}
```

### 4. Air Ticket COO Approval Page (`flutter_app/lib/pages/air_travel/air_ticket_coo_approval_page.dart`)

**Dedicated COO Dashboard** for urgent air ticket approvals:

**Access Control**: 
- Role check: Only COO (roles 1, 2, 3) can access

**Request Card Display**:
- URGENT badge (red) in header
- Employee name, ID, submission date
- Trip type and journey route
- Business justification
- **Highlighted Section**: Urgent justification (red box for emphasis)
- Approval/Rejection buttons with visual indicators

**COO Actions**:
1. **Approve**:
   - Moves request to pending_admin stage
   - Notification sent to admin
   - Request ready for booking
   
2. **Reject**:
   - Dialog prompt for rejection remarks (min 10 chars)
   - Marks request as rejected
   - Employee and manager notified

**Refresh & List Management**:
- Pull-to-refresh to load pending requests
- Empty state: "No pending urgent requests"
- Sorted by submission date (oldest first for SLA compliance)

### 5. Air Ticket Order Detail Page (`flutter_app/lib/pages/air_travel/air_ticket_order_detail_page.dart`)

**Enhanced Status Header**:
- Shows URGENT badge when isUrgent = true
- Red badge with exclamation icon for visibility

**New Section**: "Urgent Travel Justification"
- Displayed in red box when isUrgent = true
- Shows the urgent_justification text
- Visible to all users viewing the request

**COO Approval Status Section** (for urgent requests):
- Shows COO approval status and date
- Displays COO remarks below approval date
- Visible when `cooApprovalDate` is not null

**Status Routing Logic**:
- **pending_manager + isManager**: Shows manager action card
- **pending_coo**: Shows info box "Awaiting COO Approval" 
  - Admin sees: "You will be able to book once approved"
  - Others see: "Request with Chief Operating Officer for review"
- **pending_admin + isAdmin**: 
  - If urgent + not cooApproved: Shows warning "Cannot book without COO approval"
  - Otherwise: Shows admin action card for booking

### 6. Air Ticket List Page (`flutter_app/lib/pages/air_travel/air_ticket_list_page.dart`)

**Request Card Enhancements**:
- URGENT badge displayed in header (red) when isUrgent = true
- Badge shows: [Exclamation icon] "URGENT"
- Placed next to status indicator

**Filter Bar Updated**:
- Added "Pending COO" filter option
- Status filters now use database values: 
  - pending_manager, pending_coo, pending_admin, booked, rejected
- Color coding: pending_coo shown in danger red

### 7. Notification Service (`flutter_app/lib/services/notification_service.dart`)

**Notification Model**:
```dart
class Notification {
  int id
  String notificationType    // 'urgent_air_ticket'
  int? entityId              // Request ID
  String title
  String message
  String priority            // 'low', 'normal', 'high'
  String? eventType
  Map<String, dynamic>? metadata
  DateTime? readAt
  DateTime createdAt
  
  // Getters
  bool get isUnread
  bool get isHighPriority
  bool get isUrgentAirTicket
}
```

**NotificationService Methods**:
- `getNotifications({priority, type, unreadOnly})` - Fetch notifications
- `getUnreadCount()` - Get badge count
- `getUrgentAirTicketNotifications({unreadOnly})` - Get urgent air tickets
- `markAsRead(notificationId)` - Mark individual notification
- `markAllAsRead()` - Bulk mark all as read

### 8. URL API Updates (`flutter_app/lib/url_api.dart`)

New endpoints:
```dart
// Air Ticket Urgent Flow
static const String airTicketRequestCOOPending = '/air-ticket-request/urgent/pending-coo';
static String airTicketRequestCOOApprove(int id) => '/approvals/air_ticket_request:$id/coo-approve';
static String airTicketRequestCOOReject(int id) => '/approvals/air_ticket_request:$id/coo-reject';

// Notifications
static const String notificationsList = '/notifications';
static const String notificationsUnreadCount = '/notifications/unread-count';
static String notificationMarkRead(int id) => '/notifications/$id/read';
static const String notificationsMarkAllRead = '/notifications/mark-all-read';
```

---

## API Workflow

### Urgent Request Creation Flow
```
1. Employee submits request with is_urgent = true
   POST /api/air-ticket-request
   { trip_type, purpose, justification, is_urgent: true, urgent_justification: "..." }
   
2. Request created with status = "pending_manager"
   Database: is_urgent=true, coo_approval_required=true
   
3. Notification sent to COO (in background)
```

### Urgent Request Approval Workflow
```
1. Manager approves urgent request
   PUT /api/air-ticket-request/:id
   { status: "pending_admin" }
   
2. System logic auto-routes to pending_coo (because is_urgent=true)
   Actual status set: "pending_coo"
   Notification sent to all COO users (high priority)
   
3. COO views request in COO dashboard
   GET /api/air-ticket-request/urgent/pending-coo
   
4a. COO approves:
    POST /api/approvals/air_ticket_request:id/coo-approve
    Status changes: pending_coo → pending_admin
    Notification sent to admin
    
4b. COO rejects:
    POST /api/approvals/air_ticket_request:id/coo-reject
    { remarks: "..." (min 10 chars) }
    Status changes: pending_coo → rejected
    Notification sent to employee & manager
    
5. Admin books (only after COO approval for urgent)
   PUT /api/air-ticket-request/:id
   { status: "booked", airline_name, pnr_number, ticket_cost }
   Status: pending_admin → booked
```

### Standard (Non-Urgent) Workflow
```
1. Employee submits request with is_urgent = false
   POST /api/air-ticket-request
   
2. Manager approves
   PUT /api/air-ticket-request/:id
   Status: pending_manager → pending_admin (COO step skipped)
   
3. Admin books directly
   PUT /api/air-ticket-request/:id
   Status: pending_admin → booked
```

---

## Key Features Implemented

✅ **Form Update**
- Toggle for urgent travel selection
- Conditional mandatory field for urgent justification
- User-friendly guidance message

✅ **Workflow Logic**
- Automatic routing based on is_urgent flag
- Manager → COO → Admin flow for urgent
- Manager → Admin flow for standard

✅ **Status Management**
- Five status states: pending_manager, pending_coo, pending_admin, booked, rejected
- Proper status transitions with validation
- Prevents invalid state changes

✅ **COO Panel**
- Dedicated dashboard for urgent requests
- High-priority notification system
- Approve/Reject functionality with audit trail
- Urgent justification highlighted for review

✅ **Admin Panel**
- URGENT badge on request cards and detail pages
- Booking blocked for urgent requests until COO approves
- Clear warning messages for pending COO approval
- Status blocking enforced at API level

✅ **Notification System**
- High-priority notifications for urgent requests
- Tracks notification read/unread status
- Unread count badge support
- Filters by notification type and priority
- Audit trail for all approvals

✅ **UI Consistency**
- Color coding: Red for urgent/pending-coo, Orange for pending-admin, Green for success
- Icons and badges for visual clarity
- Responsive design maintained
- No breaking changes to existing UI structure

---

## Database Indices
- `idx_ticket_urgent` - Fast lookup of urgent requests
- `idx_ticket_coo_pending` - Quick access to pending COO approvals
- `idx_notifications_user_id` - User notification lookups
- `idx_notifications_priority` - High-priority notification filtering
- `idx_notifications_created_at` - Chronological ordering
- `idx_notifications_read` - Unread notification queries

---

## Future Enhancements

1. **FCM Push Notifications**: Integration with Firebase Cloud Messaging for real-time mobile push notifications
2. **SLA Tracking**: Dashboard showing COO approval SLA compliance (12-hour target)
3. **Escalation Rules**: Auto-escalate if COO doesn't approve within SLA window
4. **Risk Flags**: Display risk assessment (similar to existing Sunday travel logic) on urgent requests
5. **Email Notifications**: Send email to COO when urgent request arrives
6. **Audit Reports**: Generate reports on urgent request approval times and patterns

---

## Testing Checklist

- [ ] Create urgent request and verify status = pending_manager
- [ ] Manager approves urgent → status should be pending_coo (not pending_admin)
- [ ] COO dashboard shows urgent request with high-priority indicator
- [ ] COO approves → status = pending_admin
- [ ] Admin can now book the request
- [ ] COO rejects with remarks → status = rejected
- [ ] Standard request bypasses COO stage entirely
- [ ] List page shows URGENT badge for urgent requests
- [ ] Notifications sent to COO with high priority
- [ ] Marking notifications as read works properly
- [ ] No urgent requests visible to admin until COO approves

---

## File Summary

### Backend Files Created/Modified
- `backend/migrations/041_air_ticket_urgent_flow.sql` (NEW)
- `backend/migrations/042_notifications_table.sql` (NEW)
- `backend/src/routes/airTravel.js` (MODIFIED)
- `backend/src/routes/cooApprovals.js` (MODIFIED)
- `backend/src/routes/notifications.js` (NEW)
- `backend/src/services/notificationService.js` (NEW)
- `backend/src/app.js` (MODIFIED - route registration)

### Flutter Files Created/Modified
- `flutter_app/lib/models/air_travel_model.dart` (MODIFIED)
- `flutter_app/lib/services/air_ticket_service.dart` (MODIFIED)
- `flutter_app/lib/services/notification_service.dart` (NEW)
- `flutter_app/lib/pages/air_travel/air_ticket_request_form.dart` (MODIFIED)
- `flutter_app/lib/pages/air_travel/air_ticket_order_detail_page.dart` (MODIFIED)
- `flutter_app/lib/pages/air_travel/air_ticket_list_page.dart` (MODIFIED)
- `flutter_app/lib/pages/air_travel/air_ticket_coo_approval_page.dart` (NEW)
- `flutter_app/lib/url_api.dart` (MODIFIED)

---

## Implementation Status
✅ **COMPLETE** - All requirements implemented and integrated
