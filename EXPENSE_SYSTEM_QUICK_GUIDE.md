# Expense System - Quick Reference

## 📊 Data Model

```
┌─ TpExpenseModel ──────────────────────────────────┐
│                                                   │
│  id: 42                                          │
│  user_id: 10 (agent)                            │
│  tour_plan_id: 5 (optional)                     │
│  dcr_submission_id: null                        │
│  expense_date: 2026-04-05                       │
│  description: "Team meeting"                     │
│                                                   │
│  ┌─ 5 Categories (INR) ─────────────┐           │
│  │ food: 500                         │           │
│  │ convention: 0                     │           │
│  │ tel_fax: 75.50                    │           │
│  │ lodging: 2000                     │           │
│  │ sundry: 150                       │           │
│  │ ─────────────────────────────     │           │
│  │ TOTAL: 2725.50 (auto-calculated)  │           │
│  └───────────────────────────────────┘           │
│                                                   │
│  remarks: "Includes parking"                     │
│  bill_available: true                           │
│                                                   │
│  status: 'pending' → 'approved' → 'processed'   │
│  approved_by: 7 (manager)                       │
│  approved_at: 2026-04-06T10:30:00Z              │
│  rejection_remarks: null                        │
│                                                   │
│  created_at: 2026-04-07T14:32:00Z               │
│  updated_at: 2026-04-07T14:32:00Z               │
│                                                   │
│  [userName, tourPlanName, approvedByName]       │
│  [documents: [...]]                             │
└───────────────────────────────────────────────────┘
```

---

## 🗂️ File Structure

```
flutter_app/
├── lib/
│   ├── models/
│   │   ├── tp_expense_model.dart          ← Expense data class + enums
│   │   └── expense_model.dart             ← Legacy (Phase 6)
│   │
│   ├── pages/
│   │   └── tp_expenses/
│   │       ├── add_tp_expense_page.dart   ← Form to create expense
│   │       └── tp_expenses_page.dart      ← List & approval page
│   │
│   ├── core/
│   │   └── network/
│   │       └── api_service.dart           ← getTpExpenses(), createTpExpense(), etc.
│   │
│   └── router.dart                        ← Route definitions
│
backend/
├── src/
│   └── routes/
│       ├── tpExpenses.js                  ← All API endpoints
│       └── expenses.js                    ← Legacy (Phase 6)
│
└── migrations/
    ├── 022_tp_expenses.sql                ← Table schema
    └── ...
```

---

## 🔄 Complete Request/Response Flow

### Flow 1: Submit Expense

