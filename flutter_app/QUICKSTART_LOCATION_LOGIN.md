# 🎯 Quick Start: Location Login for PlasmaGen 2026

## ✅ Already Completed

### 1. **Created Location Service** 
📁 `lib/core/services/location_service.dart` - Ready to use!

**Features:**
- ✅ 3-tier fallback for location fetching
- ✅ Precision gate (waits for accurate GPS ≤20m)
- ✅ Smart caching with 2-min TTL
- ✅ Debug logging built-in

### 2. **Updated Dependencies**
📋 `pubspec.yaml` - Added `permission_handler: ^11.4.4`

### 3. **Integrated into Login**
📁 `lib/features/auth/login_page.dart` - Modified to:
- ✅ Fetch location before API call
- ✅ Request GPS permissions at login
- ✅ Include location in API body (optional)
- ✅ Save location to SharedPreferences

### 4. **Native Permissions Already Set**
✅ `android/app/src/main/AndroidManifest.xml` - Location permissions present
✅ `ios/Runner/Info.plist` - Location descriptions present

---

## 🚀 3 Steps to Get Running

### Step 1: Install Dependencies
```bash
cd flutter_app
flutter pub get
```

### Step 2: Run on Device (Not Simulator)
```bash
flutter run
```

⚠️ **Important:** Use a **physical device** for testing. Simulator GPS can be unreliable.

### Step 3: Test Login Flow
1. Open app
2. Enter test credentials
3. Tap **Login** button
4. **Observe:**
   - Permission dialog appears → Tap "Allow"
   - Console shows location logs (📍 symbols)
   - Dashboard loads with location saved

---

## 📊 What the Code Does

```
User Login Screen
        ↓
 [Click Login]
        ↓
Request GPS Permission
        ↓
Fetch GPS Coordinates (3-tier system)
   ├─ Try: Wait 10s for accurate location (≤20m)
   ├─ Fallback: One-shot location (6s timeout)
   └─ Fallback: First stream update (8s timeout)
        ↓
Send to Backend: POST /auth/login
   {
     "username": "...",
     "password": "...",
     "latitude": 12.9716,
     "longitude": 77.5946
   }
        ↓
On Success:
   ├─ Save auth token
   ├─ Save location to SharedPreferences
   └─ Navigate to Dashboard
        ↓
On Failure:
   └─ Show error message
```

---

## 🔧 Backend Integration

### Option A: Include Location in Login (Default)
Backend receives location in login request:
```json
POST /auth/login
{
  "username": "user@example.com",
  "password": "pass",
  "latitude": 12.9716,
  "longitude": 77.5946
}
```

**If your backend doesn't expect this**, modify `login_page.dart` line 35-38:
```dart
final loginData = {
  'username': username,
  'password': password,
  // Remove: 'latitude', 'longitude'
};
```

### Option B: Separate Check-In API
If you have a dedicated check-in endpoint, use location after login:
```dart
// In dashboard_page.dart
final prefs = await SharedPreferences.getInstance();
double? lat = prefs.getDouble('login_latitude');
double? lng = prefs.getDouble('login_longitude');

await ApiService.post('/field/checkin', {
  'latitude': lat,
  'longitude': lng,
});
```

---

## 📱 Console Debugging

You'll see logs like:
```
📍 [LocationService] Checking location access...
✅ GPS service already enabled
📋 Current permission status: PermissionStatus.granted
⏳ Starting precision gate (max 10s)...
📍 New best location: accuracy=15.3m
👍 Good sample #1
✅ Precision gate SUCCESS: lat=12.9716, lng=77.5946
📍 Location saved to SharedPreferences
```

---

## 🎮 Usage in Other Screens

After login, retrieve saved location:
```dart
import 'package:shared_preferences/shared_preferences.dart';

// Get login location
final prefs = await SharedPreferences.getInstance();
double? latitude = prefs.getDouble('login_latitude');
double? longitude = prefs.getDouble('login_longitude');

print('Login was at: $latitude, $longitude');
```

Or fetch fresh location anytime:
```dart
import 'package:location/location.dart';
import 'package:plasmagen_2026/core/services/location_service.dart' as loc_service;

// Fresh location
LocationData? currentLocation = await loc_service.fetchLocation(forceFresh: true);

// Use it
if (currentLocation != null) {
  print('Current: ${currentLocation.latitude}, ${currentLocation.longitude}');
}
```

---

## ⚙️ Customization

### Change Precision Threshold
In `lib/core/services/location_service.dart`:
```dart
// Line 15: Change accuracy requirement
const double _TARGET_ACC_M = 20.0; // Change 20 to desired meters
```

### Change Wait Times
```dart
// Line 16: Max time to wait for accurate location
const Duration _PRECISION_WAIT = Duration(seconds: 10);

// Line 40: One-shot timeout
Duration firstFixTimeout = const Duration(seconds: 6),

// Line 41: Stream timeout  
Duration streamTimeout = const Duration(seconds: 8),
```

### Change Cache Duration
```dart
// In login_page.dart or any location call:
LocationData? loc = await loc_service.fetchLocation(
  maxCacheAge: const Duration(minutes: 5), // Changed from 2 min
);
```

---

## ✨ Key Features Summary

| Feature | Behavior |
|---------|----------|
| **Permission Prompt** | Shows at login (UX-friendly) |
| **GPS Accuracy** | Waits for ≤20m accuracy (configurable) |
| **Fallback System** | 3-tier: precision → one-shot → stream |
| **Caching** | 2-min TTL (configurable) |
| **Location Denial** | Login still succeeds (graceful fallback) |
| **Debug Output** | Console logs with 📍 🔐 ⏱️ ✅ symbols |
| **Mobile Support** | iOS 13+ and Android 6+ |

---

## ❓ FAQ

**Q: Why use location service at login?**
A: Captures user's work location on day start, good for field verification.

**Q: What if user denies location?**
A: Login still succeeds, location fields remain empty.

**Q: Does this work on simulator?**
A: Yes, but GPS is simulated. Use physical device for real coordinates.

**Q: Can I use location elsewhere?**
A: Yes! Service can be called anytime: `fetchLocation()`

**Q: How often should I fetch location?**
A: Use cache when possible (2-min TTL), call `forceFresh: true` for new data.

---

## 📚 Full Documentation
See `LOCATION_LOGIN_SETUP.md` for comprehensive guide with:
- Backend integration examples
- Permission flow diagrams
- Debugging troubleshooting
- API configuration options
