// lib/services/policy_validation_service.dart
//
// PolicyValidationService — 6-layer expense validation backed by the
// Hive-cached policy (PolicyCacheService).  Fully offline except for
// Layer 5 (frequency caps) which degrades gracefully when offline.
//
// Usage:
//   final result = await PolicyValidationService().validate(payload);
//   if (result.allPassed) { submitExpense(); }
//   if (result.errors.isNotEmpty) { showErrors(result.errors); }
//
//   // Bridge to ValidationResultSheet (uses core ValidationReport):
//   final report = result.toReport();
//   await ValidationResultSheet.show(context, report: report);
//
// Layers:
//   1. Zone classification  — Haversine GPS → ClaimZone (warn if GPS absent)
//   2. Entitlement lookup   — reads cached allowance/lodging rules
//   3. Amount caps          — lodging/night, boarding×nights, transit %
//   4. Document completeness— per-component type: odometer, bill, GST, ticket
//   5. Frequency caps       — GET /expenses/frequency-check (async)
//   6. Approval routing     — reads cached workflows; always passes

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

import '../core/network/api_service.dart';
import '../core/services/policy_service.dart'
    show
        CityType,
        CityTypeParse,
        ValidationLayer,
        ValidationReport,
        ValidationStatus,
        LayerResult;
// Import input types so they are in scope for this file.
import '../core/services/policy_validation_service.dart'
    show
        ComponentType,
        TransportMode,
        ExpensePayload;
import '../models/entitlement_model.dart';
import '../models/te_claim_model.dart';
import '../url_api.dart';
import 'policy_cache_service.dart';

// Re-export input types so callers only need to import this file.
export '../core/services/policy_validation_service.dart'
    show
        ComponentType,
        TransportMode,
        GpsCoord,
        ExpenseComponent,
        ExpensePayload;

// ─────────────────────────────────────────────────────────────────────────────
// Result types
// ─────────────────────────────────────────────────────────────────────────────

/// Status of a single validation layer.
enum LayerStatus { passed, warning, failed }

/// Result for one of the six validation layers.
class ValidationLayerResult {
  /// Canonical layer name (e.g. 'zoneClassification').
  final String layer;

  final LayerStatus status;

  /// Short message shown in the UI row.
  final String message;

  /// Optional detail shown indented below the message on warn/fail.
  final String? detail;

  const ValidationLayerResult({
    required this.layer,
    required this.status,
    required this.message,
    this.detail,
  });

  bool get passed  => status == LayerStatus.passed;
  bool get failed  => status == LayerStatus.failed;
  bool get isWarn  => status == LayerStatus.warning;

  /// Bridges to the [LayerResult] consumed by [ValidationResultSheet].
  LayerResult toLayerResult() {
    final vs = switch (status) {
      LayerStatus.passed  => ValidationStatus.passed,
      LayerStatus.warning => ValidationStatus.warning,
      LayerStatus.failed  => ValidationStatus.failed,
    };
    final vl = _layerEnum(layer);
    return LayerResult(layer: vl, status: vs, message: message, detail: detail);
  }

  static ValidationLayer _layerEnum(String name) => switch (name) {
    'entitlement'     => ValidationLayer.entitlement,
    'amountCaps'      => ValidationLayer.amountCaps,
    'documents'       => ValidationLayer.documents,
    'frequencyCaps'   => ValidationLayer.frequencyCaps,
    'approvalRouting' => ValidationLayer.approvalRouting,
    _                 => ValidationLayer.zoneClassification,
  };
}

/// Aggregated result returned by [PolicyValidationService.validate].
class ValidationResult {
  final List<ValidationLayerResult> layers;

  /// True when every layer passed (no warnings, no failures).
  final bool allPassed;

  /// Warning messages (non-blocking).
  final List<String> warnings;

  /// Error messages (blocking).
  final List<String> errors;

  const ValidationResult({
    required this.layers,
    required this.allPassed,
    required this.warnings,
    required this.errors,
  });

  factory ValidationResult._from(List<ValidationLayerResult> layers) {
    final warnings = layers
        .where((l) => l.isWarn)
        .map((l) => l.message)
        .toList();
    final errors = layers
        .where((l) => l.failed)
        .map((l) => l.message)
        .toList();
    return ValidationResult(
      layers:    layers,
      allPassed: errors.isEmpty && warnings.isEmpty,
      warnings:  warnings,
      errors:    errors,
    );
  }

  /// Converts to [ValidationReport] for use with [ValidationResultSheet].
  ValidationReport toReport() =>
      ValidationReport(layers.map((l) => l.toLayerResult()).toList());
}

// ─────────────────────────────────────────────────────────────────────────────
// ValidationResultAdapter  (typeId: 12)
// Stores only the summary — layers are re-computed at runtime.
// ─────────────────────────────────────────────────────────────────────────────

