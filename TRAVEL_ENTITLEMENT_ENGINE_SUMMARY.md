# Travel Entitlement Engine — Implementation Summary

## Overview
The **Travel Entitlement Engine** calculates and displays travel entitlements dynamically based on:
- User designation (role/job title)
- Distance traveled (one-way in KM)
- Destination city type (Metro vs Non-Metro)

The system automatically determines the travel zone and computes corresponding allowances, fuel rates, and boarding limits.

---

## Architecture

### Backend (Node.js)

#### 1. Entitlement Service
**File:** `backend/src/services/entitlementService.js`

**Exports:**
- `getEntitlement({ designation, distance, city_type, city_name, flags })` — Main calculator
- `determineZone(distance)` — Determines HQ/EX_HQ/OUTSTATION
- `isMetroCity(cityType, cityName)` — Validates city classification
- `getNormalizedDesignation(designation)` — Maps designation to level

**Logic:**

```
Distance Zones:
├── 0–50 KM      → HQ
├── 51–150 KM    → EX_HQ
└── 150+ KM      → OUTSTATION

Designation Levels:
├── Level 1      → Executive, Exec
├── Level 2      → Deputy Manager, Assistant Manager, Assistant
├── Level 3      → Manager
└── Level 4      → Regional Manager, RM+

Entitlement Rates (by zone + designation + city type)
```

---

#### 2. API Route
**File:** `backend/src/routes/entitlement.js`

**Endpoint:** `POST /api/entitlement`

**Request Body:**
```json
{
  "designation": "Manager",
  "distance": 120,
  "city_type": "Metro",
  "city_name": "Bangalore",
  "flags": {
    "is_meeting": false,
    "is_team_engagement": false,
    "is_plasma_transport": false,
    "is_multi_city": false
  }
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "zone": "EX_HQ",
    "daily_allowance": 500,
    "fuel_rate": 6,
    "lodging_limit": null,
    "boarding_limit": null,
    "flat_rate": null,
    "rules": [
      "Same-day return strongly preferred",
      "Overnight stay requires advance approval",
      "PGB or receipt submission required",
      "Fuel reimbursement at ₹6/km"
    ]
  }
}
```

---

### Frontend (Flutter)

#### 1. Models

**File:** `flutter_app/lib/models/entitlement_card_model.dart`

```dart
EntitlementCardModel {
  zone: String,
  dailyAllowance: double?,
  fuelRate: double?,
  lodgingLimit: double?,
  boardingLimit: double?,
  flatRate: double?,
  rules: List<String>,
  isLoading: bool,
  errorMessage: String?
}
```

---

#### 2. Widget

**File:** `flutter_app/lib/widgets/entitlement_card.dart`

**Features:**
- Displays entitlement data in a styled card
- Color-coded zone badges (green=HQ, orange=EX_HQ, purple=OUTSTATION)
- Conditional field display based on zone type
- Loading and error state handling
- Bullet-point rules section
- Responsive layout matching app theme

**Usage:**
```dart
EntitlementCard(
  zone: 'EX_HQ',
  dailyAllowance: 500,
  fuelRate: 6,
  boardingLimit: null,
  rules: ['Rule 1', 'Rule 2'],
  isLoading: false,
  errorMessage: null,
  isMetro: true,
  distance: '120 km'
)
```

---

#### 3. API Integration

**File:** `flutter_app/lib/core/network/api_service.dart`

**New Method:**
```dart
static Future<Map<String, dynamic>> getEntitlement({
  required String designation,
  required double distance,
  required String cityType,
  String? cityName,
})
```

---

#### 4. TP Expense Form Integration

**File:** `flutter_app/lib/pages/tp_expenses/add_tp_expense_page.dart`

**State Variables Added:**
```dart
String? _entitlementZone;
double? _entitlementDailyAllowance;
double? _entitlementFuelRate;
double? _entitlementLodgingMetro;
double? _entitlementLodgingNonMetro;
double? _entitlementBoarding;
double? _entitlementFlatRate;
List<String> _entitlementRules = [];
bool _entitlementLoading = false;
String? _entitlementError;
```

**Methods Added:**
- `_loadEntitlements()` — Fetches entitlements from API when inputs change

**Triggers:**
- Distance (KM) input changes → `_loadEntitlements()`
- City type (Metro/Non-Metro) selection changes → `_loadEntitlements()`
- City selection changes → `_loadEntitlements()`

**Display:**
- EntitlementCard widget shown below city selection when city is selected
- Shows loading indicator while fetching
- Shows error message if API fails
- Displays all relevant entitlements based on zone

---

## User Flow

1. **User fills TP expense form:**
   - Selects work location type (HQ/Ex-HQ/Outstation)
   - Selects Metro/Non-Metro city type
   - Selects specific city
   - Enters KM traveled

2. **On each input change:**
   - System calls `/api/entitlement` with designation (from user profile) + distance + city type
   - Backend calculates travel zone and corresponding entitlements
   - EntitlementCard updates dynamically

3. **EntitlementCard displays:**
   - Travel zone badge (color-coded)
   - Relevant allowances (daily, fuel, lodging, boarding, flat rate)
   - Rules and guidelines for that entitlement

---

## Entitlement Rules by Zone

