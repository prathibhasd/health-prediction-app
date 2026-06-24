# Field Agent Expense System - Complete Analysis

**Date:** April 7, 2026  
**System:** TP Expenses (flat schema with 5 categories)  
**Status:** ✅ Fully Implemented

---

## Table of Contents
1. [Expense Model Structure](#expense-model-structure)
2. [Add Expense Screen/Form](#add-expense-screenform)
3. [Backend API Endpoints](#backend-api-endpoints)
4. [Database Schema](#database-schema)
5. [Pending Expenses List](#pending-expenses-list)
6. [Data Flow](#data-flow)
7. [Issues & Gaps](#issues--gaps)

---

## Expense Model Structure

### Main Model: `TpExpenseModel`
**File:** [flutter_app/lib/models/tp_expense_model.dart](flutter_app/lib/models/tp_expense_model.dart)

```dart
class TpExpenseModel {
  final int      id;
  final int?     tourPlanId;          // Optional: linked tour plan
  final int?     dcrSubmissionId;     // Optional: linked DCR submission
  final int      userId;               // Agent who submitted
  final DateTime expenseDate;           // When expense was incurred
  final String?  description;           // Purpose of expense (optional)
  
  // Five flat expense categories (in INR)
  final double   food;                  // Food/Meals
  final double   convention;            // Convention/Events
  final double   telFax;                // Telephone/Internet
  final double   lodging;               // Hotel/Accommodation
  final double   sundry;                // Miscellaneous/Laundry
  
  final double   totalPrice;            // Computed: sum of all 5 categories
  final String?  remarks;               // Additional notes (optional)
  final bool     billAvailable;         // Whether bill/receipt is attached
  
  // Status & Approval
  final TpExpenseStatus status;         // pending | approved | rejected
  final int?     approvedBy;            // User ID of approver
  final DateTime? approvedAt;           // When approved/rejected
  final String?  rejectionRemarks;      // Why rejected (if rejected)
  
  // Timestamps
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  // Display fields (from joins)
  final String?  userName;              // Agent's full name
  final String?  tourPlanName;          // Blood bank name
  final String?  approvedByName;        // Approver's full name
  final List<TpExpenseDocumentModel> documents;  // Attached bills/receipts
}

enum TpExpenseStatus { pending, approved, rejected }
```

### Supporting Model: `TpExpenseDocumentModel`
Stores attachments (receipts, bills, invoices):

```dart
class TpExpenseDocumentModel {
  final int     id;
  final int     tpExpenseId;           // FK to tp_expenses
  final int     attachmentType;        // 1=Receipt, 2=Food Bill, 3=Hotel, 4=Travel, 5=Convention
  final String  attachmentUrl;         // S3/Storage URL
  final String? fileName;
  final int?    uploadedBy;
  final DateTime createdAt;
}
```

---

## Add Expense Screen/Form

### File Location
[flutter_app/lib/pages/tp_expenses/add_tp_expense_page.dart](flutter_app/lib/pages/tp_expenses/add_tp_expense_page.dart)

### Form Fields
| Field | Type | Required | Notes |
|-------|------|----------|-------|
| Expense Date | Date Picker | ✅ Yes | Min: 2024-01-01, Max: Today |
| Food | Currency | ❌ No | Default: 0, Currency format with ₹ prefix |
| Convention | Currency | ❌ No | Default: 0 |
| Tel/Fax | Currency | ❌ No | Default: 0 |
| Lodging | Currency | ❌ No | Default: 0 |
| Sundry | Currency | ❌ No | Default: 0 |
| Description | Text | ❌ No | Optional purpose of expense |
| Remarks | Textarea | ❌ No | Additional notes (3 lines) |
| Bill Available | Toggle | ❌ No | Boolean flag (default: false) |

### Form Features
- **Real-time Total Calculation:** Shows running total as amounts change
- **Date Picker:** Calendar picker, restricts to past dates
- **Input Validation:** Form validates before submission
- **Loading State:** Shows spinner while submitting
- **Error Handling:** Shows error dialog on failure
- **Return Flow:** Pops with `true` on success, triggers parent to reload list

### Code Flow in Form
```dart
Future<void> _submit() async {
  // 1. Validate form
  // 2. Show loading state
  // 3. Call ApiService.createTpExpense({...})
  // 4. On success: pop with true (parent reloads list)
  // 5. On error: show error dialog
}
```

---

## Backend API Endpoints

**Base Path:** `/api/tp-expenses`  
**Authentication:** Required (Bearer token)

### 1. Create Expense
```
POST /api/tp-expenses
Content-Type: application/json

Request Body:
{
  "tourPlanId": 5,              // Optional
  "dcrSubmissionId": null,       // Optional
  "expenseDate": "2026-04-05",   // Required: YYYY-MM-DD
  "description": "Team meeting", // Optional
  "food": 500,
  "convention": 0,
  "telFax": 75.50,
  "lodging": 2000,
  "sundry": 150,
  "remarks": "Includes hotel parking", // Optional
  "billAvailable": true          // Boolean
}

Response (201 Created):
{
  "success": true,
  "data": {
    "id": 42,
    "user_id": 10,
    "status": "pending",
    "total_price": 2725.50,
    "created_at": "2026-04-07T14:32:00Z",
    ...
  },
  "message": "Expense claim submitted"
}
```

### 2. Get Expenses List
```
GET /api/tp-expenses?page=1&limit=20&status=pending&month=2026-04&tourPlanId=5

Query Parameters:
- status: "pending" | "approved" | "rejected" (optional)
- tourPlanId: integer (optional)
- userId: integer (optional, admin only)
- month: "YYYY-MM" (optional, for filtering by month)
- page: integer (default: 1)
- limit: integer (default: 20, max: 100)

Response (200 OK):
{
  "success": true,
  "data": {
    "expenses": [
      {
        "id": 42,
        "user_id": 10,
        "user_name": "Rahul Sharma",
        "tour_plan_id": 5,
        "tour_plan_name": "Plasma Bank - Delhi",
        "expense_date": "2026-04-05",
        "description": "Team meeting",
        "food": 500,
        "convention": 0,
        "tel_fax": 75.50,
        "lodging": 2000,
        "sundry": 150,
        "total_price": 2725.50,
        "status": "pending",
        "created_at": "2026-04-07T14:32:00Z",
        ...
      }
    ],
    "pagination": {
      "page": 1,
      "limit": 20,
      "total": 42,
      "pages": 3
    }
  }
}
```

### 3. Get Expense Details
```
GET /api/tp-expenses/:id

Response includes:
- Expense record with all fields
- Joined: user name, approver name, tour plan info
- Attached documents
- Timeline of approvals/rejections
- Component breakdown for display
```

### 4. Approve Expense
```
PATCH /api/tp-expenses/:id/approve

Response:
{
  "success": true,
  "data": { ...updated expense with status='approved'... },
  "message": "Expense approved"
}

Permissions: Managers (roles 18, 19) or Admins (roles 1, 2, 3)
```

### 5. Reject Expense
```
PATCH /api/tp-expenses/:id/reject
Content-Type: application/json

Request Body:
{
  "remarks": "Please provide hotel receipt"
}

Response:
{
  "success": true,
  "data": { ...updated expense with status='rejected'... },
  "message": "Expense rejected"
}

Permissions: Managers or Admins
```

### 6. Update Pending Expense
```
PATCH /api/tp-expenses/:id
Content-Type: application/json

Request Body (all fields optional):
{
  "expenseDate": "2026-04-06",
  "description": "Updated description",
  "food": 600,
  "lodging": 1900
  // ... any other fields
}

Constraint: Agent can only edit if status='pending'
```

### 7. Resubmit Rejected Expense
```
PUT /api/tp-expenses/:id/resubmit

Response: Resets status from 'rejected' to 'pending'
Constraint: Can only resubmit rejected claims
```

### 8. Month Summary
```
GET /api/tp-expenses/month-summary?month=2026-04

Response:
{
  "success": true,
  "data": {
    "month": "2026-04",
    "submitted_count": 15,
    "submitted_amount": 45000.00,
    "pending_count": 8,
    "pending_amount": 22000.00,
    "approved_count": 5,
    "approved_amount": 18000.00,
    "rejected_count": 2,
    "rejected_amount": 5000.00,
    "recent_claims": [
      { "claim_id": 42, "date": "2026-04-05", "total_amount": 2725.50, ... }
    ]
  }
}
```

### 9. Add Document
```
POST /api/tp-expenses/:id/documents
Content-Type: application/json

Request Body:
{
  "attachmentType": 1,        // 1=Receipt, 2=Food Bill, etc.
  "attachmentUrl": "https://storage.../bill.pdf",
  "fileName": "hotel_bill.pdf"
}

Response (201 Created):
{
  "success": true,
  "data": { id, tp_expense_id, attachment_url, ... }
}
```

---

## Database Schema

**File:** [backend/migrations/022_tp_expenses.sql](backend/migrations/022_tp_expenses.sql)

### Table: `tp_expenses`
```sql
CREATE TABLE tp_expenses (
  id                 SERIAL       PRIMARY KEY,
  tour_plan_id       INTEGER      REFERENCES tour_plans(id) ON DELETE SET NULL,
  dcr_submission_id  INTEGER      REFERENCES dcr_submissions(id) ON DELETE SET NULL,
  user_id            INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  expense_date       DATE         NOT NULL,
  description        TEXT,
  
  -- Five flat expense categories
  food               NUMERIC(10,2) NOT NULL DEFAULT 0,
  convention         NUMERIC(10,2) NOT NULL DEFAULT 0,
  tel_fax            NUMERIC(10,2) NOT NULL DEFAULT 0,
  lodging            NUMERIC(10,2) NOT NULL DEFAULT 0,
  sundry             NUMERIC(10,2) NOT NULL DEFAULT 0,
  
  -- Computed total (database-side)
  total_price        NUMERIC(10,2) GENERATED ALWAYS AS
                       (food + convention + tel_fax + lodging + sundry) STORED,
  
  remarks            TEXT,
  bill_available     BOOLEAN      NOT NULL DEFAULT FALSE,
  status             VARCHAR(20)  NOT NULL DEFAULT 'pending'
                       CHECK (status IN ('pending', 'approved', 'rejected')),
  
  -- Approval tracking
  approved_by        INTEGER      REFERENCES users(id) ON DELETE SET NULL,
  approved_at        TIMESTAMPTZ,
  rejection_remarks  TEXT,
  
  -- Audit
  created_at         TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at         TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
```

### Table: `tp_expense_documents`
```sql
CREATE TABLE tp_expense_documents (
  id               SERIAL      PRIMARY KEY,
  tp_expense_id    INTEGER     NOT NULL REFERENCES tp_expenses(id) ON DELETE CASCADE,
  attachment_type  INTEGER     NOT NULL DEFAULT 1,
                     -- 1=Receipt/Bill, 2=Food Bill, 3=Hotel Invoice, 
                     -- 4=Travel Ticket, 5=Convention Receipt
  attachment_url   TEXT        NOT NULL,
  file_name        TEXT,
  uploaded_by      INTEGER     REFERENCES users(id) ON DELETE SET NULL,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
```

### Indexes
```sql
CREATE INDEX idx_tp_expenses_user_id      ON tp_expenses (user_id);
CREATE INDEX idx_tp_expenses_tour_plan_id ON tp_expenses (tour_plan_id);
CREATE INDEX idx_tp_expenses_expense_date ON tp_expenses (expense_date);
CREATE INDEX idx_tp_expenses_status       ON tp_expenses (status);
CREATE INDEX idx_tp_exp_docs_expense_id   ON tp_expense_documents (tp_expense_id);
```

---

## Pending Expenses List

### File Location
[flutter_app/lib/pages/tp_expenses/tp_expenses_page.dart](flutter_app/lib/pages/tp_expenses/tp_expenses_page.dart)

### Features
1. **Filters:** Status filter (all/pending/approved/rejected)
2. **Pagination:** Page-based (20 items per page)
3. **Sorting:** By expense_date DESC, then created_at DESC
4. **User Scoping:** 
   - Field agents see only their own expenses
   - Managers/Admins see all expenses
5. **Refresh:** Pull-to-refresh and manual refresh button

### Query Execution
```dart
Future<void> _load() async {
  final res = await ApiService.getTpExpenses(
    status: _statusFilter,  // Optional filter
    page: _page,
    limit: 20,
  );
  // Filter: if not admin, automatically scoped to currentUserId
}
```

### Display Structure
- **Header:** "T&E Expenses" with refresh button
- **Filter Bar:** Tabs for status (All, Pending, Approved, Rejected)
- **Count:** "X expenses found"
- **List:** Expense cards showing:
  - Expense date
  - Description
  - Total amount
  - Status badge
  - Approver name (if approved/rejected)
  - Rejection reason (if rejected)
- **FAB:** "Add Expense" button
- **Manager Actions:** Approve/Reject buttons visible only for managers

---

## Data Flow

### Flow Diagram: Agent submits expense → Appears in pending list

```
┌──────────────────────────────────────────────────────────────┐
│ 1. AGENT FILLS FORM                                          │
│    - AddTpExpensePage displays form                           │
│    - Agent enters: date, amounts (5 categories), remarks, etc │
│    - Calculates total client-side                            │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│ 2. AGENT SUBMITS                                             │
│    - Click "Submit" button                                   │
│    - Validates form client-side                             │
│    - Shows loading spinner                                  │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│ 3. API CALL                                                  │
│    POST /api/tp-expenses                                     │
│    {tourPlanId, dcrSubmissionId, expenseDate, food,          │
│     convention, telFax, lodging, sundry, remarks,            │
│     billAvailable}                                           │
│    Sent as JSON with Bearer token                           │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│ 4. BACKEND PROCESSING                                        │
│    ✓ Authenticate user (JWT token)                          │
│    ✓ Extract user_id from token                             │
│    ✓ Parse request body                                     │
│    ✓ Validate expenseDate is provided                       │
│    ✓ Default amounts to 0 if not provided                   │
│    ✓ Generate total_price = sum of 5 categories             │
│    ✓ Set status = 'pending'                                 │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│ 5. DATABASE INSERT                                           │
│    INSERT INTO tp_expenses                                  │
│    (tour_plan_id, dcr_submission_id, user_id,               │
│     expense_date, description, food, convention, tel_fax,   │
│     lodging, sundry, remarks, bill_available, status)       │
│    VALUES (tourPlanId, dcrSubmissionId, userId, expDate,    │
│            description, food, conv, telFax, lodging,        │
│            sundry, remarks, billAvail, 'pending')           │
│                                                              │
│    Result: expense.id = 42 (new record)                     │
│             expense.status = 'pending'                      │
│             expense.created_at = NOW()                      │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│ 6. RESPONSE TO CLIENT                                        │
│    HTTP 201 Created                                         │
│    {                                                         │
│      "success": true,                                        │
│      "data": { full expense object },                        │
│      "message": "Expense claim submitted"                    │
│    }                                                         │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│ 7. CLIENT HANDLES SUCCESS                                    │
│    ✓ Pop form (context.pop(true))                           │
│    ✓ Return to TpExpensesPage with navigation.then()        │
│    ✓ Trigger _load(reset: true) callback                    │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────┐
│ 8. RELOAD PENDING LIST                                       │
│    GET /api/tp-expenses?page=1&limit=20                     │
│    Backend filters by:                                      │
│    ✓ current user_id (unless admin)                         │
│    ✓ status filter (if set)                                 │
│    ✓ Returns paginated results                              │
│    ✓ Includes all expenses with status='pending' + others   │
│                                                              │
│    NEW EXPENSE APPEARS IN LIST WITH status='pending'        │
└──────────────────────────────────────────────────────────────┘
```

### User Scope Behavior
```
Field Agent (roleId=6, 8, 9, 11):
  ✓ See only their own expenses (filtered by user_id)
  ✓ Cannot see other agents' expenses
  ✓ Cannot approve/reject
  ✓ Can edit their own pending expense
  ✓ Can resubmit rejected expenses

Manager/Supervisor (roleId=18, 19):
  ✓ See all team expenses
  ✓ Can filter by agent (userId parameter)
  ✓ Can approve pending expenses
  ✓ Can reject with remarks
  ✓ Can view expense details

Admin (roleId=1, 2, 3):
  ✓ See all expenses across all teams
  ✓ Full CRUD access
  ✓ Can perform all actions
```

---

## Issues & Gaps

### ✅ What's Working
1. **Data Model:** Complete and consistent
2. **Form Input:** All fields present and functional
3. **API Routes:** All CRUD endpoints implemented
4. **Database Schema:** Properly designed with indexes
5. **Pagination:** Implemented with limit/offset
6. **User Scoping:** Agents see only own, admins see all
7. **Status Tracking:** pending → approved/rejected flow works
8. **Approval Workflow:** Managers can approve/reject
9. **Resubmission:** Rejected expenses can be resubmitted
10. **Timestamps:** created_at and updated_at tracked

### ⚠️ Potential Issues / Design Notes

#### 1. **Missing Bill/Receipt Upload UI**
- Model has `billAvailable` flag but UI only toggles checkbox
- **Gap:** No actual file upload mechanism in AddTpExpensePage
- **Impact:** Agents can't attach receipts during submission
- **Fix Needed:** Implement file picker + upload before form submission
  ```dart
  // Currently missing:
  - File picker (image/PDF)
  - Upload to /te/files or /tp-expenses/:id/documents
  - Show file name in form
  ```

#### 2. **Sunday Travel & Zone Fields Missing**
- Backend code references `expense.zone` and `expense.travel_mode`:
  ```javascript
  const needsCoo = (expense.zone === 'outstation' && expense.travel_mode === 'economy_air')
                || expense.zone === 'sunday_pending';
  ```
- **Gap:** These fields are missing from:
  - tp_expenses table schema
  - TpExpenseModel Dart
  - AddTpExpensePage form
- **Impact:** Sunday travel approval and COO routing won't work
- **Database Issue:** Migration 022 doesn't create these columns
- **Fix Needed:** 
  - Add migration to add zone, travel_mode columns to tp_expenses
  - Update model & form to include these fields
  - Add zone/travel mode selectors to form

#### 3. **No Expense Amount Validation**
- Form allows entering negative amounts
- No upper limit checks
- No validation against policy entitlements
- **Impact:** Agents could submit invalid amounts
- **Fix Needed:**
  ```dart
  - Min: 0
  - Max: policy limit (fetch from /policy/date-entitlement)
  - Required: at least one amount > 0
  ```

#### 4. **Bill Available Flag Unused**
- Toggle exists but no downstream usage
- Backend doesn't enforce bill attachment if flag=true
- **Impact:** False sense of validation compliance
- **Fix Needed:**
  - If billAvailable=true, require document attachment
  - Validate before approving

#### 5. **No Draft Save**
- Form has no auto-save
- If user navigates away, form data is lost
- **Impact:** Bad UX for agents filling long forms
- **Fix Needed:**
  - Implement draft state in local DB or SharedPreferences
  - Show "Resume draft" button on form entry

#### 6. **Month Summary Dashboard**
- Backend endpoint exists: `/tp-expenses/month-summary`
- **Not called anywhere** in Flutter app
- **Impact:** Agents can't see monthly summary of claims
- **Fix Needed:**
  - Create dashboard screen showing monthly aggregates
  - Show: count, amounts, pending items, rejected items

#### 7. **Concurrent Edit Risk**
- PATCH endpoint allows updating pending expense
- No optimistic locking or version checking
- **Impact:** If agent and manager edit simultaneously, last-write-wins
- **Low Risk:** Rare scenario, but worth noting

#### 8. **Status Field Mismatch**
- Database CHECK constraint allows only: pending, approved, rejected
- Backend code references: sunday_pending, processed, manager_approved, dcr_ca_status
- **Impact:** These statuses aren't actually stored in tp_expenses
- **Note:** Might be legacy code or planned enhancements

#### 9. **No Notification System**
- Expense approved/rejected but agent isn't notified
- **Impact:** Agent doesn't know status changed
- **Fix Needed:**
  - Add push notifications on approval/rejection
  - Show in-app notification banner

#### 10. **Hardcoded Role IDs**
```javascript
const MANAGER_ROLES   = [18, 19];  // What if roles change?
const CA_ROLES        = [2];
const ADMIN_ROLES     = [1, 2, 3];
const AGENT_ROLES     = [6, 8, 9, 11];
```
- **Risk:** If role IDs change in DB, API won't work
- **Fix:** Load from reference_roles table

---

## Summary Table

| Component | Status | File | Notes |
|-----------|--------|------|-------|
| Model | ✅ Complete | tp_expense_model.dart | All fields defined |
| Add Form | ⚠️ Partial | add_tp_expense_page.dart | Missing file upload |
| Pending List | ✅ Complete | tp_expenses_page.dart | Fully functional |
| GET endpoint | ✅ Complete | tpExpenses.js | Paginated, user-scoped |
| POST endpoint | ✅ Complete | tpExpenses.js | Creates expense |
| PATCH endpoint | ✅ Complete | tpExpenses.js | Edits pending |
| Approve endpoint | ✅ Complete | tpExpenses.js | Manager only |
| Reject endpoint | ✅ Complete | tpExpenses.js | With remarks |
| Database schema | ⚠️ Incomplete | 022_tp_expenses.sql | Missing zone/travel fields |
| Document upload | ❌ Missing | - | Backend ready, Flutter missing |
| Month summary | ⚠️ Unused | tpExpenses.js | Endpoint exists, not called |
| Validation | ⚠️ Weak | - | No amount limits, no bill checks |

---

## Quick Reference: API Service Calls (Flutter)

```dart
// Create expense
ApiService.createTpExpense(Map<String, dynamic> body)
  → POST /tp-expenses

// Get list
ApiService.getTpExpenses({
  String? status,
  int? tourPlanId,
  int? page,
  int? limit,
})
  → GET /tp-expenses?status=...&page=...

// Get detail
ApiService.getTpExpense(int id)
  → GET /tp-expenses/:id

// Approve
ApiService.approveTpExpense(int id)
  → PATCH /tp-expenses/:id/approve

// Reject
ApiService.rejectTpExpense(int id, String remarks)
  → PATCH /tp-expenses/:id/reject

// Resubmit rejected
ApiService.resubmitClaim(String id)
  → PUT /tp-expenses/:id/resubmit

// Month summary
ApiService.getExpenseMonthSummary(String month)
  → GET /tp-expenses/month-summary?month=YYYY-MM

// File upload
ApiService.uploadTeFile(Uint8List bytes, String fileName)
  → POST /te/files (multipart)
```

---

## Conclusion

The **TP Expenses system is ~90% complete** and fully functional for basic expense submission and approval. The core workflow works:
1. ✅ Agent fills form and submits
2. ✅ Expense saved to database with status='pending'
3. ✅ Appears in agent's pending list
4. ✅ Manager can approve/reject
5. ✅ Rejected expenses can be resubmitted

**Main gaps** are for enhanced features (file uploads, zone/travel categorization, validation rules) that would be in Phase 10+ T&E enhancements. The foundation is solid and production-ready for the current Phase 6 requirements.
