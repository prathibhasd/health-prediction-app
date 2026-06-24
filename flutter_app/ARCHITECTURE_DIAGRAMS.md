# Architecture & Data Flow Diagrams

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     Login Screen (login_page.dart)              │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │  Username & Password Input                              │   │
│  │  [Login Button] → submitLogin()                         │   │
│  └──────────────────────────────────────────────────────────┘   │
└────────────────────────────┬────────────────────────────────────┘
                             │
                    ┌────────▼────────┐
                    │  Location       │
                    │  Service        │
                    │  fetchLocation()│
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
         ┌────▼────┐   ┌─────▼────┐   ┌───▼────┐
         │Precision│   │One-Shot  │   │Stream  │
         │Gate     │   │Fallback  │   │Fallback│
         │(10s)    │   │(6s)      │   │(8s)    │
         └────┬────┘   └─────┬────┘   └───┬────┘
              │              │            │
              └──────────────┼────────────┘
                             │
                    ┌────────▼────────┐
                    │  GPS Location   │
                    │  Coordinates    │
                    │  Cached         │
                    └────────┬────────┘
                             │
            ┌────────────────▼─────────────────┐
            │  API Request: POST /auth/login   │
            │  {                               │
            │    "username": "...",            │
            │    "password": "...",            │
            │    "latitude": 12.9716,          │
            │    "longitude": 77.5946          │
            │  }                               │
            └────────────────┬─────────────────┘
                             │
            ┌────────────────▼──────────────────┐
            │  Backend Response                 │
            │  {                                │
            │    "success": true,               │
            │    "token": "jwt_token",          │
            │    "user": {...}                  │
            │  }                                │
            └────────────────┬──────────────────┘
                             │
    ┌────────────────────────┼────────────────────────┐
    │                        │                        │
    ▼                        ▼                        ▼
┌─────────────┐  ┌──────────────────┐  ┌────────────────────┐
│Save Token   │  │Save User Info    │  │Save Location to    │
│SharedPrefs  │  │SharedPreferences │  │SharedPreferences   │
│             │  │                  │  │login_latitude      │
│             │  │pg_user: JSON     │  │login_longitude     │
└─────────────┘  └──────────────────┘  └────────────────────┘
    │                    │                        │
    └────────────────────┼────────────────────────┘
                         │
                    ┌────▼─────┐
                    │Dashboard  │
                    │(Navigate) │
                    └───────────┘
```

---

## Location Fetching State Machine

```
START
  │
  ├─→ [Check if cached & fresh?]
  │        YES → Return cached location
  │        NO ↓
  │
  ├─→ [Request Permission]
  │        DENIED → Return null/cached
  │        GRANTED ↓
  │
  ├─→ [PRECISION GATE - 10 seconds]
  │   ┌─ Get one-shot location (6s timeout)
  │   ├─ Stream location updates
  │   ├─ Track best accuracy sample
  │   ├─ Wait for 3 good samples (≤20m)
  │   └─ Stop when timer expires or condition met
  │        SUCCESS → Return location, Cache it
  │        TIMEOUT ↓
  │
  ├─→ [ONE-SHOT FALLBACK - 6 seconds]
  │        SUCCESS → Return location, Cache it
  │        TIMEOUT ↓
  │
  └─→ [STREAM FALLBACK - 8 seconds]
       SUCCESS → Return first location, Cache it
       TIMEOUT → Return cached or null

END
```

---

## Component Interactions

```
┌─────────────────────────────────────────────────────────┐
│              Login Page Logic                           │
│  (lib/features/auth/login_page.dart)                  │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  1. User Input (username, password)                    │
│        ↓                                                │
│  2. Fetch Location                                      │
│        ↓                                                │
│  3. Prepare API Body                                    │
│        ↓                                                │
│  4. API Service POST                                    │
│        ↓                                                │
│  5. Save Token + User + Location                        │
│        ↓                                                │
│  6. Navigate to Dashboard                              │
└─────────────────────────────────────────────────────────┘
         │
         │  imports
         ↓
