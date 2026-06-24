// EntitlementModel — flattened date-aware T&E entitlement.
// Maps to GET /api/policy/date-entitlement response.

import 'dart:convert';

import 'package:hive/hive.dart';

import 'te_claim_model.dart';

class EntitlementModel {
  final ClaimZone zone;
  final int       oneWayKm;
  final double    dailyAllowance;
  final double    daHalfDay;
  final double    incidentalPerDay;
  final double?   fuelRate;             // null for HQ
  final double?   lodgingLimitMetro;    // non-null for outstation
  final double?   lodgingLimitNonMetro; // non-null for outstation
  final double    boardingLimit;
  final double?   flatRateAmount;
  final bool      isSundayWarning;
  final bool      hasTourPlan;
  final String?   tourPlanName;
  final String?   designationName;

  const EntitlementModel({
    required this.zone,
    required this.oneWayKm,
    required this.dailyAllowance,
    required this.daHalfDay,
    required this.incidentalPerDay,
    this.fuelRate,
    this.lodgingLimitMetro,
    this.lodgingLimitNonMetro,
    required this.boardingLimit,
    this.flatRateAmount,
    required this.isSundayWarning,
    required this.hasTourPlan,
    this.tourPlanName,
    this.designationName,
  });

  factory EntitlementModel.fromJson(Map<String, dynamic> j) {
    return EntitlementModel(
      zone:               ClaimZoneExtParse.parse(j['zone']?.toString()),
      oneWayKm:           (j['one_way_km'] as num?)?.toInt()    ?? 0,
      dailyAllowance:     (j['daily_allowance'] as num?)?.toDouble() ?? 0,
      daHalfDay:          (j['da_half_day'] as num?)?.toDouble() ?? 0,
      incidentalPerDay:   (j['incidental_per_day'] as num?)?.toDouble() ?? 0,
      fuelRate:           (j['fuel_rate'] as num?)?.toDouble(),
      lodgingLimitMetro:  (j['lodging_limit_metro'] as num?)?.toDouble(),
      lodgingLimitNonMetro: (j['lodging_limit_non_metro'] as num?)?.toDouble(),
      boardingLimit:      (j['boarding_limit'] as num?)?.toDouble() ?? 0,
      flatRateAmount:     (j['flat_rate_amount'] as num?)?.toDouble(),
      isSundayWarning:    j['is_sunday_warning'] == true,
      hasTourPlan:        j['has_tour_plan'] == true,
      tourPlanName:       j['tour_plan_name']?.toString(),
      designationName:    j['designation_name']?.toString(),
    );
  }

  /// Serialises to a JSON map that [fromJson] can round-trip.
  Map<String, dynamic> toJson() => {
    'zone':                   zone.name,
    'one_way_km':             oneWayKm,
    'daily_allowance':        dailyAllowance,
    'da_half_day':            daHalfDay,
    'incidental_per_day':     incidentalPerDay,
    if (fuelRate              != null) 'fuel_rate':               fuelRate,
    if (lodgingLimitMetro     != null) 'lodging_limit_metro':     lodgingLimitMetro,
    if (lodgingLimitNonMetro  != null) 'lodging_limit_non_metro': lodgingLimitNonMetro,
    'boarding_limit':         boardingLimit,
    if (flatRateAmount        != null) 'flat_rate_amount':        flatRateAmount,
    'is_sunday_warning':      isSundayWarning,
    'has_tour_plan':          hasTourPlan,
    if (tourPlanName    != null) 'tour_plan_name':    tourPlanName,
    if (designationName != null) 'designation_name':  designationName,
  };

  /// Distance label shown below zone pill.
  String get distanceLabel {
    if (oneWayKm == 0) return 'Within headquarters city';
    return '$oneWayKm km from your home base';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EntitlementModelAdapter  (typeId: 11)
// ─────────────────────────────────────────────────────────────────────────────

class EntitlementModelAdapter extends TypeAdapter<EntitlementModel> {
  @override
  final int typeId = 11;

  @override
  EntitlementModel read(BinaryReader reader) =>
      EntitlementModel.fromJson(
        jsonDecode(reader.readString()) as Map<String, dynamic>,
      );

  @override
  void write(BinaryWriter writer, EntitlementModel obj) =>
      writer.writeString(jsonEncode(obj.toJson()));
}
