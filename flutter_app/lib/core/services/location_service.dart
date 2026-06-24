import 'dart:async';
import 'package:location/location.dart';

/// Location Service for PlasmaGen 2026
/// Handles GPS permission requests and location fetching with precision gates
final Location location = Location();

// In-memory cache
LocationData? _cached;
DateTime? _cachedAt;
bool _ready = false;

// Tunables for precision
const double _TARGET_ACC_M = 20.0; // desired accuracy in meters
const Duration _PRECISION_WAIT = Duration(seconds: 10); // max wait for precise sample
const int _MIN_GOOD_SAMPLES = 3; // ensure we saw a few good samples

/// Ensures location service is enabled and permission is granted.
/// Returns true if user allowed & service is on, false otherwise.
Future<bool> ensureLocationAccess() async {
  print('🔍 [LocationService] Checking location access...');

  // Check if GPS service is enabled
  bool service = await location.serviceEnabled();
  if (!service) {
    print('📍 GPS service is OFF. Requesting user to enable...');
    service = await location.requestService();
    if (!service) {
      print('❌ User refused to enable GPS service');
      return false; // user refused
    }
    print('✅ GPS service enabled');
  } else {
    print('✅ GPS service already enabled');
  }

  // Check permission status
  PermissionStatus perm = await location.hasPermission();
  print('📋 Current permission status: $perm');

  if (perm == PermissionStatus.denied) {
    print('🔐 Permission denied. Requesting permission...');
    perm = await location.requestPermission();
    print('📋 Permission after request: $perm');
  }

  if (perm != PermissionStatus.granted) {
    print('❌ Location permission not granted');
    return false;
  }

  print('✅ Location access fully granted');
  _ready = true;
  return true;
}

/// Fetches GPS location with smart fallbacks and caching.
///
/// Parameters:
///   - maxCacheAge: How long to use cached location (default: 2 minutes)
///   - firstFixTimeout: Timeout for one-shot location (default: 6 seconds)
///   - streamTimeout: Timeout for stream-based location (default: 8 seconds)
///   - forceFresh: Ignore cache and fetch new location
///
/// Returns LocationData if successful, null if permission denied or timeout
Future<LocationData?> fetchLocation({
  Duration maxCacheAge = const Duration(minutes: 2),
  Duration firstFixTimeout = const Duration(seconds: 6),
  Duration streamTimeout = const Duration(seconds: 8),
  bool forceFresh = false,
}) async {
  print('📍 [LocationService] fetchLocation() called...');

  // Ensure access first
  if (!_ready) {
    final ok = await ensureLocationAccess();
    if (!ok) {
      print('❌ Location access denied. Returning cached location.');
      return _cached; // return last known or null
    }
  }

  // Check if cache is still fresh
  final cacheFresh = _cached != null && _cachedAt != null && DateTime.now().difference(_cachedAt!) <= maxCacheAge;

  if (cacheFresh && !forceFresh) {
    print('✅ Using cached location (age: ${DateTime.now().difference(_cachedAt!).inSeconds}s)');
    return _cached;
  }

  // Set best accuracy for location fetching
  await location.changeSettings(
    accuracy: LocationAccuracy.navigation, // high precision on Android/iOS
    interval: 0,
    distanceFilter: 0,
  );

  // ---------- (A) PRECISION GATE: wait briefly for accurate sample ----------
  try {
    print('⏳ Starting precision gate (max ${_PRECISION_WAIT.inSeconds}s)...');
    final completer = Completer<LocationData?>();
    StreamSubscription<LocationData>? sub;
    Timer? timer;

    LocationData? best; // best (lowest accuracy) seen
    int goodCount = 0;

    bool _isGood(LocationData loc) {
      final acc = loc.accuracy ?? 9999.0;
      return loc.latitude != null && loc.longitude != null && acc <= _TARGET_ACC_M;
    }

    void _maybeFinish() {
      if (!completer.isCompleted && best != null && goodCount >= _MIN_GOOD_SAMPLES) {
        print('✅ Precision gate satisfied: accuracy=${best!.accuracy?.toStringAsFixed(1)}m');
        completer.complete(best);
      }
    }

    // Start listening to location stream
    sub = location.onLocationChanged.listen((loc) {
      final acc = loc.accuracy ?? 9999.0;
      if (loc.latitude != null && loc.longitude != null) {
        // track best sample (lowest accuracy)
        if (best == null || (acc < (best!.accuracy ?? 9999.0))) {
          best = loc;
          print('📍 New best location: accuracy=${acc.toStringAsFixed(1)}m');
        }
        if (_isGood(loc)) {
          goodCount++;
          print('👍 Good sample #$goodCount (accuracy=${acc.toStringAsFixed(1)}m)');
          _maybeFinish();
        }
      }
    });

    // Seed with immediate one-shot while stream warms up
    try {
      print('⚡ Getting one-shot location...');
      final one = await location.getLocation().timeout(firstFixTimeout);
      final acc = one.accuracy ?? 9999.0;
      if (one.latitude != null && one.longitude != null) {
        if (best == null || acc < (best!.accuracy ?? 9999.0)) {
          best = one;
        }
        print('📍 One-shot: lat=${one.latitude}, acc=${acc.toStringAsFixed(1)}m');
        if (acc <= _TARGET_ACC_M) {
          goodCount++;
          _maybeFinish();
        }
      }
    } catch (e) {
      print('⚠️ One-shot timeout: $e (stream continues)');
    }

    // Hard stop for precision window
    timer = Timer(_PRECISION_WAIT, () {
      if (!completer.isCompleted) {
        if (best != null) {
          print('⏱️ Precision timeout: returning best (accuracy=${best!.accuracy?.toStringAsFixed(1)}m)');
        } else {
          print('⏱️ Precision timeout: no location yet');
        }
        completer.complete(best);
      }
    });

    final precise = await completer.future;
    await sub.cancel();
    timer.cancel();

    if (precise != null) {
      _cached = precise;
      _cachedAt = DateTime.now();
      print('✅ Precision gate SUCCESS: ${precise.latitude}, ${precise.longitude}');
      return precise;
    }
  } catch (e) {
    print('❌ Precision gate error: $e (falling through)');
  }

  // ---------- (B) FAST ONE-SHOT FALLBACK ----------
  try {
    print('⚡ Fallback: Getting one-shot location...');
    final loc = await location.getLocation().timeout(firstFixTimeout);
    _cached = loc;
    _cachedAt = DateTime.now();
    print('✅ One-shot SUCCESS: ${loc.latitude}, ${loc.longitude}');
    return loc;
  } on TimeoutException {
    print('⏱️ One-shot timeout. Trying stream...');
    // ---------- (C) STREAM FALLBACK ----------
    try {
      print('📡 Fallback: Waiting for first stream update...');
      final loc = await location.onLocationChanged.first.timeout(streamTimeout);
      _cached = loc;
      _cachedAt = DateTime.now();
      print('✅ Stream SUCCESS: ${loc.latitude}, ${loc.longitude}');
      return loc;
    } catch (e) {
      print('❌ Stream timeout: $e');
      return _cached; // return last known or null
    }
  } catch (e) {
    print('❌ One-shot error: $e');
    return _cached; // return last known or null
  }
}

/// Clears the cached location
void clearLocationCache() {
  _cached = null;
  _cachedAt = null;
  print('🗑️ Location cache cleared');
}

/// Resets the ready state (useful for testing or re-initialization)
void resetLocationService() {
  _ready = false;
  clearLocationCache();
  print('🔄 Location service reset');
}
