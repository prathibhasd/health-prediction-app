# Location-Based Login Implementation for PlasmaGen 2026

## ✅ What Has Been Done

### 1. **Created Location Service** (`core/services/location_service.dart`)
- Smart location fetching with 3-tier fallback system
- Precision gate: Waits up to 10s for accurate location (≤20m)
- One-shot fallback: Gets immediate location (6s timeout)
- Stream fallback: Waits for first stream update (8s timeout)
- In-memory caching with configurable TTL (default 2 minutes)
- Detailed debug logging for troubleshooting

**Key Functions:**
- `ensureLocationAccess()` - Requests GPS service & permission
- `fetchLocation()` - Gets GPS location with fallbacks
- `clearLocationCache()` - Clears cached location
- `resetLocationService()` - Resets service state

### 2. **Updated Dependencies** (pubspec.yaml)
Added:
```yaml
permission_handler: ^11.4.4
```

Existing:
- `location: ^5.0.3` ✅
- `firebase_messaging: ^15.1.3` ✅
- `shared_preferences: ^2.3.0` ✅
- `http: ^1.2.0` ✅

### 3. **Integrated Location into Login** (`features/auth/login_page.dart`)
**Changes:**
- Import location service
- Added `_currentLocation` and `_isLocationEnabled` fields
- Updated `login()` method to:
  1. Fetch location BEFORE API call (with permission requests)
  2. Include location in API body if available
  3. Save location coordinates to SharedPreferences after successful login
  4. Handle location denial gracefully (doesn't block login)

**New Flow:**
```
1. User enters username/password
2. Click Login button
3. System requests location permission (if not granted)
4. Fetch GPS coordinates (with fallbacks)
5. Send login API with location data
6. On success → Save location coords to SharedPreferences
7. Navigate to Dashboard
```

---

## 📋 Remaining Configuration Steps

### Step 1: Update Android Manifest
**File:** `android/app/src/main/AndroidManifest.xml`

Add location permissions (add these BEFORE `</manifest>`):
```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.INTERNET" />
```

### Step 2: Update Android Build Configuration
**File:** `android/app/build.gradle`

Ensure `targetSdkVersion` is at least 33 (for Android 13+ compatibility):
```gradle
android {
    compileSdkVersion 34
    defaultConfig {
        targetSdkVersion 34
        // ... rest of config
    }
}
```

### Step 3: Update iOS Info.plist
**File:** `ios/Runner/Info.plist`

Add location descriptions (open in Xcode or text editor):
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs your location to check in at work and track field activities.</string>

<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>This app needs your location to check in at work and track field activities.</string>

<key>NSLocationAlwaysUsageDescription</key>
<string>This app needs your location to check in at work and track field activities.</string>
```

**Alternative (iOS 14+):** Add `NSLocationWhenInUseUsageDescription` at minimum.

### Step 4: Install Dependencies
Run in project root:
```bash
flutter pub get
```

### Step 5: Test the Implementation

**Debug Output:** Check console for location logs:
```
📍 [LocationService] Checking location access...
✅ GPS service already enabled
📋 Current permission status: PermissionStatus.granted
⏳ Starting precision gate (max 10s)...
📍 New best location: accuracy=15.3m
👍 Good sample #1
... (repeats for samples)
✅ Precision gate SUCCESS: lat=X.XXX, lng=Y.YYY
📍 Location saved to SharedPreferences
```

---

## 🔧 Backend API Integration

### Option 1: Include Location in Login API
Modify backend `/auth/login` endpoint to accept:
```json
{
  "username": "user@example.com",
  "password": "password123",
  "latitude": 12.9716,
  "longitude": 77.5946
}
```

**Backend can then:**
- Store login location for audit trail
- Validate location against allowed zones
- Send location data to field operations dashboard

### Option 2: Separate Check-In API
Keep login simple, use separate check-in API after dashboard loads:
```dart
// In dashboard_page.dart or similar
Future<void> checkInWithLocation() async {
  final prefs = await SharedPreferences.getInstance();
  final latitude = prefs.getDouble('login_latitude');
  final longitude = prefs.getDouble('login_longitude');
  
  await ApiService.post('/field/checkin', {
    'latitude': latitude,
    'longitude': longitude,
    'timestamp': DateTime.now().toIso8601String(),
  });
}
```

---

## 📊 Location Data Storage

After successful login, location is saved to SharedPreferences:
```dart
prefs.setDouble('login_latitude', location.latitude);
prefs.setDouble('login_longitude', location.longitude);
```

**Retrieve elsewhere:**
```dart
final prefs = await SharedPreferences.getInstance();
double? latitude = prefs.getDouble('login_latitude');
double? longitude = prefs.getDouble('login_longitude');
```

---

## 🎯 Key Features

| Feature | Status | Details |
|---------|--------|---------|
| GPS Permission Request | ✅ | Auto-requests at login |
| Service Enabled Check | ✅ | Prompts user to enable GPS |
| Precision Gate | ✅ | Waits for accurate location (≤20m) |
| Fallback System | ✅ | One-shot → Stream → Cached |
| Caching | ✅ | 2-min TTL by default |
| Error Handling | ✅ | Doesn't block login if denied |
| Debug Logging | ✅ | Detailed console output |
| Location Persistence | ✅ | Saved to SharedPreferences |

---

## 🚀 Usage Examples

### Example 1: Use Cached Location
```dart
final location = await loc_service.fetchLocation();
if (location != null) {
  print('Lat: ${location.latitude}, Lng: ${location.longitude}');
}
```

### Example 2: Force Fresh Location
```dart
final location = await loc_service.fetchLocation(forceFresh: true);
```

### Example 3: Custom Timeouts
```dart
final location = await loc_service.fetchLocation(
  firstFixTimeout: const Duration(seconds: 4),
  streamTimeout: const Duration(seconds: 6),
  maxCacheAge: const Duration(minutes: 5),
);
```

### Example 4: Clear Cache
```dart
loc_service.clearLocationCache();
```

---

## ⚠️ Permission Dialog Flow

**Android 12+:**
```
1. User taps Login
2. System shows: "Allow location?"
   - [Allow All] - Gets precise GPS
   - [Allow only while using] - Gets GPS only during app use
   - [Deny] - No location (login still succeeds)
```

**iOS 13+:**
```
1. User taps Login
2. System shows: "Allow access to location?"
   - [Allow Once] - One-time access
   - [Allow While Using App] - During app usage
   - [Don't Allow] - No location (login still succeeds)
```

---

## 🐛 Debugging

**Enable verbose logging:**
All `print()` statements are already in place. Watch console for:
- 📍 Location updates
- 🔐 Permission requests
- ⏱️ Timeout handling
- ✅ Success/failure states

**Common Issues:**

| Issue | Solution |
|-------|----------|
| "Location permission denied" | Update AndroidManifest.xml + iOS Info.plist |
| "GPS service is OFF" | User enables GPS in device settings |
| "Getting null location" | Ensure you're outdoors with clear sky (GPS needs signal) |
| "Timeout" | Increase `firstFixTimeout` or `streamTimeout` |

---

## 📱 Next Steps

1. ✅ Run `flutter pub get` to download permission_handler
2. ✅ Update Android & iOS manifests
3. ✅ Test on physical device (simulator GPS can be unreliable)
4. ✅ Verify location permissions show up
5. ✅ Check console logs for location data
6. ✅ Confirm location saved to SharedPreferences
7. ✅ Implement backend integration (if needed)

---

## 🔗 References

- **Location Package**: https://pub.dev/packages/location
- **Permission Handler**: https://pub.dev/packages/permission_handler
- **Android Location**: https://developer.android.com/training/location
- **iOS Location**: https://developer.apple.com/documentation/corelocation
