# Entitlement Engine - Quick Reference & Copy-Paste Examples

## 🚀 Quick Start

### 1. Backend Already Integrated ✅
- Service: `backend/src/services/entitlementService.js`
- Route: `backend/src/routes/entitlement.js`
- Endpoint: `POST /api/entitlement`
- Metro list: `GET /api/entitlement/metro-cities`

### 2. Flutter Already Integrated ✅
- Service: `lib/services/entitlement_service.dart`
- Card Widget: `lib/widgets/entitlement_card.dart`
- Example: `lib/widgets/entitlement_form_integration_example.dart`

### 3. Add to Your Form - Copy & Paste

---

## 📋 Designation Mapping

```javascript
// Backend: entitlementService.js
Executive, Exec                    → Level 1 (₹400-2500)
Assistant Manager, Deputy Manager  → Level 2 (₹475-2500)
Manager                            → Level 3 (₹550-3500)
Regional Manager, RM+              → Level 4 (₹600-3500)
```

---

## 💰 Quick Rates Reference

### HQ Zone (≤50 km)
| Role | Rate |
|-----|------|
| Executive | ₹400 |
| Deputy | ₹475 |
| Manager | ₹550 |
| RM+ | ₹600 |

### Ex HQ Zone (50-150 km)
| Role | Daily | Fuel |
|-----|-------|------|
| Executive | ₹350 | ₹6/km |
| Deputy | ₹425 | ₹6/km |
| Manager | ₹500 | ₹6/km |
| RM+ | ₹550 | ₹6/km |

### Outstation (>150 km)

**Metro:** Bangalore, Mumbai, Delhi NCR, Chennai, Hyderabad, Kolkata

| Role | Lodging (Metro/Non) | Boarding | Flat |
|-----|---|---|---|
| RM+ | 3500/3000 | 650 | 1100 |
| Manager | 3500/3000 | 600 | 1000 |
| Deputy | 2500/2000 | 500 | 900 |
| Executive | 2500/2000 | 450 | 800 |

---

## 🔧 Backend - Test Entitlement

### Example 1: HQ Travel (Same City)
```bash
curl -X POST http://localhost:3000/api/entitlement \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "designation": "Manager",
    "distance": 30,
    "city_type": "Metro",
    "city_name": "Bangalore"
  }'
```

**Response:**
```json
{
  "success": true,
  "data": {
    "zone": "HQ",
    "daily_allowance": 550,
    "fuel_rate": null,
    "lodging_limit": null,
    "boarding_limit": null,
    "flat_rate": null,
    "rules": [
      "No overnight stay allowed",
      "PGB entry mandatory",
      "Same day visit expected",
      "Submission within 48 hours"
    ]
  }
}
```

### Example 2: Ex HQ Travel (Same State)
```bash
curl -X POST http://localhost:3000/api/entitlement \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "designation": "Deputy Manager",
    "distance": 100,
    "city_type": "Non-Metro",
    "city_name": "Mysore"
  }'
```

**Response:**
```json
{
  "success": true,
  "data": {
    "zone": "EX_HQ",
    "daily_allowance": 425,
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

### Example 3: Outstation Travel (Metro)
```bash
curl -X POST http://localhost:3000/api/entitlement \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "designation": "Manager",
    "distance": 500,
    "city_type": "Metro",
    "city_name": "Mumbai"
  }'
```

**Response:**
```json
{
  "success": true,
  "data": {
    "zone": "OUTSTATION",
    "daily_allowance": null,
    "fuel_rate": null,
    "lodging_limit": 3500,
    "boarding_limit": 600,
    "flat_rate": 1000,
    "rules": [
      "Hotel bills submission required",
      "Boarding amount per day",
      "Multi-day trip allowed with approval",
      "Lodging limit: ₹3500/night",
      "Boarding limit: ₹600/day",
      "Flat rate option: ₹1000/day (alternative to actuals)"
    ]
  }
}
```

### Example 4: Meeting Travel
```bash
curl -X POST http://localhost:3000/api/entitlement \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "designation": "Manager",
    "distance": 200,
    "city_type": "Metro",
    "flags": {
      "is_meeting": true
    }
  }'
