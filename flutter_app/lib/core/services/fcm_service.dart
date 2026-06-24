// lib/core/services/fcm_service.dart
//
// FcmService — Firebase Cloud Messaging integration.
//
// Call FcmService().init(navigatorKey) once in main() after Firebase.init.
// The service handles:
//   - Foreground messages (shows a snack-bar / in-app banner)
//   - Background/terminated messages (handled by the top-level handler)
//   - Notification tap → navigate to the relevant screen
//
// Message types (payload 'type' field):
//   POLICY_UPDATE          → PolicyCacheService.fetchAndCache()
//   APPROVAL_REQUEST       → navigate to /approvals
//   AIR_BOOKING_CONFIRMED  → navigate to /expenses/air-ticket/:id
//   NEW_APPROVAL_DECISION  → navigate to /expense/:id/status

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../services/policy_cache_service.dart';

// ── Background message handler ───────────────────────────────────────────────
// Must be a top-level (non-anonymous) function.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  debugPrint('[FCM BG] type=${message.data['type']} id=${message.messageId}');
  final type = message.data['type'] as String? ?? '';
  if (type == 'POLICY_UPDATE') {
    await PolicyCacheService().init();
    await PolicyCacheService().fetchAndCache();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FcmService
// ─────────────────────────────────────────────────────────────────────────────

class FcmService {
  static final FcmService _instance = FcmService._internal();
  factory FcmService() => _instance;
  FcmService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  // NavigatorKey provided by main() so the service can push routes.
  GlobalKey<NavigatorState>? _navigatorKey;

  // ── Callback hooks — set by screens that want live refresh ───────────────
  /// Called when type == APPROVAL_REQUEST and the approvals screen is open.
  VoidCallback? onApprovalRequest;
  /// Called when type == NEW_APPROVAL_DECISION and status screen is open.
  /// Receives claimId for filtering.
  void Function(String claimId)? onApprovalDecision;

  // ─────────────────────────────────────────────────────────────────────────
  // init
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> init(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;

    // Register top-level background handler.
    FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

    // Request permission (iOS / web).
    await _fcm.requestPermission(
      alert:       true,
      badge:       true,
      sound:       true,
      provisional: false,
    );

    // Foreground messages.
    FirebaseMessaging.onMessage.listen(_handleForeground);

    // Notification tap while app is in background (but not terminated).
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // Notification tap when app was terminated.
    final initial = await _fcm.getInitialMessage();
    if (initial != null) _handleTap(initial);

    // Persist FCM token for server-side push.
    final token = await _fcm.getToken();
    if (token != null) _onTokenRefresh(token);
    _fcm.onTokenRefresh.listen(_onTokenRefresh);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Handlers
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _handleForeground(RemoteMessage message) async {
    final type = message.data['type'] as String? ?? '';
    debugPrint('[FCM FG] type=$type');

    switch (type) {
      case 'POLICY_UPDATE':
        await PolicyCacheService().fetchAndCache();
        _showBanner(
          title: message.notification?.title ?? 'Policy updated',
          body:  message.notification?.body  ?? 'Your expense policy has been refreshed.',
          icon:  Icons.policy_outlined,
        );

      case 'APPROVAL_REQUEST':
        onApprovalRequest?.call();
        _showBanner(
          title: message.notification?.title ?? 'Approval required',
          body:  message.notification?.body  ?? 'An expense is waiting for your approval.',
          icon:  Icons.approval_outlined,
          onTap: () => _navigate('/approvals'),
        );

      case 'AIR_BOOKING_CONFIRMED':
        final requestId = message.data['request_id'] as String? ?? '';
        _showBanner(
          title: message.notification?.title ?? 'Air ticket booked',
          body:  message.notification?.body  ?? 'Your ticket has been confirmed.',
          icon:  Icons.airplane_ticket_outlined,
          onTap: () => _navigate('/expenses/air-ticket/$requestId',
              extra: {'request_id': requestId}),
        );

      case 'NEW_APPROVAL_DECISION':
        final claimId = message.data['claim_id'] as String? ?? '';
        onApprovalDecision?.call(claimId);
        _showBanner(
          title: message.notification?.title ?? 'Claim updated',
          body:  message.notification?.body  ?? 'Your claim status has changed.',
          icon:  Icons.check_circle_outline,
          onTap: () => _navigate('/expense/$claimId/status',
              extra: claimId),
        );
    }
  }

  void _handleTap(RemoteMessage message) {
    final type = message.data['type'] as String? ?? '';
    debugPrint('[FCM TAP] type=$type');

    switch (type) {
      case 'APPROVAL_REQUEST':
        _navigate('/approvals');

      case 'AIR_BOOKING_CONFIRMED':
        final requestId = message.data['request_id'] as String? ?? '';
        _navigate('/expenses/air-ticket/$requestId',
            extra: {'request_id': requestId});

      case 'NEW_APPROVAL_DECISION':
        final claimId = message.data['claim_id'] as String? ?? '';
        _navigate('/expense/$claimId/status', extra: claimId);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────────

  void _navigate(String path, {Object? extra}) {
    final nav = _navigatorKey?.currentState;
    if (nav == null) return;
    // Use pushNamed-style via the app's router context when available.
    nav.context.findAncestorStateOfType<NavigatorState>();
    // Fallback: push a MaterialPageRoute — the GoRouter will handle deeplinks
    // when the app is already running.
    nav.pushNamed(path, arguments: extra);
  }

  void _showBanner({
    required String   title,
    required String   body,
    required IconData icon,
    VoidCallback?     onTap,
  }) {
    final ctx = _navigatorKey?.currentContext;
    if (ctx == null) return;
    ScaffoldMessenger.of(ctx).showMaterialBanner(
      MaterialBanner(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 14)),
            Text(body,
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
          ],
        ),
        leading: Icon(icon, color: const Color(0xFF1A56DB)),
        backgroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(ctx).hideCurrentMaterialBanner();
              onTap?.call();
            },
            child: const Text('View'),
          ),
          TextButton(
            onPressed: () =>
                ScaffoldMessenger.of(ctx).hideCurrentMaterialBanner(),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  Future<void> _onTokenRefresh(String token) async {
    debugPrint('[FCM] token refresh — stored in DashboardPage prefs key');
    // DashboardPage already writes fcm_token / fcm_token_updated to
    // SharedPreferences on every launch. We only need to flag the update.
    // No direct SharedPreferences write here — DashboardPage owns that key.
    debugPrint('[FCM] new token: ${token.substring(0, 12)}…');
  }
}
