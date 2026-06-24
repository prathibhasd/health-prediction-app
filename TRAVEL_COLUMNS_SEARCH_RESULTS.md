# Travel Columns Search Results

## Summary
Found migration code for travel columns. They are **added to `tp_expenses` table**, not to `daily_visit_reports`.

---

## Found Migrations & Code

### 1. **travel_mode** Column
**Locations where it's added:**
- [backend/migrate_travel_modes.js](backend/migrate_travel_modes.js) - Creates `travel_modes` lookup table and adds `travel_mode` TEXT column to `tp_expenses`
- [backend/migrations/027_tp_expenses_outstation.sql](backend/migrations/027_tp_expenses_outstation.sql) - Also adds `travel_mode` VARCHAR(40), plus `travel_ticket_url` TEXT

**Current Status:** Both migrations exist; the code can be run to add the column.

---

### 2. **km_travelled** Column
**Location:**
- [backend/migrations/034_tp_expenses_work_location.sql](backend/migrations/034_tp_expenses_work_location.sql) - Adds `km_travelled` NUMERIC(8,2) with validation constraints:
  - HQ Allowance: km_travelled between 0-50
  - Ex-HQ Allowance: km_travelled between 50-150  
  - Outstation Allowance: km_travelled > 150

**Current Status:** Migration exists with built-in business logic validation.

---

### 3. **travel_remarks** Column
**Location:**
- ❌ **NOT FOUND** - No migration adds `travel_remarks` specifically
- Note: `tp_expenses` has a generic `remarks` TEXT field, but no `travel_remarks` field

**Recommendation:** If needed, would need to be added via new migration to `tp_expenses`.

---

## Table Structure for Travel Information

### Current Schema - Where Travel Data is Stored

```
tp_expenses TABLE (stores all travel expense & travel details)
├── travel_mode           VARCHAR(40)   [from migration 027]
├── travel_ticket_url     TEXT          [from migration 027]
├── km_travelled          NUMERIC(8,2)  [from migration 034]
├── remarks               TEXT          [original field]
├── start_date            DATE          [for multi-day trips]
├── end_date              DATE          [for multi-day trips]
├── destination_city      VARCHAR(100)  [from migration 027]
├── use_flat_rate         BOOLEAN       [from migration 027]
├── zone                  VARCHAR(30)   [hq, ex_hq, outstation, multi_city]
└── metadata              JSONB         [for structured data]

FOREIGN KEYS:
├── dcr_submission_id → dcr_submissions.id
├── tour_plan_id      → tour_plans.id
└── user_id           → users.id
```

### Related DCR Tables (No Travel Fields)

```
daily_visit_reports (DCR Header)
├── No travel_mode, km_travelled, or travel_remarks fields
├── Links to: users, tour_plans
└── Purpose: Daily report summary (visits count, status)

dcr_submissions (DCR Submission)
├── No travel_mode, km_travelled, or travel_remarks fields
├── Links to: tour_plans, users, daily_visit_reports
└── Purpose: Multi-level approval tracking

dcr_visits (Visit Line Items)
├── No travel_mode, km_travelled, or travel_remarks fields
├── Links to: dcr_submissions
└── Purpose: Individual visit details (facility, contact, time, units)
```

---

## Connection Diagram

```
daily_visit_reports (DCR header per user per day)
    ↓
dcr_submissions (Approval workflow per submission)
    ↓
tp_expenses (Expense & TRAVEL claims linked to DCR)
    ├── travel_mode [migration 027]
    ├── km_travelled [migration 034]
    ├── travel_ticket_url [migration 027]
    └── remarks (NOT travel_remarks)
```

---

## Files to Reference

**Backend Migrations:**
- [backend/migrations/027_tp_expenses_outstation.sql](backend/migrations/027_tp_expenses_outstation.sql) - travel_mode, travel_ticket_url
- [backend/migrations/034_tp_expenses_work_location.sql](backend/migrations/034_tp_expenses_work_location.sql) - km_travelled with validation
- [backend/migrate_travel_modes.js](backend/migrate_travel_modes.js) - Creates travel_modes lookup table

**Database/Migration Files:**
- [database/migrations/005_report_visits_fixed.sql](database/migrations/005_report_visits_fixed.sql) - daily_visit_reports table definition
- [database/migrations/007_dcr_approvals.sql](database/migrations/007_dcr_approvals.sql) - dcr_submissions, dcr_visits, dcr_documents

---

## Key Findings

1. ✅ **travel_mode** - Exists in tp_expenses (migration 027)
2. ✅ **km_travelled** - Exists in tp_expenses (migration 034) with business logic
3. ❌ **travel_remarks** - Does NOT exist; would need new migration
4. **Important:** Travel columns are in **tp_expenses**, NOT **daily_visit_reports**
5. **Linking:** tp_expenses connects to dcr_submissions via `dcr_submission_id` foreign key

---

## If You Need to Add travel_remarks

Create a new migration (e.g., `backend/migrations/045_travel_remarks.sql`):

```sql
-- Migration 045: Add travel_remarks to tp_expenses
ALTER TABLE tp_expenses
  ADD COLUMN IF NOT EXISTS travel_remarks TEXT;

-- Optional: Index for filtering
CREATE INDEX IF NOT EXISTS idx_tp_expenses_travel_remarks
  ON tp_expenses (travel_remarks);
```

---

## Status Check
To verify these migrations have been applied:

```sql
-- Check tp_expenses has travel columns
SELECT column_name FROM information_schema.columns 
WHERE table_name='tp_expenses' 
  AND column_name IN ('travel_mode', 'km_travelled', 'travel_ticket_url');

-- Check travel_modes lookup table exists
SELECT * FROM travel_modes LIMIT 3;
```