```
┌─────────────────────────────────────────────────────────────────┐
│ AGENT APP: AddTpExpensePage                                     │
│                                                                 │
│ 1. User fills form:                                             │
│    ✓ expense_date = "2026-04-05"                               │
│    ✓ food = "500"                                               │
│    ✓ lodging = "2000"                                           │
│    ✓ remarks = "Hotel stay"                                     │
│    ✓ bill_available = true/false                               │
│                                                                 │
│ 2. Click Submit → _submit()                                     │
│    ✓ Validate form                                              │
│    ✓ ShowLoading = true                                         │
│    ✓ Call ApiService.createTpExpense(body)                      │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       │ HTTP POST
                       │ Content-Type: application/json
                       │ Authorization: Bearer <token>
                       │
                       ▼
┌──────────────────────────────────────────────────────────────────┐
│ BACKEND: POST /api/tp-expenses                                   │
│ (tpExpenses.js: router.post('/'))                               │
│                                                                  │
│ 1. Authenticate:                                                │
│    - Verify JWT token → req.user = { userId, roleId }          │
│                                                                  │
│ 2. Extract body:                                                │
│    - tourPlanId, dcrSubmissionId, expenseDate, description     │
│    - food, convention, telFax, lodging, sundry                 │
│    - remarks, billAvailable                                     │
│                                                                  │
│ 3. Validate:                                                    │
│    - if (!expenseDate) return 400 "expenseDate is required"    │
│                                                                  │
│ 4. Parse amounts:                                               │
│    - food = parseFloat(food) || 0                              │
│    - lodging = parseFloat(lodging) || 0                        │
│    - etc.                                                       │
│                                                                  │
│ 5. SQL Query - INSERT INTO tp_expenses:                         │
│    INSERT INTO tp_expenses                                      │
│    (tour_plan_id, dcr_submission_id, user_id, expense_date,   │
│     description, food, convention, tel_fax, lodging, sundry,  │
│     remarks, bill_available, status)                           │
│    VALUES (5, null, 10, '2026-04-05', 'Team meeting',         │
│            500, 0, 0, 2000, 150, 'Hotel stay', true, 'pending')
│                                                                  │
│    RETURNING * → row = {id: 42, status: 'pending', ...}        │
│                                                                  │
│ 6. Return 201 Created:                                          │
│    { success: true, data: {...row...}, message: "..." }        │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       │ HTTP 201
                       │ JSON response
                       │
                       ▼
┌──────────────────────────────────────────────────────────────────┐
│ DATABASE: PostgreSQL                                             │
│                                                                  │
│ INSERT into tp_expenses:                                        │
│ ┌─────────────────────────────────────────────────────────────┐│
│ │ id  │ user_id │ expense_date │ food │ lodging │ total │ status │
│ ├─────┼─────────┼──────────────┼──────┼─────────┼───────┼────────┤
│ │ 42  │ 10      │ 2026-04-05   │ 500  │ 2000    │ 2650  │pending │
│ └─────────────────────────────────────────────────────────────┘
│ → total_price automatically computed: GENERATED ALWAYS AS        │
│   (food + convention + tel_fax + lodging + sundry)              │
│ → created_at = NOW()                                            │
│ → status = 'pending' (default)                                  │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       │ Response sent back
                       │
                       ▼
┌──────────────────────────────────────────────────────────────────┐
│ AGENT APP: AddTpExpensePage _submit()                            │
│                                                                  │
│ Check response:                                                 │
│ if (res['success'] == true) {                                   │
│   // Success!                                                   │
│   context.pop(true)  ← Close form, return true to parent       │
│ } else {                                                        │
│   // Show error dialog                                         │
│   _showError(res['error'])                                      │
│ }                                                               │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────────┐
│ AGENT APP: TpExpensesPage (parent)                               │
│                                                                  │
│ Router callback: .then((_) => _load(reset: true))              │
│ ✓ Reset to page 1                                               │
│ ✓ Call _load(reset: true)                                       │
│   → ApiService.getTpExpenses(status, page, limit)              │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       │ HTTP GET
                       ▼
┌──────────────────────────────────────────────────────────────────┐
│ BACKEND: GET /api/tp-expenses                                    │
│ (tpExpenses.js: router.get('/'))                                │
│                                                                  │
│ Query: SELECT tpe.*, u.full_name, tp.blood_bank_name           │
│        FROM tp_expenses tpe                                     │
│        LEFT JOIN users u ON u.id = tpe.user_id                │
│        LEFT JOIN tour_plans tp ON tp.id = tpe.tour_plan_id    │
│        WHERE tpe.user_id = $1  (if not admin)                  │
│        ORDER BY tpe.expense_date DESC, tpe.created_at DESC    │
│        LIMIT 20 OFFSET 0                                        │
│                                                                  │
│ Result: [                                                       │
│   {                                                             │
│     id: 42,                                                     │
│     user_id: 10,                                                │
│     user_name: "Rahul Sharma",                                  │
│     tour_plan_id: 5,                                            │
│     tour_plan_name: "Plasma Bank - Delhi",                      │
│     expense_date: "2026-04-05",                                 │
│     total_price: "2725.50",                                     │
│     status: "pending",                                          │
│     ← ALL OTHER FIELDS                                          │
│   }                                                             │
│ ]                                                               │
│                                                                  │
│ Return: {                                                       │
│   success: true,                                                │
│   data: {                                                       │
│     expenses: [...],                                            │
│     pagination: { page: 1, limit: 20, total: 42, pages: 3 }    │
│   }                                                             │
│ }                                                               │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       │ HTTP 200
                       │
                       ▼
┌──────────────────────────────────────────────────────────────────┐
│ AGENT APP: TpExpensesPage.build()                                │
│                                                                  │
│ if (res['success'] == true) {                                   │
│   final rows = res['data']['expenses']                          │
│   setState(() { _expenses = rows; })                            │
│   // UI rebuilds with new list                                 │
│   // ✅ NEW EXPENSE APPEARS in UI with status='pending'        │
│ }                                                               │
│                                                                  │
│ Display:                                                        │
│ [List of All Expenses]                                          │
│ ... other items ...                                             │
│ ┌─────────────────────────────────────────┐                     │
│ │ ▴ Expense ID 42                        │                     │
│ │ 📅 May 4, 2026                         │                     │
│ │ Lodging, Food: ₹2,725.50              │                     │
│ │ Status: 🟡 PENDING                     │                     │
│ │ [View] [Edit] [Delete]                 │                     │
│ └─────────────────────────────────────────┘ ← JUST CREATED     │
│ ... more items ...                                              │
└──────────────────────────────────────────────────────────────────┘
```

---

## 🎯 API Endpoints Quick Reference

