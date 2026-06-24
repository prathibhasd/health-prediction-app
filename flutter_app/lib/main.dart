/*import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/services/fcm_service.dart';
import 'core/network/api_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'models/entitlement_model.dart';
import 'models/policy_model.dart';
import 'router.dart';
import 'services/policy_cache_service.dart';
import 'services/policy_validation_service.dart';
import 'firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';

// ── Background FCM handler (must be top-level) ────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  /*await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );*/

  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyDferzaFLSrnXizCiv5W0BsKyLy7L7p_XQ',
      appId: '1:176537056817:web:96a368e00cde0143ab8710',
      messagingSenderId: '176537056817',
      projectId: 'plasmagen-2026',
      authDomain: 'plasmagen-2026.firebaseapp.com',
      storageBucket: 'plasmagen-2026.firebasestorage.app',
    ),
  );

  final type = message.data['type'] as String? ?? '';
  if (type == 'POLICY_UPDATE') {
    await PolicyCacheService().init();
    await PolicyCacheService().fetchAndCache();
  }
}

// ── Navigator key (shared with FcmService for in-app navigation) ──────────────
final _navigatorKey = GlobalKey<NavigatorState>();

// ─────────────────────────────────────────────────────────────────────────────

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ── API Service Initialization ──────────────────────────────────────────────
  await ApiService.init();

  // ── Firebase ────────────────────────────────────────────────────────────────
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);

  // ── Hive ────────────────────────────────────────────────────────────────────
  await Hive.initFlutter();
  Hive.registerAdapter(PolicyModelAdapter()); // typeId 10
  Hive.registerAdapter(EntitlementModelAdapter()); // typeId 11
  Hive.registerAdapter(ValidationResultAdapter()); // typeId 12

  // ── Policy cache ────────────────────────────────────────────────────────────
  // Opens the Hive box and loads whatever was cached from last session.
  await PolicyCacheService().init();

  // ── Startup: decide initial route ───────────────────────────────────────────
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('pg_token');
  final loggedIn = token != null && token.isNotEmpty;

  // If logged in, fetch a fresh policy (or reuse cache if offline).
  // We capture the result so we can show a blocking error screen if there is
  // no cache at all and the network is unavailable.
  bool policyReady = PolicyCacheService().getActivePolicy() != null;
  if (loggedIn && !policyReady) {
    policyReady = await PolicyCacheService().fetchAndCache();
  }

  runApp(PlasmaGenApp(
    loggedIn: loggedIn,
    policyReady: policyReady,
  ));

  // ── FCM (after runApp so context / navigator are available) ─────────────────
  if (loggedIn) {
    unawaited(FcmService().init(_navigatorKey));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PlasmaGenApp
// ─────────────────────────────────────────────────────────────────────────────

class PlasmaGenApp extends StatelessWidget {
  final bool loggedIn;
  final bool policyReady;

  const PlasmaGenApp({
    super.key,
    required this.loggedIn,
    required this.policyReady,
  });

  @override
  Widget build(BuildContext context) {
    // If the user is logged in but no policy is available (no network + no
    // cache), show a blocking error screen instead of the router.
    if (loggedIn && !policyReady) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _PolicyUnavailableScreen(),
      );
    }

    return MaterialApp.router(
      title: 'PlasmaGen 2026',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: AppRouter.router,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _PolicyUnavailableScreen
// Shown when: logged in + no network + no Hive cache (rare cold-start).
// ─────────────────────────────────────────────────────────────────────────────

class _PolicyUnavailableScreen extends StatefulWidget {
  @override
  State<_PolicyUnavailableScreen> createState() => _PolicyUnavailableScreenState();
}

class _PolicyUnavailableScreenState extends State<_PolicyUnavailableScreen> {
  bool _retrying = false;
  String? _error;

  Future<void> _retry() async {
    setState(() {
      _retrying = true;
      _error = null;
    });
    final ok = await PolicyCacheService().fetchAndCache();
    if (!mounted) return;
    if (ok) {
      // Restart the full app with the policy now available.
      runApp(const PlasmaGenApp(loggedIn: true, policyReady: true));
    } else {
      setState(() {
        _retrying = false;
        _error = 'Still unavailable. Check your connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.cloud_off_rounded, size: 36, color: AppColors.warning),
                ),
                const SizedBox(height: 24),
                Text(
                  'Could not load policy',
                  style: AppTypography.title2.copyWith(fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Your expense policy is not available.\n'
                  'Check your connection and tap Retry.',
                  style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: AppTypography.footnote.copyWith(color: AppColors.danger), textAlign: TextAlign.center),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _retrying ? null : _retry,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _retrying
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Retry', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}*/
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'router.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization failed: $e');
    // Continue anyway - app can work without Firebase for now
  }

  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('pg_token');
  final loggedIn = token != null && token.isNotEmpty;

  runApp(PlasmaGenApp(loggedIn: loggedIn));
}

class PlasmaGenApp extends StatelessWidget {
  final bool loggedIn;
  const PlasmaGenApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'PlasmaGen 2026',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: AppRouter.router,
    );
  }
}
