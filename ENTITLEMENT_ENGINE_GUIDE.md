# Dynamic Entitlement Engine - Implementation Guide

## Overview

The Dynamic Entitlement Engine calculates and displays travel entitlements based on:
- **Designation** (job title)
- **Travel Distance** (one-way, in km)
- **City Type** (Metro or Non-Metro)
- **Special Flags** (meeting, team engagement, plasma transport, multi-city)

## Architecture

### Backend (Node.js)

**Service**: `/backend/src/services/entitlementService.js`
- Core business logic
- Zone determination
- Rate calculations
- Special case handling

**API Route**: `/backend/src/routes/entitlement.js`
- POST `/api/entitlement` — Calculate entitlements
- GET `/api/entitlement/metro-cities` — List metro cities

**Integration**: Added to `/backend/src/app.js`
```javascript
app.use('/api/entitlement', require('./routes/entitlement'));
```

---

## Travel Zone Logic

### 1. HQ Zone (0–50 KM)

**Daily Allowance by Designation:**
- Executive: ₹400
- Assistant/Deputy Manager: ₹475
- Manager: ₹550
- RM+: ₹600

**Rules:**
- No overnight stays allowed
- PGB entry mandatory
- Same-day visit expected
- Submission within 48 hours

---

### 2. Ex HQ Zone (50–150 KM)

**Daily Allowance by Designation:**
- Executive: ₹350
- Assistant/Deputy Manager: ₹425
- Manager: ₹500
- RM+: ₹550

**Additional Benefits:**
- Fuel: ₹6/km

**Rules:**
- Same-day return strongly preferred
- Overnight stays require approval
- PGB or receipt submission required

---

### 3. Outstation Zone (>150 KM)

**Luggage Limits varying by City Type & Designation:**

#### Metro Cities (Bangalore, Mumbai, Delhi NCR, Chennai, Hyderabad, Kolkata)

| Designation | Lodging | Boarding | Flat Rate |
|---|---|---|---|
| RM+ | ₹3500 | ₹650 | ₹1100 |
| Manager | ₹3500 | ₹600 | ₹1000 |
| Deputy/Assistant | ₹2500 | ₹500 | ₹900 |
| Executive | ₹2500 | ₹450 | ₹800 |

#### Non-Metro Cities

| Designation | Lodging | Boarding | Flat Rate |
|---|---|---|---|
| RM+ | ₹3000 | ₹650 | ₹1100 |
| Manager | ₹3000 | ₹600 | ₹1000 |
| Deputy/Assistant | ₹2000 | ₹500 | ₹900 |
| Executive | ₹2000 | ₹450 | ₹800 |

**Rules:**
- Hotel bills submission required
- Boarding amount per day
- Multi-day trips allowed with approval
- Option to claim flat rate instead of actuals

---

## Special Cases

### Meeting Travel
- **Override:** All standard zone rules
- **Entitlement:** "Company arranged stay"
- **Display:** "Travel as per eligibility"
- **Rules:** No separate boarding claim, submit attendance proof

### Team Engagement
- **Allowance:** ₹500 per head
- **Frequency:** Once per quarter
- **Requirement:** Pre-approval required
- **Support:** Photographs, participant list, agenda
- **Submission:** Within 5 days

### Plasma Transport
- **Type:** Actuals reimbursement
- **Approval:** RM approval required
- **Requirements:**
  - Cool-chain certification mandatory
  - Temperature logs required
  - Direct invoice to company account

### Multi-City Travel
- **Rate:** ₹6/km
- **Limit:** Maximum 1000 km per trip
- **Frequency:** Once per month per employee
- **Requirements:**
  - Billing documentation
  - Route optimization mandatory
  - Pre-planned itinerary submission

---

## Backend API Usage

### POST /api/entitlement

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
      "Overnight stays require approval",
      "PGB or receipt submission required",
      "Fuel reimbursement at ₹6/km"
    ]
  }
}
```

### GET /api/entitlement/metro-cities

**Response:**
```json
{
  "success": true,
  "data": {
    "metro_cities": [
      "Bangalore",
      "Chennai",
      "Delhi NCR",
      "Hyderabad",
      "Kolkata",
      "Mumbai"
    ]
  }
}
```

---

## Flutter Integration

### Services

**File:** `lib/services/entitlement_service.dart`

```dart
final service = EntitlementService();

final entitlement = await service.getEntitlement(
  designation: 'Manager',
  distance: 120,
  cityType: 'Metro',
  cityName: 'Bangalore',
  flags: {
    'is_meeting': false,
    'is_team_engagement': false,
    'is_plasma_transport': false,
    'is_multi_city': false,
  },
);
```

### Widgets

**Main Card:** `lib/widgets/entitlement_card.dart`

Displays:
- Travel zone badge (colored by zone type)
- Daily allowance (if applicable)
- Fuel rate (if applicable)
- Lodging limit (Metro/Non-Metro)
- Boarding & conveyance
- Flat rate option
- Rules & guidelines (bullet list)
- Loading state
- Error state
- Empty state

**Example Usage:**
```dart
EntitlementCard(
  zone: entitlementData['zone'],
  dailyAllowance: entitlementData['daily_allowance']?.toDouble(),
  fuelRate: entitlementData['fuel_rate']?.toDouble(),
  boardingLimit: entitlementData['boarding_limit']?.toDouble(),
  rules: entitlementData['rules'],
  isMetro: true,
  distance: '120 km from home base',
)
```

### Complete Integration Example

**File:** `lib/widgets/entitlement_form_integration_example.dart`

Shows how to:
1. Create form fields (designation, city, distance)
2. Trigger API calls on field changes
3. Display EntitlementCard with results
4. Handle loading/error states
5. Submit the form with entitlement data

---

## Usage Patterns

### Pattern 1: Tour Plan Form
When user creates a tour plan with specific distance:

```dart
// Form has: designation, distance, city
onDistanceChanged: () {
  entitlementService.getEntitlement(
    designation: selectedDesignation,
    distance: formDistance,
    cityType: selectedCity.isMetro ? 'Metro' : 'Non-Metro',
  ).then((ent) {
    setState(() => entitlementData = ent);
  });
}
```

### Pattern 2: Travel Request Form
When user submits a travel request:

```dart
submitRequest: () {
  final ent = await entitlementService.getEntitlement(...);
  // Store entitlement data in request
  submitTravelRequest({
    ...requestData,
    entitlements: ent,
  });
}
```

### Pattern 3: Dashboard Widget
Show user's typical entitlements based on profile:

```dart
// After login, fetch user designation + common travel cities
entitlementService.getEntitlement(
  designation: userProfile.designation,
  distance: 100, // common distance
  cityType: userCity.isMetro ? 'Metro' : 'Non-Metro',
)
```

---

## Code Structure

### Backend File Tree
```
backend/
  src/
    services/
      entitlementService.js        # Core business logic
    routes/
      entitlement.js              # API endpoints
    app.js                         # Updated with route
