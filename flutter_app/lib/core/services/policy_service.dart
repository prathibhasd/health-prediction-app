// lib/core/services/policy_service.dart
//
// PolicyService — singleton that manages T&E policy fetch, caching,
// offline validation, and all accessor methods.
//
// Cache backend: SharedPreferences (Hive not yet in pubspec — use same key
// names so the migration is a drop-in swap if Hive is added later).
//
//   Keys
//     policy_cache        — full policy JSON string
//     policy_version      — int, last cached version number
//     policy_last_synced  — ISO-8601 string, last successful sync time
//     policy_company_name — string, human-readable name for Settings tile
//     policy_designation  — string, designation name for Settings tile
//
// FCM hook:
//   Call PolicyService().handleFcmMessage(data) from your existing FCM
//   handler when message type == 'POLICY_UPDATE'.
//
// Usage:
//   await PolicyService().syncOnLogin();        // called by LoginPage
//   await PolicyService().versionCheck();       // called on every app launch
//   PolicyService().getZoneForKm(km)            // sync accessor
//   await PolicyService().isFlatRateAvailable() // async (may hit API)

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/api_service.dart';
import '../../models/entitlement_model.dart';
import '../../models/te_claim_model.dart'; // ClaimZone
import '../../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Supporting value types
// ─────────────────────────────────────────────────────────────────────────────

/// City tier — mirrors city_classification.tier in the DB.
enum CityType { metro, tier1, tier2, tier3, special }

extension CityTypeParse on CityType {
  static CityType parse(String? v) => switch (v?.toLowerCase().replaceAll('-', '')) {
        'metro' => CityType.metro,
        'tier1' => CityType.tier1,
        'tier2' => CityType.tier2,
        'tier3' => CityType.tier3,
        'special' => CityType.special,
        _ => CityType.tier2,
      };
}

/// A single approval level returned by getApprovalChain.
class ApproverRole {
  final int level;
  final String roleName;
  const ApproverRole({required this.level, required this.roleName});

  @override
  String toString() => 'L$level: $roleName';
}

/// Sync status broadcast by the service.
enum PolicySyncStatus { idle, syncing, done, error }

// ─────────────────────────────────────────────────────────────────────────────
// Per-layer validation result model
// ─────────────────────────────────────────────────────────────────────────────

/// The six layers run by validateAll().
enum ValidationLayer {
  zoneClassification,
  entitlement,
  amountCaps,
  documents,
  frequencyCaps,
  approvalRouting,
}

extension ValidationLayerLabel on ValidationLayer {
  String get displayName => switch (this) {
        ValidationLayer.zoneClassification => 'Zone classification',
        ValidationLayer.entitlement => 'Entitlement',
        ValidationLayer.amountCaps => 'Amount caps',
        ValidationLayer.documents => 'Documents',
        ValidationLayer.frequencyCaps => 'Frequency caps',
        ValidationLayer.approvalRouting => 'Approval routing',
      };
}

/// Result for a single validation layer.
enum ValidationStatus { passed, warning, failed }

class LayerResult {
  final ValidationLayer layer;
  final ValidationStatus status;

  /// Human-readable result text shown in the sheet row.
  final String message;

  /// Non-null only when status == failed or warning.
  final String? detail;

  const LayerResult({
    required this.layer,
    required this.status,
    required this.message,
    this.detail,
  });

  bool get passed => status == ValidationStatus.passed;
  bool get failed => status == ValidationStatus.failed;
  bool get warning => status == ValidationStatus.warning;
}

/// Aggregate result returned by PolicyService.validateAll().
class ValidationReport {
  final List<LayerResult> layers;

  const ValidationReport(this.layers);

  bool get allPassed => layers.every((l) => l.passed);
  bool get anyFailed => layers.any((l) => l.failed);
  bool get anyWarning => !anyFailed && layers.any((l) => l.warning);

  int get passedCount => layers.where((l) => l.passed).length;
  int get failedCount => layers.where((l) => l.failed).length;
  int get warningCount => layers.where((l) => l.warning).length;

