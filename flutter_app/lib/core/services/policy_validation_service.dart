// lib/core/services/policy_validation_service.dart
//
// PolicyValidationService — runs 6 ordered validation layers against an
// ExpensePayload and returns a rich ValidationResult.
//
// Usage:
//   final result = await PolicyValidationService().validate(payload);
//   if (result.anyFailed) { ... }
//   // Convert to ValidationReport for ValidationResultSheet:
//   final report = result.toReport();
//   final action = await ValidationResultSheet.show(context, report: report);
//
// Layers:
//   1. Zone classification  — Haversine GPS → ClaimZone (warn if GPS absent)
//   2. Entitlement lookup   — reads cached policy allowance rules
//   3. Amount caps          — per-component: lodging/night, boarding×nights, transit%
//   4. Document check       — per-component-type required uploads + GST regex
//   5. Frequency caps       — GET /expenses/frequency-check (async API call)
//   6. Approval routing     — reads cached workflows; always passes, returns chain

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../network/api_service.dart';
import '../../models/entitlement_model.dart';
import '../../models/te_claim_model.dart';
import '../../url_api.dart';
import 'policy_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Input model
// ─────────────────────────────────────────────────────────────────────────────

/// The broad category of an expense component, used to derive doc requirements
/// and cap logic.
enum ComponentType {
  personalVehicle,
  lodging,
  transport,
  air,
  boarding,
  incidental,
  other,
}

/// Transport sub-type — determines ticket requirement for Layer 4.
enum TransportMode { acBus, acTrain, nonAcBus, nonAcTrain, taxi, auto, other }

/// A GPS coordinate pair.
class GpsCoord {
  final double lat;
  final double lng;
  const GpsCoord(this.lat, this.lng);
}

/// A single billable component inside an expense claim.
class ExpenseComponent {
  /// Unique identifier — used as `fieldRef` prefix for UI scroll-to.
  final String        id;
  final ComponentType type;

  /// Only relevant when [type] == [ComponentType.transport].
  final TransportMode? transportMode;

  /// Total amount claimed for this component.
  final double amount;

  /// Number of nights (lodging / boarding) — defaults to 1.
  final int nights;

  /// Keys of documents already uploaded by the user (e.g. 'bill_file').
  final List<String> uploadedDocKeys;

  /// True when the air journey has been completed (boarding pass required).
  final bool isPostTravel;

  /// Hotel GST registration number — validated by Layer 4 when [type] ==
  /// [ComponentType.lodging].
  final String? gstNumber;

  const ExpenseComponent({
    required this.id,
    required this.type,
    required this.amount,
    this.transportMode,
    this.nights              = 1,
    this.uploadedDocKeys     = const [],
    this.isPostTravel        = false,
    this.gstNumber,
  });
}

/// Full expense payload passed to [PolicyValidationService.validate].
class ExpensePayload {
  /// Backend employee ID (used for frequency-check API call).
  final String employeeId;

  /// Designation ID — matched against policy allowance rules.
  final String designationId;

  /// Top-level expense type code, e.g. 'FUEL', 'DA', 'LODGING'.
  final String expenseTypeCode;

  /// Employee's current GPS position — null when location permission denied.
  final GpsCoord? gpsCoord;

  /// Employee's home-base (HQ) coordinates — always required for Haversine.
  final GpsCoord hqCoord;

  /// City tier string, e.g. 'Metro', 'Tier-1'.  Parsed by [CityTypeParse].
  final String? cityType;

  /// Date the expense was incurred (ISO-8601 string or DateTime).
  final DateTime claimDate;

  /// Calendar month of the claim, format 'YYYY-MM' — passed to frequency API.
  final String month;

  /// Individual billable components.  May be empty for simple single-line
  /// claims where only top-level [expenseTypeCode] and a flat amount matter.
  final List<ExpenseComponent> components;