| Method | Path | Purpose | Auth | Body |
|--------|------|---------|------|------|
| POST | `/tp-expenses` | Create expense | ✅ | expenseDate, amounts, remarks |
| GET | `/tp-expenses` | List expenses | ✅ | (query: page, limit, status) |
| GET | `/tp-expenses/:id` | Get detail | ✅ | - |
| PATCH | `/tp-expenses/:id` | Update pending | ✅ | Any fields to update |
| PATCH | `/tp-expenses/:id/approve` | Approve | ✅ Mgr | {} |
| PATCH | `/tp-expenses/:id/reject` | Reject | ✅ Mgr | { remarks } |
| PUT | `/tp-expenses/:id/resubmit` | Resubmit rejected | ✅ | {} |
| GET | `/tp-expenses/month-summary` | Summary | ✅ | (query: month) |
| POST | `/tp-expenses/:id/documents` | Add attachment | ✅ | { attachmentUrl, type } |

---

## 👤 User Permissions & Visibility

```
┌──────────────────────────────────────────────────────────────┐
│ FIELD AGENT (roleId: 6, 8, 9, 11)                           │
├──────────────────────────────────────────────────────────────┤
│ Can:                                                         │
│  ✓ Submit own expenses                                      │
│  ✓ View only own expenses                                   │
│  ✓ Edit own pending expenses                                │
│  ✓ Resubmit own rejected expenses                           │
│                                                              │
│ Cannot:                                                      │
│  ✗ See other agents' expenses                              │
│  ✗ Approve/Reject                                           │
│  ✗ Edit approved/rejected expenses                          │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│ SUPERVISOR/MANAGER (roleId: 18, 19)                         │
├──────────────────────────────────────────────────────────────┤
│ Can:                                                         │
│  ✓ View all team members' expenses                          │
│  ✓ Filter by user, status, month                            │
│  ✓ Approve pending expenses                                 │
│  ✓ Reject pending expenses with remarks                     │
│  ✓ See rejection history                                    │
│                                                              │
│ Cannot:                                                      │
│  ✗ Edit submitted expenses                                  │
│  ✗ Delete expenses                                          │
└──────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│ ADMIN (roleId: 1, 2, 3)                                      │
├──────────────────────────────────────────────────────────────┤
│ Can:                                                         │
│  ✓ Full CRUD on all expenses                                │
│  ✓ Override any status                                       │
│  ✓ See all details including sensitive fields               │
│  ✓ Generate reports                                         │
└──────────────────────────────────────────────────────────────┘
```

---

## 📱 UI Screens

### Screen 1: Add Expense (AddTpExpensePage)

```
┌─────────────────────────────────────────┐
│ ← Add Expense                    SUBMIT │
├─────────────────────────────────────────┤
│                                         │
│ Expense Date                           │
│ ┌─────────────────────────────────────┐ │
│ │ 📅 7 April 2026              ▼     │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ Description (optional)                  │
│ ┌─────────────────────────────────────┐ │
│ │ Team meeting at Delhi office        │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ Expense Amounts (₹)                    │
│ ┌─────────────────────────────────────┐ │
│ │ Food              ₹ 500.00        │ │
│ │ Convention        ₹ 0.00          │ │
│ │ Tel / Fax         ₹ 75.50         │ │
│ │ Lodging           ₹ 2000.00       │ │
│ │ Sundry            ₹ 150.00        │ │
│ │ ───────────────────────────────── │ │
│ │ Total             ₹ 2,725.50      │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ Remarks (optional)                      │
│ ┌─────────────────────────────────────┐ │
│ │ Includes hotel parking              │ │
│ │ and meals for team members          │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ Bill / Receipt Available                │
│ ✓ Yes   ◯ No                             │
│                                         │
│ [Submit Expense]                        │
└─────────────────────────────────────────┘
```

### Screen 2: Pending Expenses List (TpExpensesPage)

```
┌──────────────────────────────────────────┐
│ ← T&E Expenses                    🔄    │
├──────────────────────────────────────────┤
│                                          │
│ [All] [Pending] [Approved] [Rejected]    │
│                                          │
│ 3 expenses found                         │
│                                          │
│ ┌──────────────────────────────────────┐ │
│ │▼ Expense ID #42                      │ │
│ │  📅 May 5, 2026                      │ │
│ │  💰 ₹2,725.50                       │ │
│ │  📌 Lodging, Food, Tel/Fax           │ │
│ │  🟡 PENDING APPROVAL                 │ │
│ │  Team meeting at Delhi office        │ │
│ │  [View Details] [Edit] [Approve] [X] │ │
│ └──────────────────────────────────────┘ │
│                                          │
│ ┌──────────────────────────────────────┐ │
│ │▼ Expense ID #41                      │ │
│ │  📅 May 3, 2026                      │ │
│ │  💰 ₹1,200.00                       │ │
│ │  🟢 APPROVED by Supervisor           │ │
│ │  Approved on May 4, 10:30 AM         │ │
│ │  [View Details]                      │ │
│ └──────────────────────────────────────┘ │
│                                          │
│ ┌──────────────────────────────────────┐ │
│ │▼ Expense ID #40                      │ │
│ │  📅 Apr 30, 2026                     │ │
│ │  💰 ₹550.00                         │ │
│ │  🔴 REJECTED                        │ │
│ │  ❌ Please provide hotel receipt     │ │
│ │  [View Details] [Resubmit]           │ │
│ └──────────────────────────────────────┘ │
│                                          │
│                            ⊕ [Add]       │
└──────────────────────────────────────────┘
```