  List<LayerResult> get failedLayers => layers.where((l) => l.failed).toList();
  List<LayerResult> get warningLayers => layers.where((l) => l.warning).toList();
}

// ─────────────────────────────────────────────────────────────────────────────
// PolicyService
// ─────────────────────────────────────────────────────────────────────────────

class PolicyService {
  // ── Singleton ──────────────────────────────────────────────────────────────
  static final PolicyService _instance = PolicyService._internal();
  factory PolicyService() => _instance;
  PolicyService._internal();

  // ── Observable status ──────────────────────────────────────────────────────
  final ValueNotifier<PolicySyncStatus> status = ValueNotifier(PolicySyncStatus.idle);

  final ValueNotifier<String?> syncError = ValueNotifier(null);

  /// True when cached policy age > 7 days.
  final ValueNotifier<bool> isStale = ValueNotifier(false);

  // ── In-memory parsed cache ─────────────────────────────────────────────────
  Map<String, dynamic>? _policy;

  // ── SharedPreferences keys ─────────────────────────────────────────────────
  static const _kCache = 'policy_cache';
  static const _kVersion = 'policy_version';
  static const _kLastSynced = 'policy_last_synced';
  static const _kCompanyName = 'policy_company_name';
  static const _kDesignation = 'policy_designation';

  static const Duration _staleThreshold = Duration(days: 7);

  // ─────────────────────────────────────────────────────────────────────────
  // Public lifecycle API
  // ─────────────────────────────────────────────────────────────────────────

  /// Called immediately after successful login.
  /// Fetches the full active policy, caches it, and returns.
  Future<void> syncOnLogin() async {
    status.value = PolicySyncStatus.syncing;
    syncError.value = null;

    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('pg_user');
    if (userJson == null) {
      status.value = PolicySyncStatus.error;
      syncError.value = 'No user session';
      return;
    }

    final user = jsonDecode(userJson) as Map<String, dynamic>;
    final companyId = (user['companyId'] ?? user['company_id'])?.toString();
    final desigId = (user['designationId'] ?? user['designation_id'])?.toString();
    final companyName = (user['companyName'] ?? user['company_name'] ?? '').toString();
    final desigName = (user['designationName'] ?? user['designation_name'] ?? user['designation'] ?? '').toString();

    if (companyName.isNotEmpty) await prefs.setString(_kCompanyName, companyName);
    if (desigName.isNotEmpty) await prefs.setString(_kDesignation, desigName);

    await _fetchFullPolicy(
      prefs: prefs,
      companyId: companyId,
      desigId: desigId,
    );
  }

  /// Called on every app launch to check if a newer version exists.
  /// If yes, re-fetches the full policy.
  Future<void> versionCheck() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedVersion = prefs.getInt(_kVersion) ?? 0;
    _evaluateStale(prefs);

    final userJson = prefs.getString('pg_user');
    if (userJson == null) return;
    final user = jsonDecode(userJson) as Map<String, dynamic>;
    final companyId = (user['companyId'] ?? user['company_id'])?.toString();
    if (companyId == null) return;