class ValidationResultAdapter extends TypeAdapter<ValidationResult> {
  @override
  final int typeId = 12;

  @override
  ValidationResult read(BinaryReader reader) {
    final map = jsonDecode(reader.readString()) as Map<String, dynamic>;
    final rawLayers = (map['layers'] as List? ?? [])
        .cast<Map<String, dynamic>>()
        .map((l) => ValidationLayerResult(
              layer:   l['layer'] as String,
              status:  LayerStatus.values.firstWhere(
                (s) => s.name == (l['status'] as String),
                orElse: () => LayerStatus.passed,
              ),
              message: l['message'] as String,
              detail:  l['detail'] as String?,
            ))
        .toList();
    return ValidationResult._from(rawLayers);
  }

  @override
  void write(BinaryWriter writer, ValidationResult obj) {
    final map = {
      'layers': obj.layers
          .map((l) => {
                'layer':   l.layer,
                'status':  l.status.name,
                'message': l.message,
                if (l.detail != null) 'detail': l.detail,
              })
          .toList(),
    };
    writer.writeString(jsonEncode(map));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PolicyValidationService
// ─────────────────────────────────────────────────────────────────────────────

class PolicyValidationService {
  final PolicyCacheService _cache = PolicyCacheService();

  /// Run all 6 layers and return a [ValidationResult].
  /// Layer 5 makes an async API call; all other layers are synchronous.
  Future<ValidationResult> validate(ExpensePayload payload) async {
    final layers = <ValidationLayerResult>[];

    // Layer 1 — GPS + Haversine → zone
    final l1 = _layer1Zone(payload);
    layers.add(l1);

    // Layer 2 — Entitlement lookup (uses zone from Layer 1)
    final zone = l1.zone ?? ClaimZone.hq;
    final l2   = _layer2Entitlement(payload, zone);
    layers.add(l2);

    // Layer 3 — Per-component amount caps
    layers.add(_layer3AmountCaps(payload, l2.entitlement));

    // Layer 4 — Document presence + GST regex
    layers.add(_layer4Documents(payload));

    // Layer 5 — Frequency caps (async API call)
    layers.add(await _layer5FrequencyCaps(payload));

    // Layer 6 — Approval routing (always passes)
    layers.add(_layer6ApprovalRouting(payload));

    return ValidationResult._from(layers);
  }

  // ── Layer 1 : Zone classification ────────────────────────────────────────

  _Layer1Result _layer1Zone(ExpensePayload payload) {
    if (payload.gpsCoord == null) {
      return _Layer1Result(
        layer:   'zoneClassification',
        status:  LayerStatus.warning,
        message: 'GPS unavailable — zone set manually',
        detail:  'Enable location permission or select the zone manually.',
        zone:    null,
        km:      null,
      );
    }

    final km = _haversine(
      payload.gpsCoord!.lat, payload.gpsCoord!.lng,
      payload.hqCoord.lat,   payload.hqCoord.lng,
    );
    final zone = _cache.getZoneForKm(km);

    return _Layer1Result(
      layer:   'zoneClassification',
      status:  LayerStatus.passed,
      message: '${zone.label} zone — ${km.toStringAsFixed(1)} km from HQ',
      zone:    zone,
      km:      km,
    );
  }

  // ── Layer 2 : Entitlement ─────────────────────────────────────────────────

  _Layer2Result _layer2Entitlement(ExpensePayload payload, ClaimZone zone) {
    final cityType    = CityTypeParse.parse(payload.cityType);
    EntitlementModel? ent;

    try {
      ent = _cache.getEntitlement(zone, payload.designationId, cityType: cityType);
    } catch (_) {}

    if (ent == null) {
      return _Layer2Result(
        layer:       'entitlement',
        status:      LayerStatus.failed,
        message:     'No entitlement found for this designation',
        detail:      'Ensure the policy includes rules for '
                     '"${payload.designationId}".',
        entitlement: null,
      );
    }

    if (ent.dailyAllowance == 0 && ent.boardingLimit == 0 &&
        (ent.lodgingLimitMetro ?? 0) == 0 &&
        (ent.lodgingLimitNonMetro ?? 0) == 0) {
      return _Layer2Result(
        layer:       'entitlement',
        status:      LayerStatus.warning,
        message:     'Entitlement found but all limits are zero',
        detail:      'Verify policy allowance rules for this designation.',
        entitlement: ent,
      );
    }

    return _Layer2Result(
      layer:       'entitlement',
      status:      LayerStatus.passed,
      message:     '₹${_fmt(ent.dailyAllowance)}/day DA'
                   ' · ₹${_fmt(ent.boardingLimit)}/day boarding',
      entitlement: ent,
    );
  }

  // ── Layer 3 : Amount caps ─────────────────────────────────────────────────

  ValidationLayerResult _layer3AmountCaps(
    ExpensePayload    payload,
    EntitlementModel? ent,
  ) {
    if (ent == null) {
      return const ValidationLayerResult(
        layer:   'amountCaps',
        status:  LayerStatus.warning,
        message: 'Amount caps skipped — entitlement unavailable',
      );
    }

    final cityType   = CityTypeParse.parse(payload.cityType);
    final isMetro    = cityType == CityType.metro || cityType == CityType.tier1;
    final lodgingLim = isMetro
        ? (ent.lodgingLimitMetro    ?? 0.0)
        : (ent.lodgingLimitNonMetro ?? 0.0);
    final boardingLim = ent.boardingLimit;

    // Transit cap = 30 % of lodging limit by default.
    final transitPct = (_cache.getActivePolicy()?['transit_cap_pct'] as num?)
            ?.toDouble() ?? 0.30;
    final transitLim = lodgingLim * transitPct;

    final failures = <String>[];

    for (final c in payload.components) {
      switch (c.type) {
        case ComponentType.lodging:
          final nights   = c.nights > 0 ? c.nights : 1;
          final perNight = c.amount / nights;
          if (lodgingLim > 0 && perNight > lodgingLim) {
            failures.add(
              'Lodging ₹${_fmt(perNight)}/night > limit ₹${_fmt(lodgingLim)}',
            );
          }

        case ComponentType.boarding:
          final totalLim = boardingLim * (c.nights > 0 ? c.nights : 1);
          if (boardingLim > 0 && c.amount > totalLim) {
            failures.add(
              'Boarding ₹${_fmt(c.amount)} > limit ₹${_fmt(totalLim)}',
            );
          }

        case ComponentType.transport:
          if (transitLim > 0 && c.amount > transitLim) {
            failures.add(
              'Transit ₹${_fmt(c.amount)} > ${(transitPct * 100).toInt()}%'
              ' of lodging = ₹${_fmt(transitLim)}',
            );
          }

        default:
          break;
      }
    }

    if (failures.isEmpty) {
      return const ValidationLayerResult(
        layer:   'amountCaps',
        status:  LayerStatus.passed,
        message: 'All components within policy caps',
      );
    }

    return ValidationLayerResult(
      layer:   'amountCaps',
      status:  LayerStatus.failed,
      message: '${failures.length} component(s) exceed policy cap',
      detail:  failures.join('\n'),
    );
  }

  // ── Layer 4 : Documents ───────────────────────────────────────────────────

  static final RegExp _gstRegex = RegExp(
    r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[A-Z\d]{1}Z[A-Z\d]{1}$',
  );

  ValidationLayerResult _layer4Documents(ExpensePayload payload) {
    final missing = <String>[];

    for (final c in payload.components) {
      final up = c.uploadedDocKeys;

      switch (c.type) {
        case ComponentType.personalVehicle:
          if (!up.contains('odometer_start_photo')) {
            missing.add('Odometer start photo (${c.id})');
          }
          if (!up.contains('odometer_end_photo')) {
            missing.add('Odometer end photo (${c.id})');
          }

        case ComponentType.lodging:
          if (!up.contains('bill_file')) {
            missing.add('Hotel bill / receipt (${c.id})');
          }
          final gst = c.gstNumber?.trim() ?? '';
          if (gst.isEmpty) {
            missing.add('GST number (${c.id})');
          } else if (!_gstRegex.hasMatch(gst)) {
            missing.add('Valid GST number — invalid format: $gst (${c.id})');
          }

        case ComponentType.transport:
          if ((c.transportMode == TransportMode.acBus ||
               c.transportMode == TransportMode.acTrain) &&
              !up.contains('ticket_file')) {
            missing.add('Travel ticket (${c.id})');
          }

        case ComponentType.air:
          if (c.isPostTravel && !up.contains('boarding_pass')) {
            missing.add('Boarding pass (${c.id})');
          }

        default:
          break;
      }
    }

    if (missing.isEmpty) {
      return ValidationLayerResult(
        layer:   'documents',
        status:  LayerStatus.passed,
        message: payload.components.isEmpty
            ? 'No documents required'
            : 'All required documents uploaded',
      );
    }

    return ValidationLayerResult(
      layer:   'documents',
      status:  LayerStatus.failed,
      message: '${missing.length} required document(s) missing',
      detail:  missing.map((m) => '• $m').join('\n'),
    );
  }

  // ── Layer 5 : Frequency caps ──────────────────────────────────────────────

  Future<ValidationLayerResult> _layer5FrequencyCaps(
    ExpensePayload payload,
  ) async {
    int  flatRateUsed              = 0;
    int  multiCityUsed             = 0;
    int  teamEngagementQtrUsed     = 0;
    bool apiOk                     = false;

    try {
      final res = await ApiService.get(
        UrlApi.expensesFrequencyCheck,
        queryParams: {
          'employee_id': payload.employeeId,
          'month':       payload.month,
        },
      );
      if (res['success'] == true) {
        final d                  = res['data'] as Map<String, dynamic>? ?? {};
        flatRateUsed             = (d['flat_rate_used']               as int?) ?? 0;
        multiCityUsed            = (d['multi_city_used']              as int?) ?? 0;
        teamEngagementQtrUsed    = (d['team_engagement_quarter_used'] as int?) ?? 0;
        apiOk                    = true;
      }
    } catch (e) {
      debugPrint('[PolicyValidationService] frequency-check error: $e');
    }

    if (!apiOk) {
      return const ValidationLayerResult(
        layer:   'frequencyCaps',
        status:  LayerStatus.warning,
        message: 'Frequency check unavailable — online verification required',
        detail:  'Could not reach the server. An approver will verify before '
                 'processing.',
      );
    }

    final flatRateCap =
        (_cache.getActivePolicy()?['flat_rate_frequency_cap'] as int?) ?? 1;
    final failures = <String>[];

    if (flatRateUsed >= flatRateCap) {
      failures.add('Flat rate: $flatRateUsed/$flatRateCap used this month');
    }
    if (multiCityUsed >= 1) {
      failures.add('Multi-city claim already used this month');
    }
    if (teamEngagementQtrUsed >= 1) {
      failures.add('Team engagement already claimed this quarter');
    }

    if (failures.isNotEmpty) {
      return ValidationLayerResult(
        layer:   'frequencyCaps',
        status:  LayerStatus.failed,
        message: failures.length == 1
            ? failures.first
            : '${failures.length} frequency cap(s) breached',
        detail:  failures.length > 1 ? failures.join('\n') : null,
      );
    }

    return const ValidationLayerResult(
      layer:   'frequencyCaps',
      status:  LayerStatus.passed,
      message: 'Within all frequency limits',
    );
  }

  // ── Layer 6 : Approval routing ────────────────────────────────────────────

  ValidationLayerResult _layer6ApprovalRouting(ExpensePayload payload) {
    final chain = _cache.getApprovalChain(payload.expenseTypeCode);

    if (chain.isEmpty) {
      return ValidationLayerResult(
        layer:   'approvalRouting',
        status:  LayerStatus.warning,
        message: 'No approver configured — will route to default',
        detail:  'Contact admin to configure an approval workflow for '
                 '"${payload.expenseTypeCode}".',
      );
    }

    final label = chain
        .map((r) => 'L${r.level}: ${r.roleName}')
        .join(' → ');

    return ValidationLayerResult(
      layer:   'approvalRouting',
      status:  LayerStatus.passed,
      message: 'Routes to: $label',
    );
  }

  // ── Haversine ─────────────────────────────────────────────────────────────

  static double _haversine(
    double lat1, double lng1,
    double lat2, double lng2,
  ) {
    const r    = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLng = _rad(lng2 - lng1);
    final a    = sin(dLat / 2) * sin(dLat / 2) +
                 cos(_rad(lat1)) * cos(_rad(lat2)) *
                 sin(dLng / 2)  * sin(dLng / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  static double _rad(double d) => d * pi / 180;

  static String _fmt(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
}

// ─────────────────────────────────────────────────────────────────────────────
// Internal layer result subtypes — carry typed extras through the pipeline
// without exposing them in the public ValidationLayerResult contract.
// ─────────────────────────────────────────────────────────────────────────────

class _Layer1Result extends ValidationLayerResult {
  final ClaimZone? zone;
  final double?    km;

  const _Layer1Result({
    required super.layer,
    required super.status,
    required super.message,
    super.detail,
    required this.zone,
    required this.km,
  });
}

class _Layer2Result extends ValidationLayerResult {
  final EntitlementModel? entitlement;

  const _Layer2Result({
    required super.layer,
    required super.status,
    required super.message,
    super.detail,
    required this.entitlement,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Extension helpers on ValidationLayerResult list (convenience)
// ─────────────────────────────────────────────────────────────────────────────

extension ValidationLayerResultListX on List<ValidationLayerResult> {
  ClaimZone get resolvedZone {
    for (final l in this) {
      if (l is _Layer1Result && l.zone != null) return l.zone!;
    }
    return ClaimZone.hq;
  }

  EntitlementModel? get resolvedEntitlement {
    for (final l in this) {
      if (l is _Layer2Result) return l.entitlement;
    }
    return null;
  }
}