### HQ (0–50 KM)
- **Daily Allowance:** ₹400–600 (based on designation)
- **Fuel Rate:** None
- **Lodging:** Not allowed
- **Rules:**
  - No overnight stay allowed
  - PGB entry mandatory
  - Same day visit expected
  - Submission within 48 hours

### EX_HQ (51–150 KM)
- **Daily Allowance:** ₹350–550 (based on designation)
- **Fuel Rate:** ₹6/km
- **Lodging:** Not allowed (requires approval)
- **Rules:**
  - Same-day return strongly preferred
  - Overnight stay requires advance approval
  - PGB or receipt submission required
  - Fuel reimbursement at ₹6/km

### OUTSTATION (150+ KM)
- **Lodging Limit:** Metro ₹2500–3500/night, Non-Metro ₹2000–3000/night
- **Boarding & Conveyance:** ₹450–650/day
- **Flat Rate Option:** ₹800–1100/day
- **Rules:**
  - Hotel bills submission required
  - Boarding amount per day
  - Multi-day trip allowed with approval
  - Lodging limits based on city type
  - Flat rate option as alternative to actuals

---

## Data Flow Diagram

```
User fills form
    ↓
[City Selection] → Triggers _loadEntitlements()
[Distance Input] ↓
[City Type]      → API Service.getEntitlement()
                    ↓
                 Backend entitlementService.getEntitlement()
                    ↓
                 Determine Zone (HQ/EX_HQ/OUTSTATION)
                    ↓
                 Calculate Entitlements (rates, rules)
                    ↓
                 Return JSON response
                    ↓
                 Update EntitlementCard UI
```

---

## Error Handling

1. **Missing Inputs:** If distance ≤ 0 or no city selected, card is hidden
2. **API Failures:** Error message displayed in card
3. **Network Issues:** Handled gracefully with error state
4. **Invalid Designation:** Defaults to "Manager" if not available

---

## Configuration

### Designation Mapping
Located in `backend/src/services/entitlementService.js`:

```javascript
const DESIGNATION_RATES = {
  'RM+': { level: 4 },
  'Regional Manager': { level: 4 },
  'Manager': { level: 3 },
  'Deputy Manager': { level: 2 },
  'Assistant Manager': { level: 2 },
  'Executive': { level: 1 },
  // ... more mappings
}
```

### Rate Tables
All rates are hardcoded in `entitlementService.js` in the zone calculation functions:
- `getHQEntitlement(designation)`
- `getExHQEntitlement(designation)`
- `getOutstationEntitlement(designation, isMetro)`

**To modify rates:** Update the rate tables in these functions.

---

## Important Notes

1. **User Designation:** Fetched from SharedPreferences `pg_user` → `role_name` field
   - Fallback to "Manager" if not available
   - Ensure your user profile API stores role_name correctly

2. **City Classification:** Uses `cities.classification` column (added in migration 036)
   - Metro cities: classification = 'metro'
   - Non-metro cities: classification = 'tier2' or null (defaults to tier2)

3. **Metro Cities List:** Hardcoded in `entitlementService.js` METRO_CITIES array
   - Used as reference, but classification column is the source of truth

4. **API Authentication:** Endpoint requires authentication (Bearer token)
   - Token automatically added by ApiService

---

## Testing Checklist

- [ ] Calculate entitlement for HQ (0-50 KM)
- [ ] Calculate entitlement for EX_HQ (51-150 KM)
- [ ] Calculate entitlement for OUTSTATION (150+ KM)
- [ ] Verify Metro vs Non-Metro lodging limits
- [ ] Verify rules display correctly
- [ ] Test error handling (empty inputs, API failure)
- [ ] Test loading state
- [ ] Verify designation mapping works with different roles
- [ ] Test card updates when distance/city changes

---

## Future Enhancements

1. **Special Entitlements:**
   - Add Meeting Travel entitlement type
   - Add Team Engagement handling
   - Add Plasma Transport actuals reimbursement
   - Add Multi-City travel support

2. **UI Improvements:**
   - Add tooltips for rules explanation
   - Show calculated total outstation per day (lodging + boarding)
   - Add comparison view (flat rate vs actual)
   - Add entitlement history/claims against entitlements

3. **Backend Enhancements:**
   - Store user entitlements in database (audit/history)
   - Add policy versioning for historical rates
   - Add location-specific adjustments
   - Add special case overrides per user/department

---

## Files Modified/Created

### Backend
- ✅ `backend/src/services/entitlementService.js` (already existed, fully functional)
- ✅ `backend/src/routes/entitlement.js` (already existed, fully functional)
- ✅ `backend/src/app.js` (route already registered)

### Frontend
- ✅ `flutter_app/lib/models/entitlement_card_model.dart` (created)
- ✅ `flutter_app/lib/widgets/entitlement_card.dart` (already existed, ready to use)
- ✅ `flutter_app/lib/core/network/api_service.dart` (updated with getEntitlement method)
- ✅ `flutter_app/lib/pages/tp_expenses/add_tp_expense_page.dart` (integrated EntitlementCard)

### Database
- ✅ `backend/migrations/036_city_classification.sql` (created, applied)

---

## Summary

The Travel Entitlement Engine is now fully integrated into the TP Expense form. Users will see dynamic entitlement calculations as they fill out their travel details, providing instant feedback on eligibility and limits based on their designation, distance, and destination city type.

The system is modular, reusable, and can be extended to other modules (Tour Plan, Daily Visit Reports, etc.) with minimal changes.