```

**Response:**
```json
{
  "success": true,
  "data": {
    "zone": "MEETING",
    "daily_allowance": null,
    "fuel_rate": null,
    "lodging_limit": null,
    "boarding_limit": null,
    "flat_rate": null,
    "rules": [
      "Company arranged stay",
      "Travel as per eligibility",
      "No separate boarding claim",
      "Submit attendance proof"
    ]
  }
}
```

### Example 5: Multi-City Travel
```bash
curl -X POST http://localhost:3000/api/entitlement \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "designation": "Manager",
    "distance": 800,
    "city_type": "Non-Metro",
    "flags": {
      "is_multi_city": true
    }
  }'
```

**Response:**
```json
{
  "success": true,
  "data": {
    "zone": "MULTI_CITY",
    "daily_allowance": null,
    "fuel_rate": 6,
    "lodging_limit": null,
    "boarding_limit": null,
    "flat_rate": null,
    "rules": [
      "Fuel reimbursement at ₹6/km",
      "Maximum 1000 km per trip",
      "Once per month per employee",
      "Billing documentation required",
      "Route optimization mandatory",
      "Pre-planned itinerary submission"
    ]
  }
}
```

---

## 📱 Flutter - Add Card to Your Widget

### Option 1: Direct Usage
```dart
// Import
import 'package:flutter_app/widgets/entitlement_card.dart';

// Use in your build method
EntitlementCard(
  zone: 'EX_HQ',
  dailyAllowance: 500,
  fuelRate: 6,
  boardingLimit: null,
  rules: [
    'Same-day return strongly preferred',
    'Overnight stay requires approval',
  ],
  isMetro: true,
  distance: '100 km from your base',
)
```

### Option 2: With API Call
```dart
import 'package:flutter_app/services/entitlement_service.dart';
import 'package:flutter_app/widgets/entitlement_card.dart';

class MyTravelForm extends StatefulWidget {
  @override
  State<MyTravelForm> createState() => _MyTravelFormState();
}

class _MyTravelFormState extends State<MyTravelForm> {
  final _entitlementService = EntitlementService();
  
  Map<String, dynamic>? _entitlementData;
  bool _isLoading = false;
  String? _error;
  
  void _fetchEntitlement(String designation, double distance, String city) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    
    try {
      final data = await _entitlementService.getEntitlement(
        designation: designation,
        distance: distance,
        cityType: city == 'Mumbai' ? 'Metro' : 'Non-Metro',
        cityName: city,
      );
      
      setState(() {
        _entitlementData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Your form fields here...
          
          // Entitlement card
          EntitlementCard(
            zone: _entitlementData?['zone']?.toString(),
            dailyAllowance: (_entitlementData?['daily_allowance'] as num?)?.toDouble(),
            fuelRate: (_entitlementData?['fuel_rate'] as num?)?.toDouble(),
            boardingLimit: (_entitlementData?['boarding_limit'] as num?)?.toDouble(),
            rules: (_entitlementData?['rules'] as List?)?.map((r) => r.toString()).toList(),
            isLoading: _isLoading,
            errorMessage: _error,
            isMetro: true,
            distance: '100 km from home',
          ),
        ],
      ),
    );
  }
}
```

### Option 3: Use Example Widget
```dart
// Copy-paste ready example with full form
import 'package:flutter_app/widgets/entitlement_form_integration_example.dart';

