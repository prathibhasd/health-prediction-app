// lib/services/policy_cache_service.dart
//
// PolicyCacheService — Hive-backed singleton for T&E policy data.
//
// Box name : 'policy_cache'
// Storage  : full policy JSON as a String — no code-generation needed.
//
// Lifecycle:
//   Call PolicyCacheService().init() once during app startup (see main.dart).
//   Call fetchAndCache() after login or when an FCM POLICY_UPDATE arrives.
//
// Offline usage:
//   All synchronous getters read from the in-memory parsed policy after init().
//   isFlatRateAvailable() is the only method that makes a live API call.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_service.dart';
import '../core/services/policy_service.dart' show ApproverRole, CityType;
import '../models/entitlement_model.dart';
import '../models/policy_model.dart';
import '../models/te_claim_model.dart';
import '../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PolicyCacheService
// ─────────────────────────────────────────────────────────────────────────────

class PolicyCacheService {
  // ── Singleton ──────────────────────────────────────────────────────────────
  static final PolicyCacheService _instance = PolicyCacheService._internal();
  factory PolicyCacheService() => _instance;
  PolicyCacheService._internal();

  // ── Hive box ───────────────────────────────────────────────────────────────
  static const String boxName = 'policy_cache';

  // Storage keys inside the box.
  static const String _kRawPolicy = 'policy_raw'; // JSON string
  static const String _kVersion = 'policy_version'; // int
  static const String _kLastSynced = 'policy_synced'; // ISO-8601 string
  static const String _kCompanyName = 'company_name';
  static const String _kDesignation = 'designation';

  static const Duration _staleThreshold = Duration(days: 7);

  Box? _box;

  // In-memory parsed policy (populated in init() / fetchAndCache()).
  Map<String, dynamic>? _policy;

  // ─────────────────────────────────────────────────────────────────────────
  // Lifecycle
  // ─────────────────────────────────────────────────────────────────────────

  /// Opens the Hive box and loads cached policy into memory.
  /// Must be awaited before using any synchronous accessor.
  Future<void> init() async {
    _box ??= await Hive.openBox(boxName);
    _loadFromBox();
  }

  void _loadFromBox() {
    final raw = _box?.get(_kRawPolicy) as String?;
    if (raw == null) return;
    try {
      _policy = jsonDecode(raw) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[PolicyCacheService] corrupt cache: $e');
      _policy = null;
    }
  }

  /// Safely extracts version from various possible response formats.
  /// Handles: int, num, string, or nested object with 'version' field.
  int _extractVersion(dynamic versionRaw) {
    if (versionRaw is int) return versionRaw;
    if (versionRaw is num) return versionRaw.toInt();
    if (versionRaw is String) return int.tryParse(versionRaw) ?? 0;
    if (versionRaw is Map<String, dynamic>) {
      return _extractVersion(versionRaw['version'] ?? 0);
    }
    return 0;
  }

