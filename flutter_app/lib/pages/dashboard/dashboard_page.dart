import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:location/location.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/services/location_background_manager.dart';
import '../../url_api.dart';
import 'dashboard_view.dart';

/// Dashboard logic layer — owns all state, API calls, and SharedPreferences
/// reads for the dashboard. Never imports Flutter UI widgets directly.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  // ── User session ──────────────────────────────────────────────────
  String _userId = '';
  int _roleId = 0;
  String _userName = '';
  String? _profilePicUrl;

  // ── Stats ─────────────────────────────────────────────────────────
  bool _isLoadingStats = true;
  String? _statsError;
  int _bloodBanksCount = 0;
  int _warehousesCount = 0;
  int _agentsCount = 0;
  int _sourcingVisitsCount = 0;
  int _collectionVisitsCount = 0;
  // Trend data (percentages)
  double _sourcingTrendPercent = 0.0;
  double _collectionTrendPercent = 0.0;
  double _totalVisitsTrendPercent = 0.0;

  // ── Check-in ──────────────────────────────────────────────────────
  bool _isCheckedIn = false;
  bool _isCheckingInOut = false;
  DateTime? _checkInTime;
  Timer? _checkInTimer;

  // ── Tour-plan guard ───────────────────────────────────────────────
  /// True when the server confirms a tour plan exists for today.
  bool _tpExistsToday = false;

  // ── Non-field work ────────────────────────────────────────────────
  bool _isNonFieldWork = false;
  bool _isSavingNonFieldWork = false;

  // ─────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _checkInTimer?.cancel();
    super.dispose();
  }

  // ── Initialisation ────────────────────────────────────────────────

  Future<void> _init() async {
    await _loadUserData();
    await Future.wait([
      _fetchStats(),
      _checkTodayTourPlan(),
      _checkTodayStatus(),
      _updateFcmTokenIfNeeded(),
    ]);
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('pg_user');
    if (userStr == null) return;

    final user = jsonDecode(userStr) as Map<String, dynamic>;
    final checkedIn = prefs.getBool('tracking_active') ?? false;
    final checkInTimeMs = prefs.getInt('check_in_time_ms');

    if (!mounted) return;
    setState(() {
      _userId = (user['userId'] ?? user['id'] ?? user['user_id'] ?? '').toString();
      _roleId = int.tryParse((user['roleId'] ?? user['role_id'] ?? user['role'] ?? 0).toString()) ?? 0;
      _userName = (user['userName'] ?? user['name'] ?? user['username'] ?? '').toString();
      _profilePicUrl = (user['profilePicUrl'] ?? user['profile_pic_url'] ?? user['avatar'])?.toString();

      _isCheckedIn = checkedIn;
      _isNonFieldWork = prefs.getBool('is_non_field_work') ?? false;

      if (checkedIn && checkInTimeMs != null) {
        _checkInTime = DateTime.fromMillisecondsSinceEpoch(checkInTimeMs);
        _startCheckInTimer();
      }
    });
  }

  /// Asks the server whether the current user has a tour plan for today.
  Future<void> _checkTodayTourPlan() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final res = await ApiService.get(
      UrlApi.tourPlans,
      queryParams: {'date': today, 'userId': _userId},
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      final hasPlans = data is List
          ? data.isNotEmpty
          : (data is Map && int.tryParse((data['total'] ?? data['count'] ?? 0).toString())! > 0);
      setState(() => _tpExistsToday = hasPlans);
    }
    // On network error we leave _tpExistsToday = false; the dialog will fire.
  }

  Future<void> _fetchStats() async {
    if (!mounted) return;
    setState(() {
      _isLoadingStats = true;
      _statsError = null;
    });

    final result = await ApiService.get('/dashboard/stats');
    if (!mounted) return;

    if (result['success'] == true || result.containsKey('bloodBanksCount')) {
      final data = (result['data'] as Map<String, dynamic>?) ?? result;
      setState(() {
        _bloodBanksCount = (data['bloodBanksCount'] ?? 0) as int;
        _warehousesCount = (data['warehousesCount'] ?? 0) as int;
        _agentsCount = (data['agentsCount'] ?? 0) as int;
        _sourcingVisitsCount = (data['sourcingVisitsCount'] ?? 0) as int;
        _collectionVisitsCount = (data['collectionVisitsCount'] ?? 0) as int;
        _sourcingTrendPercent = (data['sourcingTrendPercent'] ?? 0.0) as double;
        _collectionTrendPercent = (data['collectionTrendPercent'] ?? 0.0) as double;
        _totalVisitsTrendPercent = (data['totalVisitsTrendPercent'] ?? 0.0) as double;
        _isLoadingStats = false;
      });
    } else {
      setState(() {
        _statsError = result['error']?.toString() ?? 'Failed to load dashboard stats';
        _isLoadingStats = false;
      });
    }
  }

  Future<void> _updateFcmTokenIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final shouldUpdate = prefs.getBool('fcm_token_updated') ?? false;
    if (!shouldUpdate || _userId.isEmpty) return;
    final token = prefs.getString('fcm_token');
    if (token == null) return;
    final result = await ApiService.post(
      '/fcm/update',
      {'userId': _userId, 'token': token},
      auth: true,
    );
    if (result['success'] == true) await prefs.setBool('fcm_token_updated', false);
  }

  void _startCheckInTimer() {
    _checkInTimer?.cancel();
    _checkInTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {}); // rebuild elapsed time in view
    });
  }

  // ── Check-in flow ─────────────────────────────────────────────────

  Future<void> _handleCheckIn() async {
    if (_isCheckingInOut || _isNonFieldWork) return;

    // ── Step 1: Tour-plan guard ────────────────────────────────────
    if (!_tpExistsToday) {
      _showTourPlanMissingDialog();
      return;
    }

    // ── Step 2: Location disclosure ────────────────────────────────
    final agreed = await _showLocationDisclosureDialog();
    if (agreed != true || !mounted) return;

    setState(() => _isCheckingInOut = true);

    final loc = Location();

    // ── Step 3: GPS service ────────────────────────────────────────
    bool serviceEnabled;
    try {
      serviceEnabled = await loc.serviceEnabled();
      if (!serviceEnabled) serviceEnabled = await loc.requestService();
    } catch (_) {
      serviceEnabled = false;
    }

    if (!serviceEnabled) {
      if (!mounted) return;
      setState(() => _isCheckingInOut = false);
      _showSnackBar('Please enable GPS / Location Services to check in.');
      return;
    }

    // ── Step 4: Location permission ────────────────────────────────
    PermissionStatus permission;
    try {
      permission = await loc.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await loc.requestPermission();
      }
    } catch (_) {
      permission = PermissionStatus.denied;
    }

    if (permission == PermissionStatus.denied || permission == PermissionStatus.deniedForever) {
      if (!mounted) return;
      setState(() => _isCheckingInOut = false);
      _showPermissionDeniedDialog(
        permanent: permission == PermissionStatus.deniedForever,
      );
      return;
    }

    // ── Step 5: Background-permission nudge (non-blocking) ─────────
    // location v5 only exposes granted / grantedLimited / denied / deniedForever.
    // grantedLimited = iOS 14+ reduced-accuracy / "while in use" — nudge user
    // to upgrade to "Allow all the time" for reliable background tracking.
    if (permission == PermissionStatus.grantedLimited) {
      if (!mounted) return;
      await _showBackgroundPermissionDialog();
      if (!mounted) return;
      // Re-check after user may have changed the setting.
      try {
        permission = await loc.hasPermission();
      } catch (_) {}
    }

    // ── Step 6: Show "Fetching location…" loader ───────────────────
    if (!mounted) return;
    _showLocationFetchingDialog();

    // ── Step 7: Fetch coordinates ──────────────────────────────────
    double lat = 0.0, lng = 0.0;
    try {
      await loc.changeSettings(
        accuracy: LocationAccuracy.high,
        interval: 1000,
        distanceFilter: 0,
      );
      final fix = await loc.getLocation().timeout(const Duration(seconds: 15));
      lat = fix.latitude ?? 0.0;
      lng = fix.longitude ?? 0.0;
    } catch (_) {
      if (!mounted) return;
      _dismissDialog();
      setState(() => _isCheckingInOut = false);
      _showSnackBar('Could not get your location. Please try again.');
      return;
    }

    // ── Step 8: Save check-in via API ──────────────────────────────
    await _saveCheckIn(lat, lng);
  }

  /// POSTs check-in data to the server and updates local state on success.
  Future<void> _saveCheckIn(double lat, double lng) async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final result = await ApiService.post(
      UrlApi.attendanceCheckIn,
      {
        'visit_date': today,
        'latitude': lat,
        'longitude': lng,
        'check_in': 1,
      },
      auth: true,
    );

    // Close the "Fetching location…" dialog regardless of outcome.
    _dismissDialog();
    if (!mounted) return;

    if (result['success'] == true) {
      final now = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tracking_active', true);
      await prefs.setInt('check_in_time_ms', now.millisecondsSinceEpoch);
      await prefs.setBool('is_non_field_work', false); // reset non-field work

      // Start background GPS stream.
      await LocationBackgroundManager().start();

      if (!mounted) return;
      setState(() {
        _isCheckedIn = true;
        _checkInTime = now;
        _isCheckingInOut = false;
        _isNonFieldWork = false;
      });
      _startCheckInTimer();
    } else {
      setState(() => _isCheckingInOut = false);
      _showSnackBar(
        result['error']?.toString() ?? 'Check-in failed. Please try again.',
      );
    }
  }

  // ── Check-out ─────────────────────────────────────────────────────

  Future<void> _handleCheckOut() async {
    if (_isCheckingInOut) return;
    setState(() => _isCheckingInOut = true);

    final result = await ApiService.post(
      '/checkout',
      {'userId': _userId},
      auth: true,
    );

    if (!mounted) return;
    if (result['success'] == true) {
      _checkInTimer?.cancel();
      await LocationBackgroundManager().stop();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('tracking_active', false);
      await prefs.remove('check_in_time_ms');

      setState(() {
        _isCheckedIn = false;
        _checkInTime = null;
        _isCheckingInOut = false;
      });
    } else {
      setState(() => _isCheckingInOut = false);
    }
  }

  // ── Non-field work ────────────────────────────────────────────────

  /// Checks server whether today is already marked as non-field work.
  Future<void> _checkTodayStatus() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final res = await ApiService.get(
      UrlApi.nonFieldWork,
      queryParams: {'date': today, 'userId': _userId},
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      final exists = data is Map ? data['non_field_work_exists'] == true : false;
      if (exists) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_non_field_work', true);
        if (mounted) setState(() => _isNonFieldWork = true);
      }
    }
  }

  Future<void> _handleNonFieldWorkPressed() async {
    if (_isSavingNonFieldWork || _isCheckedIn) return;

    // Confirmation dialog.
    final confirmed = await _showNonFieldWorkConfirmDialog();
    if (confirmed != true || !mounted) return;

    setState(() => _isSavingNonFieldWork = true);

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final result = await ApiService.post(
      UrlApi.nonFieldWork,
      {'userId': _userId, 'date': today},
      auth: true,
    );

    if (!mounted) return;
    setState(() => _isSavingNonFieldWork = false);

    final status = result['status']?.toString() ?? (result['success'] == true ? 'success' : 'error');

    if (status == 'success' || result['success'] == true) {
      // Case 1: New entry saved successfully.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_non_field_work', true);
      if (!mounted) return;
      setState(() => _isNonFieldWork = true);
      _showSnackBar('Non-Field Work marked for today.');
    } else if (result['error']?.toString().toLowerCase().contains('tour') == true ||
        result['message']?.toString().toLowerCase().contains('tour') == true) {
      // Case 2: Tour plan conflict.
      _showRedSnackBar(
        'Your Tour plan is already created for that date. '
        'To mark as Non-Field Work, delete your Tour Plan first.',
      );
      if (mounted) context.goNamed('tourPlan');
    } else if (result['already_marked'] == true ||
        result['message']?.toString().toLowerCase().contains('already') == true) {
      // Case 3: Already marked on server — sync local state.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_non_field_work', true);
      if (!mounted) return;
      setState(() => _isNonFieldWork = true);
    } else {
      _showSnackBar(
        result['error']?.toString() ??
            result['message']?.toString() ??
            'Failed to mark Non-Field Work. Please try again.',
      );
    }
  }

  Future<bool?> _showNonFieldWorkConfirmDialog() {
    return showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Mark as Non-Field Work?'),
        content: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'This will mark today as an office / remote work day.\n\n'
            'You will not be able to Check-In for field work once confirmed.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _showRedSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Dialog helpers ────────────────────────────────────────────────

  /// Disclosure that location is collected in the background.
  Future<bool?> _showLocationDisclosureDialog() {
    return showCupertinoDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Location Access & Usage Disclosure'),
        content: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'PlasmaGen collects your location data in the background from the '
            'moment you Check-In until you Check-Out.\n\n'
            'This data is used solely to verify field attendance during work '
            'hours and is not shared with third parties.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('I Understand, Continue'),
          ),
        ],
      ),
    );
  }

  /// Shown when no tour plan exists for today.
  void _showTourPlanMissingDialog() {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Tour Plan Missing'),
        content: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Tour Plan is not created for today!!'),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Shown when location permission is denied or permanently denied.
  void _showPermissionDeniedDialog({required bool permanent}) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Location Permission Required'),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            permanent
                ? 'Location permission has been permanently denied. Please '
                    'open Settings → App → Location and set it to "While Using".'
                : 'Location permission is required to record your check-in. '
                    'Please grant location access when prompted.',
          ),
        ),
        actions: [
          if (permanent)
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Later'),
            ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(permanent ? 'Open Settings' : 'OK'),
          ),
        ],
      ),
    );
  }

  /// Nudges the user to set location to "Allow all the time" (non-blocking).
  Future<void> _showBackgroundPermissionDialog() {
    return showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Background Location Needed'),
        content: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'For accurate attendance tracking, please set location permission '
            'to "Allow all the time" in Settings.\n\n'
            'This ensures your location is recorded throughout your field '
            'work session, even when the app is in the background.',
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Continue Anyway'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Go to Settings'),
          ),
        ],
      ),
    );
  }

  /// Persistent loading dialog shown while fetching GPS fix.
  void _showLocationFetchingDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _LocationFetchingDialog(),
    );
  }

  /// Safely pops the topmost dialog (loader).
  void _dismissDialog() {
    if (mounted) Navigator.of(context, rootNavigator: true).pop();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return DashboardView(
      roleId: _roleId,
      userName: _userName,
      profilePicUrl: _profilePicUrl,
      isLoadingStats: _isLoadingStats,
      statsError: _statsError,
      bloodBanksCount: _bloodBanksCount,
      warehousesCount: _warehousesCount,
      agentsCount: _agentsCount,
      sourcingVisitsCount: _sourcingVisitsCount,
      collectionVisitsCount: _collectionVisitsCount,
      sourcingTrendPercent: _sourcingTrendPercent,
      collectionTrendPercent: _collectionTrendPercent,
      totalVisitsTrendPercent: _totalVisitsTrendPercent,
      isCheckedIn: _isCheckedIn,
      isCheckingInOut: _isCheckingInOut,
      checkInTime: _checkInTime,
      isNonFieldWork: _isNonFieldWork,
      isSavingNonFieldWork: _isSavingNonFieldWork,
      onRefresh: _fetchStats,
      onCheckIn: _handleCheckIn,
      onCheckOut: _handleCheckOut,
      onNonFieldWorkPressed: _handleNonFieldWorkPressed,
      onRetryStats: _fetchStats,
    );
  }
}

// ── _LocationFetchingDialog ───────────────────────────────────────────────────

/// Compact Material dialog shown while the GPS fix is being acquired.
class _LocationFetchingDialog extends StatelessWidget {
  const _LocationFetchingDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(width: 20),
            Text(
              'Fetching location…',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