┌─────────────────────────────────────────────────────────┐
│              Location Service                           │
│  (lib/core/services/location_service.dart)             │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ensureLocationAccess()                                │
│    ├─ Check GPS service enabled                        │
│    ├─ Request permission if needed                     │
│    └─ Return success/failure                           │
│                                                         │
│  fetchLocation()                                       │
│    ├─ Check cache validity                            │
│    ├─ Run 3-tier fallback system                      │
│    ├─ Update cache                                     │
│    └─ Return LocationData or null                      │
│                                                         │
│  clearLocationCache()                                  │
│    └─ Reset cached location                           │
└─────────────────────────────────────────────────────────┘
         │
         │  uses
         ↓
┌─────────────────────────────────────────────────────────┐
│              Native Packages                            │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  location: ^5.0.3                                       │
│    ├─ location.serviceEnabled()                        │
│    ├─ location.requestService()                        │
│    ├─ location.hasPermission()                         │
│    ├─ location.requestPermission()                     │
│    ├─ location.getLocation()                           │
│    └─ location.onLocationChanged                       │
│                                                         │
│  permission_handler: ^11.4.4                            │
│    └─ Used as fallback (optional)                      │
└─────────────────────────────────────────────────────────┘
```

---

## Data Flow: Login with Location

```
┌──────────────────────────────────────────────────────────┐
│ CLIENT SIDE                                              │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  Login Screen                                            │
│     │                                                    │
│     ├─ username: "john@example.com"                     │
│     ├─ password: "secret123"                            │
│     └─ [Click Login]                                     │
│          │                                               │
│          ├─→ LocationService.fetchLocation()            │
│          │        │                                      │
│          │        ├─→ Android: Check GPS + Permission   │
│          │        ├─→ iOS: Request LocationManager       │
│          │        │                                      │
│          │        └─→ Return:                            │
│          │             ├─ latitude: 12.9716             │
│          │             ├─ longitude: 77.5946            │
│          │             └─ accuracy: 15.3m               │
│          │                                               │
│          ├─→ ApiService.post('/auth/login', {           │
│          │      username,                               │
│          │      password,                               │
│          │      latitude,                               │
│          │      longitude                               │
│          │   })                                          │
│          │        │                                      │
└──────────┼────────┼──────────────────────────────────────┘
           │        │
           │        │ HTTP POST
           │        │
┌──────────┼────────▼──────────────────────────────────────┐
│ SERVER SIDE                                              │
├──────────┼───────────────────────────────────────────────┤
│          │                                               │
│          ├─→ Backend: POST /auth/login                   │
│          │     {                                         │
│          │       "username": "john@example.com",         │
│          │       "password": "secret123",                │
│          │       "latitude": 12.9716,                    │
│          │       "longitude": 77.5946                    │
│          │     }                                         │
│          │                                               │
│          ├─→ Validate credentials                        │
│          ├─→ Check location (optional)                   │
│          ├─→ Generate JWT token                          │
│          └─→ Response:                                   │
│               {                                          │
│                 "success": true,                         │
│                 "token": "eyJhbGciOi...",                │
│                 "data": {                                │
│                   "user": {                              │
│                     "id": 123,                           │
│                     "name": "John Doe",                  │
│                     "role": "field_agent"                │
│                   }                                      │
│                 }                                        │
│               }                                          │
└──────────────────────────────────────────────────────────┘
           │
           │ HTTP Response
           │