  Box get _b {
    assert(_box != null, 'PolicyCacheService.init() must be awaited before use');
    return _box!;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // fetchAndCache
  // ─────────────────────────────────────────────────────────────────────────

  /// Fetches GET /policy/active and persists the result in the Hive box.
  /// Returns true on success, false if the network request failed.
  Future<bool> fetchAndCache() async {
    await init();
    try {
      final prefs = await SharedPreferences.getInstance();
      final userRaw = prefs.getString('pg_user');
      if (userRaw == null) return false;

      final user = jsonDecode(userRaw) as Map<String, dynamic>;
      final companyId = (user['companyId'] ?? user['company_id'])?.toString();
      final desigId = (user['designationId'] ?? user['designation_id'])?.toString();

      final params = <String, String>{};
      if (companyId != null) params['company_id'] = companyId;
      if (desigId != null) params['designation_id'] = desigId;

      final res = await ApiService.get(
        UrlApi.policyActive,
        queryParams: params.isEmpty ? null : params,
      );

      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>? ?? res;
        final versionRaw = data['version'];
        final version = _extractVersion(versionRaw);
        final now = DateTime.now().toIso8601String();

        await _b.put(_kRawPolicy, jsonEncode(data));
        await _b.put(_kVersion, version);
        await _b.put(_kLastSynced, now);

        final companyName = (user['companyName'] ?? user['company_name'] ?? '').toString();
        final desigName = (user['designationName'] ?? user['designation_name'] ?? user['designation'] ?? '').toString();
        if (companyName.isNotEmpty) await _b.put(_kCompanyName, companyName);
        if (desigName.isNotEmpty) await _b.put(_kDesignation, desigName);

        _policy = data;
        debugPrint('[PolicyCacheService] cached v$version');
        return true;
      }
    } catch (e) {
      debugPrint('[PolicyCacheService] fetchAndCache error: $e');
    }
    return false;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Read accessors
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns the full cached policy map, or null if the cache is empty.
  Map<String, dynamic>? getActivePolicy() => _policy;

  /// Returns the cached policy wrapped in [PolicyModel], or null.
  PolicyModel? getPolicyModel() {
    final p = _policy;
    if (p == null) return null;
    return PolicyModel.fromJson(p).withSyncTime(_lastSyncedDate());
  }

  /// Integer version number of the cached policy, or null.
  int? getPolicyVersion() => _box?.get(_kVersion) as int?;

  /// Human-readable company name stored during last sync.
  String get cachedCompanyName => (_box?.get(_kCompanyName) as String?) ?? '';

  /// Human-readable designation stored during last sync.
  String get cachedDesignation => (_box?.get(_kDesignation) as String?) ?? '';

  // ─────────────────────────────────────────────────────────────────────────
  // isStale
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns true when the last successful sync was more than 7 days ago,
  /// or when the cache has never been populated.
  bool isStale() {
    final d = _lastSyncedDate();
    if (d == null) return true;
    return DateTime.now().difference(d) > _staleThreshold;
  }

  DateTime? _lastSyncedDate() {
    final raw = _box?.get(_kLastSynced) as String?;
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // getZoneForKm
  // ─────────────────────────────────────────────────────────────────────────

  /// Maps a one-way trip distance [km] to a [ClaimZone] using the cached
  /// policy thresholds.  Falls back to 50 km / 150 km if no policy loaded.
  ClaimZone getZoneForKm(double km) {
    final hqMax = (_policy?['hq_max_km'] as num?)?.toDouble() ?? 50.0;
    final exHqMax = (_policy?['ex_hq_max_km'] as num?)?.toDouble() ?? 150.0;
    if (km <= hqMax) return ClaimZone.hq;
    if (km <= exHqMax) return ClaimZone.exHq;
    return ClaimZone.outstation;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // getEntitlement
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns an [EntitlementModel] for [designationId] in [zone], optionally
  /// refined by [cityType] (affects lodging limit selection).
  EntitlementModel getEntitlement(
    ClaimZone zone,
    String designationId, {
    CityType cityType = CityType.tier2,
  }) {
    final allowance = _findAllowanceRule(designationId, zone);
    final lodging = _findLodgingRule(designationId, cityType);

    final hqRate =
        (allowance?['hq_daily_rate'] as num?)?.toDouble() ?? (allowance?['hq_rate'] as num?)?.toDouble() ?? 0.0;
    final exHqRate =
        (allowance?['ex_hq_daily_rate'] as num?)?.toDouble() ?? (allowance?['ex_hq_rate'] as num?)?.toDouble() ?? 0.0;
    final fuelRate = (allowance?['fuel_rate_per_km'] as num?)?.toDouble();

    final effectiveDa = zone == ClaimZone.hq ? hqRate : exHqRate;

    return EntitlementModel(
      zone: zone,
      oneWayKm: 0,
      dailyAllowance: effectiveDa,
      daHalfDay: effectiveDa / 2,
      incidentalPerDay: 0,
      fuelRate: zone != ClaimZone.hq ? fuelRate : null,
      lodgingLimitMetro: _safeDouble(lodging?['metro_lodging']),
      lodgingLimitNonMetro: _safeDouble(lodging?['non_metro_lodging']),
      boardingLimit: (_safeDouble(lodging?['breakfast']) ?? 0) +
          (_safeDouble(lodging?['lunch']) ?? 0) +
          (_safeDouble(lodging?['dinner']) ?? 0),
      isSundayWarning: false,
      hasTourPlan: false,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // getLodgingLimit
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns the hotel stay limit per night for [designationId] at
  /// [cityType].  Returns 0 if no policy or no matching rule found.
  double getLodgingLimit(String designationId, CityType cityType) {
    final lodging = _findLodgingRule(designationId, cityType);
    if (lodging == null) return 0;
    final key = (cityType == CityType.metro || cityType == CityType.tier1) ? 'metro_lodging' : 'non_metro_lodging';
    return _safeDouble(lodging[key]) ?? 0;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // isExpenseTypeAllowed
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns true when [expenseType] (e.g. 'FUEL') is marked active in the
  /// cached policy.  Returns true optimistically when no policy is loaded.
  bool isExpenseTypeAllowed(String designationId, String expenseType) {
    final types = (_policy?['expense_types'] as List?) ?? [];
    for (final t in types.cast<Map<String, dynamic>>()) {
      final code = (t['code'] ?? '').toString().toUpperCase();
      final isActive = t['is_active'] as bool? ?? true;
      if (code == expenseType.toUpperCase()) return isActive;
    }
    return true; // not in list → allowed by default
  }

  // ─────────────────────────────────────────────────────────────────────────
  // getApprovalChain
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns the ordered list of [ApproverRole]s for [expenseType].
  /// Falls back to the catch-all 'ALL' workflow if no exact match exists.
  List<ApproverRole> getApprovalChain(String expenseType) {
    final workflows = (_policy?['approval_workflows'] as List?) ?? [];

    final matching = workflows.cast<Map<String, dynamic>>().where((w) {
      final code = (w['expense_type_code'] ?? w['expenseTypeCode'] ?? 'ALL').toString().toUpperCase();
      return code == expenseType.toUpperCase() || code == 'ALL';
    }).toList();

    if (matching.isEmpty) return [];

    final wf = matching.first;
    final chain = <ApproverRole>[];
    final l1 = (wf['level1_role'] ?? wf['level1Role'])?.toString();
    final l2 = (wf['level2_role'] ?? wf['level2Role'])?.toString();

    if (l1 != null && l1.isNotEmpty) chain.add(ApproverRole(level: 1, roleName: l1));
    if (l2 != null && l2.isNotEmpty) chain.add(ApproverRole(level: 2, roleName: l2));
    return chain;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // isFlatRateAvailable  (async — requires network)
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns true if the flat-rate allowance has NOT been used this [month]
  /// ('YYYY-MM').  Optimistic on network error (returns true).
  Future<bool> isFlatRateAvailable(String employeeId, String month) async {
    try {
      final res = await ApiService.get(
        UrlApi.expensesFlatRateUsed,
        queryParams: {'employee_id': employeeId, 'month': month},
      );
      if (res['success'] == true) {
        return !(res['data']?['used'] as bool? ?? false);
      }
    } catch (e) {
      debugPrint('[PolicyCacheService] isFlatRateAvailable error: $e');
    }
    return true;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Private helpers
  // ─────────────────────────────────────────────────────────────────────────

  Map<String, dynamic>? _findAllowanceRule(
    String designationId,
    ClaimZone zone,
  ) {
    final rules = (_policy?['allowance_rules'] as List?) ?? [];
    for (final r in rules.cast<Map<String, dynamic>>()) {
      final id = (r['designation_id'] ?? r['designation'] ?? '').toString();
      final name = (r['designation_name'] ?? r['designation'] ?? '').toString();
      if (id == designationId || name == designationId) return r;
    }
    return rules.isNotEmpty ? rules.first as Map<String, dynamic> : null;
  }

  Map<String, dynamic>? _findLodgingRule(
    String designationId,
    CityType cityType,
  ) {
    final rules = (_policy?['lodging_rules'] as List?) ?? [];
    for (final r in rules.cast<Map<String, dynamic>>()) {
      final id = (r['designation_id'] ?? r['designation'] ?? '').toString();
      final name = (r['designation_name'] ?? r['designation'] ?? '').toString();
      if (id == designationId || name == designationId) return r;
    }
    return rules.isNotEmpty ? rules.first as Map<String, dynamic> : null;
  }

  static double? _safeDouble(dynamic v) => v == null ? null : (v as num?)?.toDouble();
}