  const ExpensePayload({
    required this.employeeId,
    required this.designationId,
    required this.expenseTypeCode,
    this.gpsCoord,
    required this.hqCoord,
    this.cityType,
    required this.claimDate,
    required this.month,
    this.components = const [],
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Per-layer result extras
// ─────────────────────────────────────────────────────────────────────────────

/// Result for a single component inside Layer 3 (amount caps).
class ComponentCapResult {
  final String        componentId;
  final ComponentType type;
  final ValidationStatus status;

  /// Short message shown in the cap detail list.
  final String message;

  /// Claimed amount (or per-night amount for lodging).
  final double claimed;

  /// Applicable policy limit (0 if no limit configured).
  final double limit;

  const ComponentCapResult({
    required this.componentId,
    required this.type,
    required this.status,
    required this.message,
    required this.claimed,
    required this.limit,
  });
}

/// A single missing document reference returned by Layer 4.
/// [fieldRef] is dot-notation suitable for UI scroll-to:
///   e.g.  'component_0.odometer_start'
class MissingDocRef {
  final String        componentId;
  final ComponentType componentType;

  /// Short key, e.g. 'odometer_start_photo' — used for deduplication.
  final String docKey;

  /// Dot-notation path for UI scroll-to anchoring.
  final String fieldRef;

  /// Human-readable label shown in the sheet row.
  final String humanLabel;

  const MissingDocRef({
    required this.componentId,
    required this.componentType,
    required this.docKey,
    required this.fieldRef,
    required this.humanLabel,
  });
}

/// One level in the approval chain returned by Layer 6.
class ApprovalLevel {
  final int    level;
  final String approverRole;

  /// Configured SLA in hours for this level (falls back to 48 h).
  final int slaHours;

  const ApprovalLevel({
    required this.level,
    required this.approverRole,
    required this.slaHours,
  });

  @override
  String toString() => 'L$level: $approverRole (${slaHours}h SLA)';
}

// ─────────────────────────────────────────────────────────────────────────────
// ValidationLayerResult  (richer than LayerResult in policy_service.dart)
// ─────────────────────────────────────────────────────────────────────────────

/// Rich per-layer result.  Use [toLayerResult] to down-cast for
/// [ValidationResultSheet] which only needs the base [LayerResult] fields.
class ValidationLayerResult {
  final ValidationLayer  layer;
  final ValidationStatus status;

  /// Primary message shown in the sheet row.
  final String  message;

  /// Secondary detail (shown indented, non-null on warn/fail).
  final String? detail;

  // ── Layer-1 extras ───────────────────────────────────────────────────────
  /// Resolved zone (null only if GPS was unavailable and Layer 1 warned).
  final ClaimZone? zone;

  /// Haversine distance in km (null when GPS unavailable).
  final double? km;

  // ── Layer-2 extras ───────────────────────────────────────────────────────
  final EntitlementModel? entitlement;

  // ── Layer-3 extras ───────────────────────────────────────────────────────
  final List<ComponentCapResult>? capResults;

  // ── Layer-4 extras ───────────────────────────────────────────────────────
  final List<MissingDocRef>? missingDocs;

  // ── Layer-6 extras ───────────────────────────────────────────────────────
  final List<ApprovalLevel>? approvalChain;

  const ValidationLayerResult({
    required this.layer,
    required this.status,
    required this.message,
    this.detail,
    this.zone,
    this.km,
    this.entitlement,
    this.capResults,
    this.missingDocs,
    this.approvalChain,
  });

  bool get passed   => status == ValidationStatus.passed;
  bool get failed   => status == ValidationStatus.failed;
  bool get isWarn   => status == ValidationStatus.warning;

  /// Down-cast to the simpler [LayerResult] consumed by [ValidationResultSheet].
  LayerResult toLayerResult() => LayerResult(
    layer:   layer,
    status:  status,
    message: message,
    detail:  detail,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// ValidationResult
// ─────────────────────────────────────────────────────────────────────────────

class ValidationResult {
  final List<ValidationLayerResult> layers;

  const ValidationResult(this.layers);

  bool get allPassed   => layers.every((l) => l.passed);
  bool get anyFailed   => layers.any((l) => l.failed);
  bool get anyWarning  => !anyFailed && layers.any((l) => l.isWarn);

  int get passedCount  => layers.where((l) => l.passed).length;
  int get failedCount  => layers.where((l) => l.failed).length;
  int get warningCount => layers.where((l) => l.isWarn).length;

  List<ValidationLayerResult> get failedLayers  =>
      layers.where((l) => l.failed).toList();
  List<ValidationLayerResult> get warningLayers =>
      layers.where((l) => l.isWarn).toList();

  /// Zone resolved by Layer 1 — falls back to [ClaimZone.hq] if unavailable.
  ClaimZone get resolvedZone {
    for (final l in layers) {
      if (l.layer == ValidationLayer.zoneClassification && l.zone != null) {
        return l.zone!;
      }
    }
    return ClaimZone.hq;
  }

  /// Entitlement resolved by Layer 2 — null if lookup failed.
  EntitlementModel? get resolvedEntitlement {
    for (final l in layers) {
      if (l.layer == ValidationLayer.entitlement) return l.entitlement;
    }
    return null;
  }

  /// All missing doc refs from Layer 4.
  List<MissingDocRef> get missingDocs {
    for (final l in layers) {
      if (l.layer == ValidationLayer.documents) return l.missingDocs ?? [];
    }
    return [];
  }

  /// Approval chain from Layer 6.
  List<ApprovalLevel> get approvalChain {
    for (final l in layers) {
      if (l.layer == ValidationLayer.approvalRouting) {
        return l.approvalChain ?? [];
      }
    }
    return [];
  }

  /// Convert to [ValidationReport] for use with [ValidationResultSheet].
  ValidationReport toReport() =>
      ValidationReport(layers.map((l) => l.toLayerResult()).toList());
}

// ─────────────────────────────────────────────────────────────────────────────
// PolicyValidationService
// ─────────────────────────────────────────────────────────────────────────────

class PolicyValidationService {
  final PolicyService _svc = PolicyService();

  /// Run all 6 layers against [payload] and return the full [ValidationResult].
  /// Layer 5 makes an async API call; all other layers are synchronous.
  Future<ValidationResult> validate(ExpensePayload payload) async {
    final results = <ValidationLayerResult>[];

    // Layer 1 — GPS + Haversine zone
    final layer1 = _layer1Zone(payload);
    results.add(layer1);

    // Layer 2 — Entitlement lookup (uses zone resolved in Layer 1)
    final zone   = layer1.zone ?? ClaimZone.hq;
    final layer2 = _layer2Entitlement(payload, zone);
    results.add(layer2);

    // Layer 3 — Per-component amount caps
    results.add(_layer3AmountCaps(payload, layer2.entitlement));

    // Layer 4 — Document presence + GST regex
    results.add(_layer4Documents(payload));

    // Layer 5 — Frequency caps (async)
    results.add(await _layer5FrequencyCaps(payload));

    // Layer 6 — Approval routing (always passes)
    results.add(_layer6ApprovalRouting(payload));

    return ValidationResult(results);
  }

  // ── Layer 1 : Zone classification ────────────────────────────────────────

  ValidationLayerResult _layer1Zone(ExpensePayload payload) {
    if (payload.gpsCoord == null) {
      // GPS permission denied or sensor unavailable — manual override required.
      return const ValidationLayerResult(
        layer:   ValidationLayer.zoneClassification,
        status:  ValidationStatus.warning,
        message: 'GPS unavailable — zone set manually',
        detail:  'Enable location access or select the zone from the dropdown.',
        // zone left null — caller should use the user's manual selection
      );
    }

    final km = _haversine(
      payload.gpsCoord!.lat,
      payload.gpsCoord!.lng,
      payload.hqCoord.lat,
      payload.hqCoord.lng,
    );

    final zone = _svc.getZoneForKm(km);

    return ValidationLayerResult(
      layer:   ValidationLayer.zoneClassification,
      status:  ValidationStatus.passed,
      message: '${zone.label} zone — ${km.toStringAsFixed(1)} km from HQ',
      zone:    zone,
      km:      km,
    );
  }

  // ── Layer 2 : Entitlement lookup ─────────────────────────────────────────

  ValidationLayerResult _layer2Entitlement(
    ExpensePayload payload,
    ClaimZone zone,
  ) {
    final cityType = CityTypeParse.parse(payload.cityType);

    EntitlementModel entitlement;
    try {
      entitlement = _svc.getEntitlement(
        zone,
        payload.designationId,
        cityType: cityType,
      );
    } catch (e) {
      return ValidationLayerResult(
        layer:   ValidationLayer.entitlement,
        status:  ValidationStatus.failed,
        message: 'No entitlement found for this designation',
        detail:  'Ensure the policy includes allowance rules for '
                 '"${payload.designationId}".',
      );
    }

    // If every limit is zero the policy row exists but is not configured.
    if (entitlement.dailyAllowance == 0 &&
        entitlement.boardingLimit   == 0 &&
        (entitlement.lodgingLimitMetro    ?? 0) == 0 &&
        (entitlement.lodgingLimitNonMetro ?? 0) == 0) {
      return ValidationLayerResult(
        layer:       ValidationLayer.entitlement,
        status:      ValidationStatus.warning,
        message:     'Entitlement found but all limits are zero',
        detail:      'Verify the policy allowance rules for this designation.',
        entitlement: entitlement,
      );
    }

    return ValidationLayerResult(
      layer:       ValidationLayer.entitlement,
      status:      ValidationStatus.passed,
      message:     '₹${_fmt(entitlement.dailyAllowance)}/day DA'
                   ' · ₹${_fmt(entitlement.boardingLimit)}/day boarding',
      entitlement: entitlement,
    );
  }

  // ── Layer 3 : Amount caps ─────────────────────────────────────────────────

  ValidationLayerResult _layer3AmountCaps(
    ExpensePayload   payload,
    EntitlementModel? entitlement,
  ) {
    if (entitlement == null) {
      return const ValidationLayerResult(
        layer:   ValidationLayer.amountCaps,
        status:  ValidationStatus.warning,
        message: 'Amount caps skipped — entitlement unavailable',
      );
    }

    final cityType    = CityTypeParse.parse(payload.cityType);
    final isMetro     = cityType == CityType.metro || cityType == CityType.tier1;
    final lodgingLim  = isMetro
        ? (entitlement.lodgingLimitMetro    ?? 0.0)
        : (entitlement.lodgingLimitNonMetro ?? 0.0);
    final boardingLim = entitlement.boardingLimit;

    // Transit cap = lodging limit × transit_cap_pct (default 30 %).
    final transitPct = _svc.transitCapPct;
    final transitLim = lodgingLim * transitPct;

    final caps = <ComponentCapResult>[];

    for (final c in payload.components) {
      switch (c.type) {

        case ComponentType.lodging:
          final nights   = c.nights > 0 ? c.nights : 1;
          final perNight = c.amount / nights;
          if (lodgingLim > 0 && perNight > lodgingLim) {
            caps.add(ComponentCapResult(
              componentId: c.id,
              type:        c.type,
              status:      ValidationStatus.failed,
              message:     'Lodging ₹${_fmt(perNight)}/night > limit '
                           '₹${_fmt(lodgingLim)}',
              claimed:     perNight,
              limit:       lodgingLim,
            ));
          } else {
            caps.add(ComponentCapResult(
              componentId: c.id,
              type:        c.type,
              status:      ValidationStatus.passed,
              message:     'Lodging ₹${_fmt(perNight)}/night within limit',
              claimed:     perNight,
              limit:       lodgingLim,
            ));
          }

        case ComponentType.boarding:
          final nights        = c.nights > 0 ? c.nights : 1;
          final totalBoardLim = boardingLim * nights;
          if (boardingLim > 0 && c.amount > totalBoardLim) {
            caps.add(ComponentCapResult(
              componentId: c.id,
              type:        c.type,
              status:      ValidationStatus.failed,
              message:     'Boarding ₹${_fmt(c.amount)} > '
                           '$nights d × ₹${_fmt(boardingLim)} = '
                           '₹${_fmt(totalBoardLim)}',
              claimed:     c.amount,
              limit:       totalBoardLim,
            ));
          } else {
            caps.add(ComponentCapResult(
              componentId: c.id,
              type:        c.type,
              status:      ValidationStatus.passed,
              message:     'Boarding ₹${_fmt(c.amount)} within limit',
              claimed:     c.amount,
              limit:       totalBoardLim,
            ));
          }

        case ComponentType.transport:
          if (transitLim > 0 && c.amount > transitLim) {
            caps.add(ComponentCapResult(
              componentId: c.id,
              type:        c.type,
              status:      ValidationStatus.failed,
              message:     'Transit ₹${_fmt(c.amount)} > '
                           '${(transitPct * 100).toInt()}% of lodging '
                           '= ₹${_fmt(transitLim)}',
              claimed:     c.amount,
              limit:       transitLim,
            ));
          } else {
            caps.add(ComponentCapResult(
              componentId: c.id,
              type:        c.type,
              status:      ValidationStatus.passed,
              message:     'Transit ₹${_fmt(c.amount)} within limit',
              claimed:     c.amount,
              limit:       transitLim,
            ));
          }

        // personalVehicle, air, incidental, other — no per-component cap rule.
        default:
          break;
      }
    }

    if (caps.isEmpty) {
      return const ValidationLayerResult(
        layer:   ValidationLayer.amountCaps,
        status:  ValidationStatus.passed,
        message: 'No capped components in this claim',
      );
    }

    final failed = caps.where((r) => r.status == ValidationStatus.failed).toList();
    if (failed.isNotEmpty) {
      return ValidationLayerResult(
        layer:      ValidationLayer.amountCaps,
        status:     ValidationStatus.failed,
        message:    '${failed.length} component(s) exceed policy cap',
        detail:     failed.map((r) => r.message).join('\n'),
        capResults: caps,
      );
    }

    return ValidationLayerResult(
      layer:      ValidationLayer.amountCaps,
      status:     ValidationStatus.passed,
      message:    'All ${caps.length} component(s) within policy caps',
      capResults: caps,
    );
  }

  // ── Layer 4 : Documents ───────────────────────────────────────────────────

  // Indian GST registration number pattern.
  static final RegExp _gstRegex = RegExp(
    r'^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[A-Z\d]{1}Z[A-Z\d]{1}$',
  );

  ValidationLayerResult _layer4Documents(ExpensePayload payload) {
    final missing = <MissingDocRef>[];

    for (final c in payload.components) {
      final uploaded = c.uploadedDocKeys;

      switch (c.type) {

        case ComponentType.personalVehicle:
          if (!uploaded.contains('odometer_start_photo')) {
            missing.add(MissingDocRef(
              componentId:   c.id,
              componentType: c.type,
              docKey:        'odometer_start_photo',
              fieldRef:      '${c.id}.odometer_start',
              humanLabel:    'Odometer start photo',
            ));
          }
          if (!uploaded.contains('odometer_end_photo')) {
            missing.add(MissingDocRef(
              componentId:   c.id,
              componentType: c.type,
              docKey:        'odometer_end_photo',
              fieldRef:      '${c.id}.odometer_end',
              humanLabel:    'Odometer end photo',
            ));
          }

        case ComponentType.lodging:
          if (!uploaded.contains('bill_file')) {
            missing.add(MissingDocRef(
              componentId:   c.id,
              componentType: c.type,
              docKey:        'bill_file',
              fieldRef:      '${c.id}.bill',
              humanLabel:    'Hotel bill / receipt',
            ));
          }
          final gst = c.gstNumber?.trim() ?? '';
          if (gst.isEmpty) {
            missing.add(MissingDocRef(
              componentId:   c.id,
              componentType: c.type,
              docKey:        'gst_number',
              fieldRef:      '${c.id}.gst_number',
              humanLabel:    'GST number',
            ));
          } else if (!_gstRegex.hasMatch(gst)) {
            missing.add(MissingDocRef(
              componentId:   c.id,
              componentType: c.type,
              docKey:        'gst_number',
              fieldRef:      '${c.id}.gst_number',
              humanLabel:    'Valid GST number (invalid: $gst)',
            ));
          }

        case ComponentType.transport:
          final mode = c.transportMode;
          if (mode == TransportMode.acBus || mode == TransportMode.acTrain) {
            if (!uploaded.contains('ticket_file')) {
              missing.add(MissingDocRef(
                componentId:   c.id,
                componentType: c.type,
                docKey:        'ticket_file',
                fieldRef:      '${c.id}.ticket',
                humanLabel:    'Travel ticket',
              ));
            }
          }

        case ComponentType.air:
          // Boarding pass is required only after the journey has been taken.
          if (c.isPostTravel && !uploaded.contains('boarding_pass')) {
            missing.add(MissingDocRef(
              componentId:   c.id,
              componentType: c.type,
              docKey:        'boarding_pass',
              fieldRef:      '${c.id}.boarding_pass',
              humanLabel:    'Boarding pass',
            ));
          }

        default:
          break;
      }
    }

    if (missing.isEmpty) {
      return ValidationLayerResult(
        layer:       ValidationLayer.documents,
        status:      ValidationStatus.passed,
        message:     payload.components.isEmpty
            ? 'No documents required'
            : 'All required documents uploaded',
        missingDocs: const [],
      );
    }

    return ValidationLayerResult(
      layer:       ValidationLayer.documents,
      status:      ValidationStatus.failed,
      message:     '${missing.length} required document(s) missing',
      detail:      missing.map((d) => '• ${d.humanLabel}').join('\n'),
      missingDocs: missing,
    );
  }

  // ── Layer 5 : Frequency caps ──────────────────────────────────────────────

  Future<ValidationLayerResult> _layer5FrequencyCaps(
    ExpensePayload payload,
  ) async {
    int flatRateUsed              = 0;
    int multiCityUsed             = 0;
    int teamEngagementQuarterUsed = 0;
    bool apiReachable             = false;

    try {
      final res = await ApiService.get(
        UrlApi.expensesFrequencyCheck,
        queryParams: {
          'employee_id': payload.employeeId,
          'month':       payload.month,
        },
      );

      if (res['success'] == true) {
        final d                    = res['data'] as Map<String, dynamic>? ?? {};
        flatRateUsed               = (d['flat_rate_used']               as int?) ?? 0;
        multiCityUsed              = (d['multi_city_used']              as int?) ?? 0;
        teamEngagementQuarterUsed  = (d['team_engagement_quarter_used'] as int?) ?? 0;
        apiReachable               = true;
      }
    } catch (e) {
      debugPrint('[PolicyValidationService] frequency-check error: $e');
    }

    if (!apiReachable) {
      // Cannot verify — warn but do not hard-block offline submissions.
      return const ValidationLayerResult(
        layer:   ValidationLayer.frequencyCaps,
        status:  ValidationStatus.warning,
        message: 'Frequency check unavailable — online verification required',
        detail:  'Could not reach the server. An approver will verify before '
                 'processing.',
      );
    }

    final flatRateCap = _svc.flatRateFrequencyCap;
    final failures    = <String>[];

    if (flatRateUsed >= flatRateCap) {
      failures.add(
        'Flat rate: $flatRateUsed/$flatRateCap used this month',
      );
    }
    if (multiCityUsed >= 1) {
      failures.add('Multi-city claim already used this month');
    }
    if (teamEngagementQuarterUsed >= 1) {
      failures.add('Team engagement already claimed this quarter');
    }

    if (failures.isNotEmpty) {
      return ValidationLayerResult(
        layer:   ValidationLayer.frequencyCaps,
        status:  ValidationStatus.failed,
        message: failures.length == 1
            ? failures.first
            : '${failures.length} frequency cap(s) breached',
        detail:  failures.length > 1 ? failures.join('\n') : null,
      );
    }

    return const ValidationLayerResult(
      layer:   ValidationLayer.frequencyCaps,
      status:  ValidationStatus.passed,
      message: 'Within all frequency limits',
    );
  }

  // ── Layer 6 : Approval routing ────────────────────────────────────────────

  ValidationLayerResult _layer6ApprovalRouting(ExpensePayload payload) {
    final chain = _svc.getApprovalChain(payload.expenseTypeCode);

    if (chain.isEmpty) {
      return ValidationLayerResult(
        layer:         ValidationLayer.approvalRouting,
        status:        ValidationStatus.warning,
        message:       'No approver configured — will route to default',
        detail:        'Contact admin to configure an approval workflow for '
                       '"${payload.expenseTypeCode}".',
        approvalChain: const [],
      );
    }

    final approvalLevels = chain.map((r) {
      final sla = _svc.getSlaHours(r.level, payload.expenseTypeCode);
      return ApprovalLevel(
        level:        r.level,
        approverRole: r.roleName,
        slaHours:     sla,
      );
    }).toList();

    final routeLabel = approvalLevels
        .map((l) => 'L${l.level}: ${l.approverRole} (${l.slaHours}h)')
        .join(' → ');

    return ValidationLayerResult(
      layer:         ValidationLayer.approvalRouting,
      status:        ValidationStatus.passed,
      message:       routeLabel,
      approvalChain: approvalLevels,
    );
  }

  // ── Haversine distance ────────────────────────────────────────────────────

  /// Returns the great-circle distance in kilometres between two WGS-84 points.
  static double _haversine(
    double lat1, double lng1,
    double lat2, double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLng = _rad(lng2 - lng1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
              cos(_rad(lat1)) * cos(_rad(lat2)) *
              sin(dLng / 2)  * sin(dLng / 2);
    return earthRadiusKm * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  static double _rad(double deg) => deg * pi / 180;

  // ── Format helper ─────────────────────────────────────────────────────────

  static String _fmt(double v) {
    if (v == v.truncateToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2);
  }
}