```

### Flutter File Tree
```
flutter_app/
  lib/
    services/
      entitlement_service.dart    # API service
    widgets/
      entitlement_card.dart       # Display widget
      entitlement_form_integration_example.dart  # Example usage
```

---

## Business Logic Summary

### Designation Hierarchy
```
Level 1: Executive, Exec
Level 2: Assistant Manager, Deputy Manager, Assistant
Level 3: Manager
Level 4: Regional Manager, RM+
```

### Metro Cities (Auto-detected for lodging limits)
- Bangalore
- Chennai
- Delhi NCR
- Hyderabad
- Kolkata
- Mumbai

### Special Flags (Override standard zones)
1. **is_meeting** → Company arranged stay
2. **is_team_engagement** → ₹500/head, once/quarter
3. **is_plasma_transport** → Actuals + RM approval
4. **is_multi_city** → ₹6/km, max 1000 km, once/month

---

## Error Handling

### API Errors
- Missing required fields: 400 Bad Request
- Invalid distance value: 400 Bad Request
- Server error: 500 Internal Server Error

### Flutter Errors
- Network error → errorMessage displayed
- Invalid response → handled gracefully
- Loading state → spinner shown

---

## Performance Considerations

✅ **Lite Service** — No database queries
✅ **Instant Calculation** — JSON returned in <10ms
✅ **Cacheable** — Designations + city type rarely change
✅ **Reusable** — Single endpoint for all forms

---

## Future Enhancements

1. **Policy Exceptions** — Override rules for specific users/companies
2. **Audit Trail** — Log all entitlement calculations
3. **Seasonal Rules** — Different limits in monsoon, peak season
4. **Delegation** — Manager approves team's multi-city requests
5. **Dashboard** — Analytics of entitlement usage

---

## Testing Checklist

### Backend
- [ ] Test HQ zone (distance ≤ 50)
- [ ] Test Ex HQ zone (50 < distance ≤ 150)
- [ ] Test Outstation zone (distance > 150)
- [ ] Test Metro vs Non-Metro lodging differences
- [ ] Test all 4 designation levels
- [ ] Test special flags (meeting, team, plasma, multi-city)
- [ ] Test missing fields (400 error)
- [ ] Test invalid distance (400 error)

### Flutter
- [ ] Entitlement card displays all fields correctly
- [ ] Loading spinner shows during fetch
- [ ] Error message displays on API failure
- [ ] Empty state displays when no data
- [ ] Zone colors & icons match design
- [ ] Rupees formatted correctly
- [ ] Rules bullet list renders properly
- [ ] Form integration works end-to-end

---

## Support & Debugging

### Check Backend Service
```bash
cd backend
node -e "const s = require('./src/services/entitlementService'); console.log(JSON.stringify(s.getEntitlement({designation: 'Manager', distance: 120, city_type: 'Metro'}), null, 2))"
```

### Test API Endpoint
```bash
curl -X POST http://localhost:3000/api/entitlement \
  -H "Content-Type: application/json" \
  -d '{
    "designation": "Manager",
    "distance": 120,
    "city_type": "Metro"
  }'
```

### Check Flutter Service
```dart
final svc = EntitlementService();
final ent = await svc.getEntitlement(
  designation: 'Manager',
  distance: 120,
  cityType: 'Metro',
);
print(ent);
```

---

## FAQ

**Q: How do I add a new designation?**
A: Update `DESIGNATION_RATES` object in `entitlementService.js` with the mapping.

**Q: Can I override rules for specific employees?**
A: Future enhancement — currently not supported. Rules are generated based on zone.

**Q: How often should I cache entitlements?**
A: No caching needed on backend (instant). In Flutter, cache if parameters haven't changed.

**Q: What if a city isn't in the metro list?**
A: Falls back to 'Non-Metro' rates. Update `METRO_CITIES` array to add new metros.

**Q: Can I apply different rates for seasonal travel?**
A: Not in current implementation. Requires adding date logic to service.

---

## API Versioning

**Current Version:** 1.0
- Initial implementation
- Zone-based entitlements
- Special case handling

**Future Versions:**
- 1.1: Add policy exceptions
- 1.2: Add seasonal variations
- 2.0: Refactor with policy engine integration

---

## Contact & Issues

For integration questions or issues:
1. Check this guide
2. Review example code
3. Test API endpoint manually
4. Check server logs
5. Create issue with API request/response

---

**Created:** April 8, 2026
**Status:** Ready for Integration
**Maintenance:** Minimal — only update rates in constants