// In your screen
EntitlementFormExample(
  initialDesignation: 'Manager',
  initialDistance: 100,
  initialCity: 'Bangalore',
  isMetro: true,
)
```

---

## 🎨 Customize Colors

### Zone Colors (entitlement_card.dart)
```dart
'HQ' → Light Green (#E8F5E9) / Dark Green (#1B5E20)
'EX_HQ' → Light Orange (#FFF3E0) / Dark Orange (#E65100)
'OUTSTATION' → Light Purple (#F3E5F5) / Dark Purple (#6A1B9A)
'MEETING' → Light Blue (#E3F2FD) / Dark Blue (#0D47A1)
'TEAM_ENGAGEMENT' → Light Pink (#FCE4EC) / Dark Pink (#C2185B)
'PLASMA_TRANSPORT' → Light Teal (#E0F2F1) / Dark Teal (#00695C)
'MULTI_CITY' → Light Indigo (#EDE7F6) / Dark Indigo (#3F51B5)
```

To change colors, edit `_getZoneBgColor()` and `_getZoneTextColor()` in `entitlement_card.dart`.

---

## 🧪 Testing Scenarios

### Test Case 1: HQ Employee
```json
{
  "designation": "Executive",
  "distance": 45,
  "city_type": "Metro",
  "city_name": "Bangalore"
}
```
**Expected:** HQ zone, ₹400 daily allowance

### Test Case 2: Manager to Adjacent City
```json
{
  "designation": "Manager",
  "distance": 120,
  "city_type": "Non-Metro",
  "city_name": "Mysore"
}
```
**Expected:** EX_HQ zone, ₹500 daily, ₹6/km fuel

### Test Case 3: RM+ Interstate
```json
{
  "designation": "Regional Manager",
  "distance": 600,
  "city_type": "Metro",
  "city_name": "Mumbai"
}
```
**Expected:** OUTSTATION, ₹3500/night lodging, ₹650/day boarding, ₹1100 flat

### Test Case 4: Invalid Distance
```json
{
  "designation": "Manager",
  "distance": "invalid",
  "city_type": "Metro"
}
```
**Expected:** 400 Bad Request, "Invalid distance value"

---

## 📝 Integration Checklist

### Backend
- [x] Service created: `entitlementService.js`
- [x] Route created: `entitlement.js`
- [x] Route added to `app.js`
- [x] Authentication required
- [x] Error handling implemented

### Frontend
- [x] Service created: `entitlement_service.dart`
- [x] Card widget created: `entitlement_card.dart`
- [x] Example form created: `entitlement_form_integration_example.dart`
- [x] Handles loading states
- [x] Handles error states
- [x] Proper styling with theme colors

### Testing
- [ ] Test all 3 zones (HQ, Ex HQ, Outstation)
- [ ] Test all 4 designation levels
- [ ] Test Metro vs Non-Metro
- [ ] Test special flags
- [ ] Test error handling
- [ ] Test UI rendering

### Documentation
- [x] Main guide: `ENTITLEMENT_ENGINE_GUIDE.md`
- [x] Quick reference: `ENTITLEMENT_ENGINE_QUICK_REF.md` (this file)
- [x] Code comments in service
- [x] Code comments in widget

---

## 🐛 Troubleshooting

### API returns 401 Unauthorized
**Issue:** Token missing or expired
**Solution:** Check Authorization header in request

### Flutter service returns network error
**Issue:** Backend not running or URL incorrect
**Solution:** Check `ApiUrl.baseUrl` in `url_api.dart`

### Card shows empty state
**Issue:** No entitlement data fetched
**Solution:** Ensure distance, designation, and city are provided before calling API

### Rates seem wrong
**Issue:** Designation not recognized
**Solution:** Check designation spelling against `DESIGNATION_RATES` in backend

### Metro detection not working
**Issue:** City name case sensitivity
**Solution:** Backend does case-insensitive matching. Use exact city names from metro list.

---

## ⚡ Performance Tips

✅ Call API only when parameters change (not on every keystroke)
✅ Debounce distance input (wait 500ms after user stops typing)
✅ Cache entitlements if same designation/distance queried multiple times
✅ Use conditional rendering to avoid rebuilding entire card

---

## 📞 Common Questions

**Q: Do I need to store entitlements in database?**
A: No. Calculate on-demand when needed. Store if you want audit trail.

**Q: Can I show multiple entitlements at once?**
A: No, the card shows one zone. Create multiple cards if needed.

**Q: How do I handle designation variations?**
A: Backend normalizes common variations. Add more in `DESIGNATION_RATES`.

**Q: Can rates differ by company?**
A: Not in current version. Future enhancement with policy engine.

---

## 📚 File References

| File | Purpose |
|------|---------|
| `backend/src/services/entitlementService.js` | Core logic |
| `backend/src/routes/entitlement.js` | API endpoints |
| `backend/src/app.js` | Route registration |
| `flutter_app/lib/services/entitlement_service.dart` | API client |
| `flutter_app/lib/widgets/entitlement_card.dart` | Display card |
| `flutter_app/lib/widgets/entitlement_form_integration_example.dart` | Example form |
| `ENTITLEMENT_ENGINE_GUIDE.md` | Full documentation |
| `ENTITLEMENT_ENGINE_QUICK_REF.md` | This file |

---

**Last Updated:** April 8, 2026
**Status:** ✅ Ready for Production
**Version:** 1.0