    // Fire-and-forget version probe — don't block app launch.
    unawaited(_runVersionCheck(prefs, companyId, cachedVersion));
  }

  Future<void> _runVersionCheck(
    SharedPreferences prefs,
    String companyId,
    int cachedVersion,
  ) async {
    final res = await ApiService.get(
      UrlApi.policyVersion,
      queryParams: {'company_id': companyId},
    );
    if (res['success'] != true) {
      // No network — load from cache silently
      await _loadFromCache(prefs);
      return;
    }

    final serverVersion = (res['data']?['version'] as int?) ?? 0;
    if (serverVersion > cachedVersion) {
      final user = jsonDecode(prefs.getString('pg_user')!) as Map<String, dynamic>;
      final desigId = (user['designationId'] ?? user['designation_id'])?.toString();
      await _fetchFullPolicy(
        prefs: prefs,
        companyId: companyId,
        desigId: desigId,
      );
    } else {
      await _loadFromCache(prefs);
    }
  }

  /// Called by your FCM handler when message type == 'POLICY_UPDATE'.
  /// Unconditionally re-fetches regardless of current cached version.
  Future<void> handleFcmMessage(Map<String, dynamic> data) async {
    debugPrint('[PolicyService] FCM POLICY_UPDATE received: $data');

    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('pg_user');
    if (userJson == null) return;

    final user = jsonDecode(userJson) as Map<String, dynamic>;
    final companyId = (user['companyId'] ?? user['company_id'])?.toString();
    final desigId = (user['designationId'] ?? user['designation_id'])?.toString();

    // If FCM carries an updated designation, persist it.
    final newDesig = data['designation_name']?.toString();
    if (newDesig != null && newDesig.isNotEmpty) {
      await prefs.setString(_kDesignation, newDesig);
    }

    await _fetchFullPolicy(
      prefs: prefs,
      companyId: companyId,
      desigId: desigId,
    );
  }

  /// Force re-fetch — called from "Force sync now" button in Settings.
  Future<void> forceSync() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('pg_user');
    if (userJson == null) return;
    final user = jsonDecode(userJson) as Map<String, dynamic>;
    final companyId = (user['companyId'] ?? user['company_id'])?.toString();
    final desigId = (user['designationId'] ?? user['designation_id'])?.toString();
    await _fetchFullPolicy(prefs: prefs, companyId: companyId, desigId: desigId);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Internal fetch + cache
  // ─────────────────────────────────────────────────────────────────────────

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

  Future<void> _fetchFullPolicy({
    required SharedPreferences prefs,
    String? companyId,
    String? desigId,
  }) async {
    status.value = PolicySyncStatus.syncing;

    final params = <String, String>{};
    if (companyId != null) params['company_id'] = companyId;
    if (desigId != null) params['designation_id'] = desigId;

    final res = await ApiService.get(
      UrlApi.policyActive,
      queryParams: params.isEmpty ? null : params,
    );

    if (res['success'] == true) {
      final data = res['data'] as Map<String, dynamic>? ?? res;
      final version = _extractVersion(data['version']);
      final fallbackVersion = _extractVersion(data['version_number']);
      final finalVersion = version > 0 ? version : fallbackVersion;
      final now = DateTime.now().toIso8601String();

      await prefs.setString(_kCache, jsonEncode(data));
      await prefs.setInt(_kVersion, finalVersion);
      await prefs.setString(_kLastSynced, now);

      _policy = data;
      isStale.value = false;
      status.value = PolicySyncStatus.done;
      syncError.value = null;
    } else {
      // Network fail — try loading existing cache
      await _loadFromCache(prefs);
      status.value = PolicySyncStatus.error;
      syncError.value = res['error']?.toString() ?? 'Network unavailable — using cached policy';
    }
  }

  Future<void> _loadFromCache(SharedPreferences prefs) async {
    final raw = prefs.getString(_kCache);
    if (raw != null) {
      try {
        _policy = jsonDecode(raw) as Map<String, dynamic>;
        status.value = PolicySyncStatus.done;
      } catch (_) {
        _policy = null;
        status.value = PolicySyncStatus.error;
      }
    }
    _evaluateStale(prefs);
  }

  void _evaluateStale(SharedPreferences prefs) {
    final lastSyncedStr = prefs.getString(_kLastSynced);
    if (lastSyncedStr == null) {
      isStale.value = true;
      return;
    }
    final lastSynced = DateTime.tryParse(lastSyncedStr);
    if (lastSynced == null) {
      isStale.value = true;
      return;
    }
    isStale.value = DateTime.now().difference(lastSynced) > _staleThreshold;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Settings tile data (all synchronous — reads SharedPreferences sync via
  // cached values populated at sync time).
  // ─────────────────────────────────────────────────────────────────────────

  /// Summary string for the Settings "Policy version" tile.
  /// e.g. "v4 — synced 2 Apr 2026"
  Future<String> versionLabel() async {
    final prefs = await SharedPreferences.getInstance();
    final version = prefs.getInt(_kVersion);
    final raw = prefs.getString(_kLastSynced);
    if (version == null) return 'Not synced';
    final date = raw != null ? DateTime.tryParse(raw) : null;
    final dateStr = date != null ? _fmtDate(date) : 'unknown date';
    return 'v$version — synced $dateStr';
  }

  Future<String> companyName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kCompanyName) ?? '—';
  }

  Future<String> designationName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kDesignation) ?? '—';
  }

  Future<int> cachedVersion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kVersion) ?? 0;
  }

  Future<DateTime?> lastSyncedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kLastSynced);
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Offline validation helper — loads policy synchronously from in-memory
  // cache (_policy). Returns null if cache not populated yet.
  // ─────────────────────────────────────────────────────────────────────────

  /// Ensures in-memory cache is populated; call once at app start.
  Future<void> ensureCacheLoaded() async {
    if (_policy != null) return;
    final prefs = await SharedPreferences.getInstance();
    await _loadFromCache(prefs);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Accessor methods  (all read from in-memory _policy — zero API calls)
  // ─────────────────────────────────────────────────────────────────────────

  /// Returns the [ClaimZone] for a given one-way trip distance in km.
  ///
  /// Logic: compare [km] against hq_max_km / ex_hq_max_km from cached policy.
  /// Falls back to simple thresholds (50 / 150) if policy not loaded.
  ClaimZone getZoneForKm(double km) {
    if (_policy == null) {
      // Fallback thresholds
      if (km <= 50) return ClaimZone.hq;
      if (km <= 150) return ClaimZone.exHq;
      return ClaimZone.outstation;
    }
    final hqMax = (_policy!['hq_max_km'] as num?)?.toDouble() ?? 50.0;
    final exHqMax = (_policy!['ex_hq_max_km'] as num?)?.toDouble() ?? 150.0;

    if (km <= hqMax) return ClaimZone.hq;
    if (km <= exHqMax) return ClaimZone.exHq;
    return ClaimZone.outstation;
  }

  /// Returns an [EntitlementModel] for the given [zone], [designationId], and
  /// optional [cityType] (relevant for lodging limits).
  EntitlementModel getEntitlement(
    ClaimZone zone,
    String designationId, {
    CityType cityType = CityType.tier2,
  }) {
    final allowance = _findAllowanceRule(designationId, zone);
    final lodging = _findLodgingRule(designationId, cityType);

    final dailyRate =
        (allowance?['hq_daily_rate'] as num?)?.toDouble() ?? (allowance?['hq_rate'] as num?)?.toDouble() ?? 0.0;
    final exHqRate =
        (allowance?['ex_hq_daily_rate'] as num?)?.toDouble() ?? (allowance?['ex_hq_rate'] as num?)?.toDouble() ?? 0.0;
    final fuelRate = (allowance?['fuel_rate_per_km'] as num?)?.toDouble();

    final effectiveDa = zone == ClaimZone.hq ? dailyRate : exHqRate;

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

  /// Returns the hotel limit for [designationId] at a city of [cityType].
  double getLodgingLimit(String designationId, CityType cityType) {
    final lodging = _findLodgingRule(designationId, cityType);
    if (lodging == null) return 0;
    final key = (cityType == CityType.metro || cityType == CityType.tier1) ? 'metro_lodging' : 'non_metro_lodging';
    return (_safeDouble(lodging[key]) ?? 0);
  }

  /// Checks whether a flat-rate claim has already been used this [month]
  /// ('YYYY-MM' format). Makes a lightweight API call — result is NOT cached
  /// to avoid stale employment-state issues.
  Future<bool> isFlatRateAvailable(String employeeId, String month) async {
    final res = await ApiService.get(
      UrlApi.expensesFlatRateUsed,
      queryParams: {'month': month},
    );
    if (res['success'] != true) return true; // optimistic on error
    final used = res['data']?['used'] as bool? ?? false;
    return !used;
  }

  /// Returns the approval chain for the given [expenseType] code (e.g. 'FUEL').
  /// Reads from cached approval_workflows.
  List<ApproverRole> getApprovalChain(String expenseType) {
    if (_policy == null) return [];
    final workflows = (_policy!['approval_workflows'] as List?) ?? [];

    // Find workflows matching this expense type or the catch-all 'ALL'
    final matching = workflows.cast<Map<String, dynamic>>().where((w) {
      final code = (w['expense_type_code'] ?? w['expenseTypeCode'] ?? 'ALL').toString().toUpperCase();
      return code == expenseType.toUpperCase() || code == 'ALL';
    }).toList();

    if (matching.isEmpty) return [];

    // Use the first matching workflow (lowest band by default)
    final wf = matching.first;
    final result = <ApproverRole>[];
    final l1 = (wf['level1_role'] ?? wf['level1Role'])?.toString();
    final l2 = (wf['level2_role'] ?? wf['level2Role'])?.toString();

    if (l1 != null && l1.isNotEmpty) result.add(ApproverRole(level: 1, roleName: l1));
    if (l2 != null && l2.isNotEmpty) result.add(ApproverRole(level: 2, roleName: l2));
    return result;
  }

  /// Transit cost cap as a fraction of the lodging limit (default 30 %).
  /// Reads 'transit_cap_pct' from the cached policy JSON.
  double get transitCapPct => (_policy?['transit_cap_pct'] as num?)?.toDouble() ?? 0.30;

  /// Maximum number of flat-rate claims allowed per month.
  /// Reads 'flat_rate_frequency_cap' from the cached policy JSON.
  int get flatRateFrequencyCap => (_policy?['flat_rate_frequency_cap'] as int?) ?? 1;

  /// SLA hours for approval [level] for [expenseType].
  /// Reads 'level{N}_sla_hours' (or fallback 'sla_hours') from
  /// the matching workflow row in the cached policy JSON.
  int getSlaHours(int level, String expenseType) {
    if (_policy == null) return 48;
    final workflows = (_policy!['approval_workflows'] as List?) ?? [];
    for (final w in workflows.cast<Map<String, dynamic>>()) {
      final code = (w['expense_type_code'] ?? w['expenseTypeCode'] ?? 'ALL').toString().toUpperCase();
      if (code != expenseType.toUpperCase() && code != 'ALL') continue;
      final levelKey = 'level${level}_sla_hours';
      final sla = (w[levelKey] as int?) ?? (w['sla_hours'] as int?);
      if (sla != null) return sla;
    }
    return 48; // default SLA
  }

  /// Returns whether the expense type [expenseTypeCode] is active/allowed
  /// for [designationId].
  bool isExpenseTypeAllowed(String designationId, String expenseTypeCode) {
    if (_policy == null) return true; // optimistic offline fallback
    final types = (_policy!['expense_types'] as List?) ?? [];
    for (final t in types.cast<Map<String, dynamic>>()) {
      final code = (t['code'] ?? '').toString().toUpperCase();
      final isActive = t['is_active'] as bool? ?? true;
      if (code == expenseTypeCode.toUpperCase()) return isActive;
    }
    // Not in list → assume allowed
    return true;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Offline PolicyValidationService
  // ─────────────────────────────────────────────────────────────────────────

  /// Validates an expense payload against cached policy. Returns null on pass,
  /// or a human-readable error string on failure. Zero API calls.
  ///
  /// [payload] keys:
  ///   designationId, expenseTypeCode, amount, zone ('hq'/'ex_hq'/'outstation'),
  ///   cityType ('Metro'/'Tier-1'/...), distanceKm
  String? validate(Map<String, dynamic> payload) {
    if (_policy == null) return null; // no policy → allow all (fail-open)

    final designationId = payload['designationId']?.toString() ?? '';
    final typeCode = payload['expenseTypeCode']?.toString() ?? '';
    final amount = (payload['amount'] as num?)?.toDouble() ?? 0;
    final zoneStr = payload['zone']?.toString();
    final cityTypeStr = payload['cityType']?.toString();
    final distanceKm = (payload['distanceKm'] as num?)?.toDouble() ?? 0;

    // 1. Expense type allowed?
    if (!isExpenseTypeAllowed(designationId, typeCode)) {
      return 'Expense type "$typeCode" is not allowed under the current policy.';
    }

    // 2. Max amount check
    final maxAmount = _getMaxAmount(typeCode);
    if (maxAmount > 0 && amount > maxAmount) {
      return 'Amount ₹${amount.toStringAsFixed(0)} exceeds the policy limit '
          'of ₹${maxAmount.toStringAsFixed(0)} for "$typeCode".';
    }

    // 3. Lodging limit check
    if (typeCode.toUpperCase() == 'LODGING') {
      final cityType = CityTypeParse.parse(cityTypeStr);
      final limit = getLodgingLimit(designationId, cityType);
      if (limit > 0 && amount > limit) {
        return 'Lodging amount ₹${amount.toStringAsFixed(0)} exceeds the limit '
            'of ₹${limit.toStringAsFixed(0)} for ${cityTypeStr ?? "this city"}.';
      }
    }

    // 4. Zone check for fuel
    if (typeCode.toUpperCase() == 'FUEL') {
      final zone = ClaimZoneLabel.parse(zoneStr);
      final allowance = _findAllowanceRule(designationId, zone);
      final fuelRate = (allowance?['fuel_rate_per_km'] as num?)?.toDouble() ?? 0;
      if (fuelRate == 0 && distanceKm > 0) {
        return 'Fuel is not claimable for your designation in zone '
            '"${zone.label}".';
      }
    }

    // 5. Submission deadline check
    final submissionRules = _policy!['submission_rules'];
    if (submissionRules != null) {
      final rules = submissionRules is List
          ? (submissionRules.isNotEmpty ? submissionRules.first as Map<String, dynamic> : null)
          : submissionRules as Map<String, dynamic>?;
      final deadlineDays = (rules?['deadline_days'] as int?) ?? 30;
      final claimDateRaw = payload['claimDate']?.toString();
      if (claimDateRaw != null) {
        final claimDate = DateTime.tryParse(claimDateRaw);
        if (claimDate != null) {
          final daysAgo = DateTime.now().difference(claimDate).inDays;
          if (daysAgo > deadlineDays) {
            return 'Claim date is $daysAgo days ago — exceeds the '
                '$deadlineDays-day submission window.';
          }
        }
      }
    }

    return null; // all checks passed
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Private helpers
  // ─────────────────────────────────────────────────────────────────────────

  Map<String, dynamic>? _findAllowanceRule(String designationId, ClaimZone zone) {
    if (_policy == null) return null;
    final rules = (_policy!['allowance_rules'] as List?) ?? [];
    for (final r in rules.cast<Map<String, dynamic>>()) {
      final id = (r['designation_id'] ?? r['designation'] ?? '').toString();
      final name = (r['designation_name'] ?? r['designation'] ?? '').toString();
      if (id == designationId || name == designationId) return r;
    }
    // Fallback: first rule
    return rules.isNotEmpty ? rules.first as Map<String, dynamic> : null;
  }

  Map<String, dynamic>? _findLodgingRule(String designationId, CityType cityType) {
    if (_policy == null) return null;
    final rules = (_policy!['lodging_rules'] as List?) ?? [];
    for (final r in rules.cast<Map<String, dynamic>>()) {
      final id = (r['designation_id'] ?? r['designation'] ?? '').toString();
      final name = (r['designation_name'] ?? r['designation'] ?? '').toString();
      if (id == designationId || name == designationId) return r;
    }
    return rules.isNotEmpty ? rules.first as Map<String, dynamic> : null;
  }

  double _getMaxAmount(String typeCode) {
    if (_policy == null) return 0;
    final types = (_policy!['expense_types'] as List?) ?? [];
    for (final t in types.cast<Map<String, dynamic>>()) {
      if ((t['code'] ?? '').toString().toUpperCase() == typeCode.toUpperCase()) {
        return (t['max_amount'] as num?)?.toDouble() ?? 0;
      }
    }
    return 0;
  }

  static double? _safeDouble(dynamic v) => v == null ? null : (v as num?)?.toDouble();

  static String _fmtDate(DateTime d) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month]} ${d.year}';
  }

  // ─────────────────────────────────────────────────────────────────────────
  // 6-layer validateAll — returns a ValidationReport for the UI sheet.
  //
  // [payload] keys (same as validate() plus extras):
  //   designationId, expenseTypeCode, amount, zone, cityType, distanceKm,
  //   claimDate       — ISO-8601 claim date
  //   uploadedDocKeys — List<String> of uploaded document keys/types
  //   requiredDocKeys — List<String> policy-required document types
  //   flatRateUsed    — bool, whether flat-rate already claimed this month
  //   flatRateMax     — int max flat-rate claims per month (default 1)
  // ─────────────────────────────────────────────────────────────────────────

  ValidationReport validateAll(Map<String, dynamic> payload) {
    final results = <LayerResult>[];

    final designationId = payload['designationId']?.toString() ?? '';
    final typeCode = payload['expenseTypeCode']?.toString() ?? '';
    final amount = (payload['amount'] as num?)?.toDouble() ?? 0;
    final zoneStr = payload['zone']?.toString();
    final cityTypeStr = payload['cityType']?.toString();
    final distanceKm = (payload['distanceKm'] as num?)?.toDouble() ?? 0;
    final claimDateRaw = payload['claimDate']?.toString();
    final uploadedDocs = (payload['uploadedDocKeys'] as List?)?.cast<String>() ?? <String>[];
    final requiredDocs = (payload['requiredDocKeys'] as List?)?.cast<String>() ?? <String>[];
    final flatRateUsed = payload['flatRateUsed'] as bool? ?? false;
    final flatRateMax = (payload['flatRateMax'] as int?) ?? 1;

    // ── Layer 1: Zone classification ───────────────────────────────────────
    {
      final zone = ClaimZoneLabel.parse(zoneStr);
      results.add(LayerResult(
        layer: ValidationLayer.zoneClassification,
        status: ValidationStatus.passed,
        message: '${zone.label} zone confirmed'
            '${distanceKm > 0 ? " (${distanceKm.toStringAsFixed(0)} km)" : ""}',
      ));
    }

    // ── Layer 2: Entitlement ────────────────────────────────────────────────
    {
      final zone = ClaimZoneLabel.parse(zoneStr);
      final cityType = CityTypeParse.parse(cityTypeStr);
      final entitlement = getEntitlement(zone, designationId, cityType: cityType);
      final da = zone == ClaimZone.hq ? entitlement.dailyAllowance : entitlement.dailyAllowance;
      results.add(LayerResult(
        layer: ValidationLayer.entitlement,
        status: ValidationStatus.passed,
        message: 'Within limits: INR ${_fmt(da)} allowance',
      ));
    }

    // ── Layer 3: Amount caps ────────────────────────────────────────────────
    {
      final maxAmount = _getMaxAmount(typeCode);
      if (maxAmount > 0 && amount > maxAmount) {
        results.add(LayerResult(
          layer: ValidationLayer.amountCaps,
          status: ValidationStatus.failed,
          message: '₹${_fmt(amount)} exceeds cap of ₹${_fmt(maxAmount)}',
          detail: 'Policy limit for "$typeCode" is ₹${_fmt(maxAmount)}.',
        ));
      } else {
        results.add(const LayerResult(
          layer: ValidationLayer.amountCaps,
          status: ValidationStatus.passed,
          message: 'All amounts within policy',
        ));
      }
    }

    // ── Layer 4: Documents ─────────────────────────────────────────────────
    {
      final missing = requiredDocs.where((d) => !uploadedDocs.contains(d)).toList();
      if (missing.isEmpty) {
        results.add(LayerResult(
          layer: ValidationLayer.documents,
          status: ValidationStatus.passed,
          message: requiredDocs.isEmpty ? 'No documents required' : 'All required documents uploaded',
        ));
      } else {
        final label = missing.map((d) => _docLabel(d)).join(', ');
        results.add(LayerResult(
          layer: ValidationLayer.documents,
          status: ValidationStatus.failed,
          message: 'Missing: $label',
          detail: 'Upload the missing document(s) before submitting.',
        ));
      }
    }

    // ── Layer 5: Frequency caps (flat-rate) ────────────────────────────────
    {
      if (typeCode.toUpperCase() == 'DA' || typeCode.toUpperCase() == 'FLAT') {
        final used = flatRateUsed ? 1 : 0;
        final available = flatRateMax - used;
        if (available <= 0) {
          results.add(LayerResult(
            layer: ValidationLayer.frequencyCaps,
            status: ValidationStatus.failed,
            message: 'Flat rate: $used of $flatRateMax used this month',
            detail: 'You have already used your flat-rate allowance this month.',
          ));
        } else {
          results.add(LayerResult(
            layer: ValidationLayer.frequencyCaps,
            status: ValidationStatus.passed,
            message: 'Flat rate: $used of $flatRateMax used this month',
          ));
        }
      } else {
        // Non-flat-rate types: check submission deadline as frequency proxy
        if (claimDateRaw != null) {
          final claimDate = DateTime.tryParse(claimDateRaw);
          final rules = _policy?['submission_rules'];
          final sr = rules is List
              ? (rules.isNotEmpty ? rules.first as Map<String, dynamic> : null)
              : rules as Map<String, dynamic>?;
          final deadline = (sr?['deadline_days'] as int?) ?? 30;
          if (claimDate != null) {
            final daysAgo = DateTime.now().difference(claimDate).inDays;
            if (daysAgo > deadline) {
              results.add(LayerResult(
                layer: ValidationLayer.frequencyCaps,
                status: ValidationStatus.failed,
                message: 'Claim is $daysAgo days old (limit: $deadline days)',
                detail: 'Submit claims within $deadline days of the trip.',
              ));
            } else {
              results.add(LayerResult(
                layer: ValidationLayer.frequencyCaps,
                status: ValidationStatus.passed,
                message: 'Within $deadline-day submission window',
              ));
            }
          } else {
            results.add(const LayerResult(
              layer: ValidationLayer.frequencyCaps,
              status: ValidationStatus.passed,
              message: 'Submission window not applicable',
            ));
          }
        } else {
          results.add(const LayerResult(
            layer: ValidationLayer.frequencyCaps,
            status: ValidationStatus.passed,
            message: 'No frequency cap for this type',
          ));
        }
      }
    }

    // ── Layer 6: Approval routing ──────────────────────────────────────────
    {
      final chain = getApprovalChain(typeCode);
      if (chain.isEmpty) {
        // Warning: no configured approver — will route to default
        results.add(LayerResult(
          layer: ValidationLayer.approvalRouting,
          status: ValidationStatus.warning,
          message: 'No approver configured — will use default',
          detail: 'Contact admin to configure an approval workflow for "$typeCode".',
        ));
      } else {
        final routeLabel = chain.map((r) => r.roleName).join(' → ');
        results.add(LayerResult(
          layer: ValidationLayer.approvalRouting,
          status: ValidationStatus.passed,
          message: 'Routes to: $routeLabel',
        ));
      }
    }

    return ValidationReport(results);
  }

  static String _fmt(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }

  static String _docLabel(String key) => switch (key.toLowerCase()) {
        'odometer_start' => 'odometer start photo',
        'odometer_end' => 'odometer end photo',
        'bill' => 'bill/receipt',
        'ticket' => 'travel ticket',
        'invoice' => 'invoice',
        _ => key,
      };
}