---

## 💾 Database Schema (Simplified)

```sql
TABLE tp_expenses
┌─────────────┬──────────────┬──────────────────────────────┐
│ id (PK)     │ user_id (FK) │ expense_date                 │
│ 42          │ 10           │ 2026-04-05                   │
├─────────────┼──────────────┼──────────────────────────────┤
│ food        │ convention   │ tel_fax                      │
│ 500         │ 0            │ 75.50                        │
├─────────────┼──────────────┼──────────────────────────────┤
│ lodging     │ sundry       │ total_price (COMPUTED)       │
│ 2000        │ 150          │ 2725.50                      │
├─────────────┼──────────────┼──────────────────────────────┤
│ status      │ approved_by  │ approved_at                  │
│ 'pending'   │ 7            │ 2026-04-06 10:30:00         │
├─────────────┼──────────────┼──────────────────────────────┤
│ created_at  │ updated_at   │ description                  │
│ 2026-04-7   │ 2026-04-7    │ 'Team meeting'              │
│ 14:32:00    │ 14:32:00     │                              │
└─────────────┴──────────────┴──────────────────────────────┘

TABLE tp_expense_documents
┌─────────────┬────────────────┬──────────────────┐
│ id          │ tp_expense_id  │ attachment_url   │
│ 1           │ 42             │ https://s3.../.. │
├─────────────┼────────────────┼──────────────────┤
│ attachment_type   │ file_name  │ uploaded_by      │
│ 1 (Receipt)       │ "bill.pdf" │ 10               │
└─────────────┴────────────────┴──────────────────┘
```

---

## ✅ Status Lifecycle

```
┌──────────────┐
│   CREATED    │  (initial state, form submitted)
│              │
│  status:     │
│  'pending'   │
└──────┬───────┘
       │
       │ Manager reviews
       │ (ApiService.approveTpExpense)
       │
       ├─────────────────────┬─────────────────────┐
       │                     │                     │
       ▼                     ▼                     ▼
   ┌─────────────┐    ┌──────────────┐    ┌─────────────┐
   │  APPROVED   │    │   REJECTED   │    │   EDITED    │
   │             │    │              │    │             │
   │ status:     │    │ status:      │    │ status:     │
   │ 'approved'  │    │ 'rejected'   │    │ 'pending'   │
   │             │    │              │    │             │
   │ approved_by │    │ approved_by  │    │ remains     │
   │ = 7         │    │ = 7          │    │ unchanged   │
   │             │    │              │    │             │
   │ approved_at │    │ approved_at  │    │ Can resubmit │
   │ = timestamp │    │ = timestamp  │    │             │
   └─────────────┘    │              │    └─────────────┘
                      │ rejection_re │
                      │ marks = text │
                      │              │
                      │ Agent can    │
                      │ resubmit     │
                      │              │
                      │ (PUT /api/    │
                      │  tp-expenses/ │
                      │  :id/resubmit)
                      │              │
                      ▼              │
                    ┌────────┐       │
                    │PENDING │◄──────┘
                    │(again) │
                    └────────┘
```

---

## 🔒 Access Control

### GET /api/tp-expenses

```javascript
if (isAdmin) {
  // Show all expenses
  WHERE ... (no user_id filter)
} else {
  // Show only own expenses
  WHERE tpe.user_id = $1  ← currentUserId
}
```

### PATCH /api/tp-expenses/:id/approve

```javascript
if (!canApproveManager(req.user.roleId)) {
  return 403 "Not authorized"
}
// Manager/Admin only
```

### POST /api/tp-expenses

```javascript
const userId = req.user.userId
// Always uses current user, cannot submit for others
INSERT ... VALUES ($3, ..., userId, ...)
```

---

## 🚀 Key Takeaways

1. **Complete Flow Works:** Agent → Submit → DB → Pending List → Manager → Approve ✅
2. **Data Validated:** Expense saved with user context, proper timestamps ✅
3. **Permission-Based:** Agents see own, managers see all, proper role checks ✅
4. **Status Tracking:** All statuses properly persisted and queryable ✅
5. **Rejection Workflow:** Rejected expenses can be resubmitted ✅

**Minor Gaps:**
- File upload UI missing (backend ready)
- No validation against policy limits
- Zone/Travel fields not captured
- Month summary endpoint unused

