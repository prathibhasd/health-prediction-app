import 'dart:async';
import 'package:location/location.dart';
import '../network/api_service.dart';

/// Singleton that manages background GPS tracking during a field-work session.
///
/// Lifecycle:
///   [start] → called immediately after a successful check-in.
///   [stop]  → called immediately after a successful check-out.
///
/// While running it streams location every 60 s (or every 30 m of movement,
/// whichever comes first) and posts each fix to the server.
class LocationBackgroundManager {
  // ── Singleton ─────────────────────────────────────────────────────
  static final LocationBackgroundManager _instance =
      LocationBackgroundManager._internal();
  factory LocationBackgroundManager() => _instance;
  LocationBackgroundManager._internal();

  // ── State ─────────────────────────────────────────────────────────
  final Location _location = Location();
  StreamSubscription<LocationData>? _subscription;
  bool _running = false;

  bool get isRunning => _running;

  // ── Public API ────────────────────────────────────────────────────

  /// Enables background mode, shows an Android foreground-service
  /// notification, and starts listening for location updates.
  Future<void> start() async {
    if (_running) return;

    // Lower accuracy & throttle to save battery.
    await _location.changeSettings(
      accuracy: LocationAccuracy.balanced,
      interval: 60000,    // ms between updates
      distanceFilter: 30, // ignore movement < 30 m
    );

    // Android: keeps the process alive with a visible notification.
    await _location.enableBackgroundMode(enable: true);
    await _location.changeNotificationOptions(
      title: 'PlasmaGen – Field Tracking Active',
      subtitle: 'Location is being recorded for field attendance.',
      iconName: '@mipmap/ic_launcher',
      onTapBringToFront: true,
    );

    _subscription = _location.onLocationChanged.listen(
      _onLocationUpdate,
      onError: (_) {}, // swallow stream errors — best-effort tracking
    );
    _running = true;
  }

  /// Cancels the location stream and disables background mode.
  Future<void> stop() async {
    if (!_running) return;
    await _subscription?.cancel();
    _subscription = null;
    await _location.enableBackgroundMode(enable: false);
    _running = false;
  }

  // ── Private ───────────────────────────────────────────────────────

  /// Fire-and-forget: post each location fix to the server.
  void _onLocationUpdate(LocationData data) {
    final lat = data.latitude;
    final lng = data.longitude;
    if (lat == null || lng == null) return;

    // No await — we don't want to block the stream callback.
    ApiService.post(
      '/user-locations',
      {
        'latitude': lat,
        'longitude': lng,
        'accuracy': data.accuracy ?? 0,
        'timestamp': DateTime.now().toIso8601String(),
      },
      auth: true,
    );
  }
}