┌──────────▼──────────────────────────────────────────────┐
│ CLIENT SIDE (Continued)                                 │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  ├─→ Save token to ApiService                            │
│  ├─→ Save user to SharedPreferences                      │
│  ├─→ Save location to SharedPreferences:                 │
│  │     ├─ login_latitude: 12.9716                        │
│  │     └─ login_longitude: 77.5946                       │
│  │                                                       │
│  └─→ Navigate to Dashboard                              │
│       │                                                   │
│       └─→ Dashboard can access:                          │
│            ├─ prefs.getDouble('login_latitude')         │
│            ├─ prefs.getDouble('login_longitude')        │
│            └─ Send to backend check-in API if needed    │
│                                                          │
└──────────────────────────────────────────────────────────┘
```

---

## Class Hierarchy

```
location package
├─ Location
│  ├─ serviceEnabled()
│  ├─ requestService()
│  ├─ hasPermission()
│  ├─ requestPermission()
│  ├─ changeSettings()
│  ├─ getLocation() → Future<LocationData>
│  ├─ onLocationChanged → Stream<LocationData>
│  └─ cancelListener()
│
└─ LocationData
   ├─ latitude: double?
   ├─ longitude: double?
   ├─ accuracy: double?
   ├─ altitude: double?
   ├─ heading: double?
   ├─ speed: double?
   ├─ time: int?
   ├─ isMocked: bool?
   └─ speedAccuracy: double?

LoginPage (StatefulWidget)
├─ _LoginPageState
│  ├─ usernameController
│  ├─ passwordController
│  ├─ _currentLocation: LocationData?
│  ├─ _isLocationEnabled: bool
│  ├─ login(): Future<void>
│  └─ build(): Widget
│
└─ LoginView (StatefulWidget)
   └─ UI components

location_service.dart
├─ location: Location (singleton)
├─ _cached: LocationData?
├─ _cachedAt: DateTime?
├─ _ready: bool
├─ ensureLocationAccess(): Future<bool>
├─ fetchLocation(): Future<LocationData?>
├─ clearLocationCache(): void
└─ resetLocationService(): void
```

---

## API Contract

### Request Format
```json
POST /auth/login
Content-Type: application/json

{
  "username": "string",
  "password": "string",
  "latitude": 12.9716,      // Optional: Include if location available
  "longitude": 77.5946      // Optional: Include if location available
}
```

### Response Format
```json
{
  "success": true,
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "data": {
    "user": {
      "id": 123,
      "name": "John Doe",
      "role": "field_agent",
      "email": "john@example.com"
    }
  }
}
```

### Error Response
```json
{
  "success": false,
  "error": "Invalid credentials"
}
```

---

## Caching Strategy

```
Cache Timeline:

T=0s     Login starts → Fetch location
         └─ Check: Is cache fresh? NO
         └─ Request GPS permission
         
T=1-10s  Location fetching in progress
         └─ Precision gate running
         └─ Stream & one-shot competing
         
T=10s    Location fetched: lat=12.97, lng=77.59
         └─ Cache it with timestamp T=10s
         
T=11s    Save to SharedPreferences
         └─ "login_latitude": 12.97
         └─ "login_longitude": 77.59
         
T=12s-120s  Cache is FRESH
            └─ If fetchLocation() called again
            └─ Return cached value immediately ✅
         
T=130s   Cache is STALE (2+ min old)
         └─ If fetchLocation() called
         └─ Fetch fresh GPS location
```

---

## Error Handling Flow

```
Login Error → Show ErrorMessage
             │
             ├─→ "Please enter username and password"
             │   (Empty field validation)
             │
             ├─→ "Permission denied. You can still try login again"
             │   (Location permission denied)
             │
             └─→ "Invalid user credentials. Try again!!!"
                 (Backend rejection)

Location Error → Handle Gracefully
                │
                ├─→ GPS service OFF
                │   └─ Prompt user to enable GPS
                │   └─ Can still login without location
                │
                ├─→ Permission denied
                │   └─ Login succeeds without location
                │   └─ Location fields = null
                │
                └─→ GPS timeout
                    └─ Use fallback (one-shot/stream)
                    └─ If all fail → use cached value
```
