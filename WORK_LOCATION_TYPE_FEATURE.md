# Work Location Type Feature — Expense Submission Enhancement

## ✅ What's New

When field agents add expenses, they now must select **one of 3 work location types** with automatic KM validation:

### 1. **HQ Allowance** 
- **Distance**: 0 to 50 KM (one way)
- **Description**: Local field work from home base
- **Entitlements**: Fixed daily flat rate per designation; no overnight stay
- **Requirements**: Trip must be in PGB app

### 2. **Ex HQ Allowance**
- **Distance**: 50 to 150 KM (one way)
- **Description**: Day trips to nearby cities/towns
- **Entitlements**: Flat daily rate + Rs.6/km fuel
- **Requirements**: Same-day return preferred; overnight needs prior approval

### 3. **Outstation Allowance**
- **Distance**: 150+ KM (one way)
- **Description**: Multi-city field work with overnight stays
- **Entitlements**: Lodging + Boarding & Conveyance limits by designation and city type (Metro/Non-Metro)

---

## 🏗️ Implementation Details

### Database Changes

**New Table Columns** in `tp_expenses`:
```sql
work_location_type VARCHAR(30) -- hq_allowance | ex_hq_allowance | outstation_allowance
km_travelled NUMERIC(8,2)       -- Distance in KM
```

**Database Constraint** (Enforced at DB Level):
```sql
CHECK (
  work_location_type IS NULL OR
  (work_location_type = 'hq_allowance' AND km_travelled BETWEEN 0 AND 50) OR
  (work_location_type = 'ex_hq_allowance' AND km_travelled > 50 AND km_travelled <= 150) OR
  (work_location_type = 'outstation_allowance' AND km_travelled > 150)
)
```

### Flutter Changes

**New Enum & Extension** in `tp_expense_model.dart`:
```dart
enum WorkLocationType { hqAllowance, exHqAllowance, outstationAllowance }

extension WorkLocationTypeExt on WorkLocationType {
  String get label => ...          // HQ Allowance, Ex HQ Allowance, etc.
  String get description => ...    // Full description with KM range
  String toDb() => ...             // Converts to DB string format
  static parse(String? v) => ...   // Parses from DB
}
```

**Updated Model Fields**:
```dart
class TpExpenseModel {
  ...
  final WorkLocationType? workLocationType;
  final double? kmTravelled;
  ...
}
```

**Enhanced Form** in `add_tp_expense_page.dart`:
```
✓ Date Picker
✓ Work Location Type Selector (3 radio-style options)
✓ KM Input Field (appears only when type is selected)
✓ Description
✓ Expense Amounts (Food, Convention, Tel/Fax, Lodging, Sundry)
✓ Remarks
✓ Bill Available Toggle
```

### Backend Changes

**Enhanced API Route** (POST /api/tp-expenses):
- Accepts: `workLocationType`, `kmTravelled`
- Validates KM range matches selected type
- Returns error if mismatch: `"KM travelled (75) does not match hq_allowance: 0-50 KM"`
- Stores both fields in database

---

## 🎯 User Flow

### Step 1: Select Work Location Type
Agent sees 3 options, each with full description and KM range
```
⭕ HQ Allowance
   Local field work from home base (0-50 KM)

⭕ Ex HQ Allowance
   Day trips to nearby cities (50-150 KM)

⭕ Outstation Allowance
   Multi-city work with overnight stays (150+ KM)
```

### Step 2: Enter KM Travelled
Once type is selected, KM field appears with validation:
- Must be a number
- Must fit within range for selected type
- Example: If user selects "HQ Allowance" and enters 75 KM, error shows:
  > "KM should be between 0-50 for HQ Allowance"

### Step 3: Fill Expense Details
Fill amounts as before (food, convention, etc.)

### Step 4: Submit
- Frontend validates KM range matches type
- Backend validates again (defense in depth)
- Database enforces constraint
- Expense saved with work location type

---

## ✨ Key Features

| Feature | Frontend | Backend | Database |
|---------|----------|---------|----------|
| **Type Selection** | Radio-style buttons with descriptions | ✓ | ✓ |
| **KM Validation** | Real-time error messages | ✓ | ✓ |
| **Range Enforcement** | 3-level validation | ✓ | ✓ |
| **Data Persistence** | Stored in expense record | Stores & returns | Indexed |
| **Filtering** | Can filter by location type | Ready | Indexed |

---

## 📊 Example API Request

```json
POST /api/tp-expenses
{
  "expenseDate": "2026-04-07",
  "tourPlanId": 123,
  "workLocationType": "ex_hq_allowance",
  "kmTravelled": 75,
  "food": 500,
  "convention": 200,
  "telFax": 100,
  "lodging": 0,
  "sundry": 50,
  "description": "Day trip to nearby district",
  "remarks": "Approved by manager",
  "billAvailable": true
}
```

**Response (Success)**:
```json
{
  "success": true,
  "data": {
    "id": 456,
    "user_id": 6,
    "expense_date": "2026-04-07",
    "work_location_type": "ex_hq_allowance",
    "km_travelled": 75,
    "total_price": 850,
    "status": "pending",
    "created_at": "2026-04-07T10:30:00.000Z"
  }
}
```

**Response (Validation Error)**:
```json
{
  "success": false,
  "error": "KM travelled (200) does not match ex_hq_allowance: 50-150 KM"
}
```

---

## 🔄 Data Retrieval

When fetching expenses, work location type and KM are included:

```json
GET /api/tp-expenses?page=1

{
  "success": true,
  "data": {
    "expenses": [
      {
        "id": 456,
        "user_name": "John Field Agent",
        "expense_date": "2026-04-07",
        "work_location_type": "ex_hq_allowance",
        "km_travelled": 75,
        "food": 500,
        "convention": 200,
        "tel_fax": 100,
        "lodging": 0,
        "sundry": 50,
        "total_price": 850,
        "status": "pending"
      }
    ]
  }
}
```

---

## 🚀 Future Enhancements

1. **Policy Integration**: Apply different salary slabs based on work location type
2. **Manager Dashboard**: Filter expenses by location type for analysis
3. **Approval Workflow**: Different approval rules based on type
4. **Reporting**: Monthly analysis by location type
5. **Auto-Calculation**: Automatically suggest fuel allowance based on KM for Ex-HQ

---

## ✅ Testing Checklist

- [ ] Flutter app compiles without errors
- [ ] Form shows 3 work location type options
- [ ] KM field only appears when type is selected
- [ ] Validation works: Try entering 75 KM for HQ Allowance (should error)
- [ ] Valid entry (e.g., 30 KM for HQ) submits successfully
- [ ] Database stores both `work_location_type` and `km_travelled`
- [ ] Expenses list shows location type info
- [ ] Backend rejects invalid KM ranges

---

## 📋 Database Migration

```
File: 034_tp_expenses_work_location.sql
Tables affected: tp_expenses
Columns added: work_location_type, km_travelled
Indexes added: 2 indexes for filtering
Constraints added: 1 CHECK constraint for KM validation
```

---

**Implementation Complete** ✅  
The expense system now supports work location-based allowance tracking with automatic KM validation!
