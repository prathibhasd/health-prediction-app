# Sunday Travel Restriction Feature - Implementation Summary

## Overview
Outstation travel on Sundays now requires special approval from Head PS and COO. The system blocks direct submission on Sundays and requires users to request exception approval.

## Components Implemented

### 1. Database Schema (Migration 044)
**Tables & Columns Added:**
- `tour_plans` table:
  - `is_sunday_travel` (BOOLEAN) - Auto-flagged if plan_date is Sunday
  - `approval_status` (VARCHAR) - PENDING / APPROVED / REJECTED
  - `approved_by_head_ps` (BOOLEAN) - Head PS approval flag
  - `approved_by_coo` (BOOLEAN) - COO approval flag
  - `exception_request_date` (TIMESTAMP) - When approval was requested
  - `head_ps_approval_date` (TIMESTAMP) - When Head PS approved
  - `coo_approval_date` (TIMESTAMP) - When COO approved
  - `approval_remarks` (TEXT) - Approval notes

- `sunday_travel_approvals` (NEW TABLE)
  - Audit log for all Sunday travel approval actions
  - Tracks approval_type (HEAD_PS, COO, REJECTION)
  - Stores remarks and approver information

**Triggers:**
- `set_sunday_travel_flag()` - Automatically detects Sundays and sets is_sunday_travel flag

### 2. Backend API Endpoints

#### `POST /api/tour-plans/:id/request-sunday-approval`
- Requests exception approval for Sunday travel
- Sets approval_status = PENDING
- Records exception_request_date

#### `POST /api/tour-plans/:id/approve-sunday-head-ps`
- Head PS (role 18) approves Sunday travel
- Sets approved_by_head_ps = TRUE
- Records head_ps_approval_date
- Creates audit log entry

#### `POST /api/tour-plans/:id/approve-sunday-coo`
- COO (role 19) approves Sunday travel
- Requires Head PS approval first
- Sets approved_by_coo = TRUE and approval_status = APPROVED
- Records coo_approval_date
- Creates audit log entry

#### `POST /api/tour-plans/:id/reject-sunday-approval`
- Head PS or COO can reject Sunday travel
- Sets approval_status = REJECTED
- Records rejection in audit log

### 3. Frontend UI Changes (AddTourPlanView)

#### Sunday Detection
```dart
bool _isSundayDate(DateTime date) {
  return date.weekday == DateTime.sunday; // 7 = Sunday
}
```

#### Form Behavior
- When user selects a Sunday date:
  - **Warning Message** displayed: "Sunday Travel Requires Approval"
  - **Normal Save button** is hidden
  - **Request Exception button** is shown in ORANGE (warning color)
  - Shows current approval status badge:
    - ⏳ Pending Approval (AMBER)
    - ✓ Approved (GREEN)
    - ✗ Rejected (RED)

#### User Flow
1. User selects Sunday date → Warning displayed
2. User fills form details
3. Clicks "Request Exception Approval"
4. Plan is saved with approval status = PENDING
5. Notification shows: "Plan saved. Awaiting approval from Head PS and COO."
6. Head PS receives notification to review
7. After Head PS approval → COO reviews
8. Once both approve → approval_status = APPROVED
9. Agent can then manage the plan

### 4. Helper Functions

**Backend (`tourPlans.js`):**
```javascript
function isSunday(dateStr) {
  const date = new Date(dateStr);
  return date.getDay() === 0; // 0 = Sunday
}
```

**Frontend (Flutter):**
```dart
bool _isSundayDate(DateTime date) {
  return date.weekday == DateTime.sunday; // 7 = Sunday
}
```

## Approval Workflow

```
┌─────────────────────────┐
│  Agent selects Sunday   │
│  & requests approval    │
└────────┬────────────────┘
         │
         ↓
┌─────────────────────────┐
│  approval_status =      │
│  PENDING                │
└────────┬────────────────┘
         │
         ↓
┌─────────────────────────┐
│  Head PS reviews        │
│  & approves             │
└────────┬────────────────┘
         │
         ↓
┌──────────────────────────┐
│  approved_by_head_ps =   │
│  TRUE                    │
└────────┬─────────────────┘
         │
         ↓
┌──────────────────────────┐
│  COO reviews &           │
│  approves                │
└────────┬─────────────────┘
         │
         ↓
┌──────────────────────────┐
│  approval_status =       │
│  APPROVED                │
│  approved_by_coo = TRUE  │
└──────────────────────────┘
```

## Security & Validation

- **Frontend Validation**: Checks date.weekday === 7
- **Backend Validation**: Checks getDay() === 0
- **Role-Based**: Only specific roles can approve:
  - Head PS: role 18
  - COO: role 19
  - Super Admin: role 1, 2, 3
- **Sequential Approval**: COO can only approve AFTER Head PS
- **Audit Trail**: All approvals logged in `sunday_travel_approvals` table
- **Status Guards**: Cannot approve if status ≠ PENDING

## Database Migration
```bash
cd backend
node migrate.js
# Applies: 044_sunday_travel_restriction.sql
```

## Testing Checklist

- [ ] Create tour plan on Sunday → Shows warning & "Request Exception" button
- [ ] Request approval → Plan saves with status = PENDING
- [ ] Head PS login → Can approve (sets approved_by_head_ps = TRUE)
- [ ] COO login → Shows waiting message until Head PS approves
- [ ] After both approve → Status = APPROVED
- [ ] Rejection works → Status = REJECTED, agent sees rejection badge
- [ ] Audit log records all actions
- [ ] Non-Sunday dates → Normal save button works

## Future Enhancements

1. Email notifications for approvers
2. Approval deadline (auto-reject if not approved within N days)
3. Bulk approval for multiple plans
4. Approval history/comments in UI
5. Calendar view showing pending approvals
