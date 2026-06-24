// Entitlement Card Model — maps to POST /api/entitlement response
// Used for displaying travel entitlements in the UI

class EntitlementCardModel {
  final String zone;
  final double? dailyAllowance;
  final double? fuelRate;
  final double? lodgingLimit;
  final double? boardingLimit;
  final double? flatRate;
  final List<String> rules;
  final bool isLoading;
  final String? errorMessage;

  const EntitlementCardModel({
    required this.zone,
    this.dailyAllowance,
    this.fuelRate,
    this.lodgingLimit,
    this.boardingLimit,
    this.flatRate,
    required this.rules,
    this.isLoading = false,
    this.errorMessage,
  });

  // Create loading state
  factory EntitlementCardModel.loading() {
    return const EntitlementCardModel(
      zone: '',
      rules: [],
      isLoading: true,
    );
  }

  // Create error state
  factory EntitlementCardModel.error(String message) {
    return EntitlementCardModel(
      zone: '',
      rules: [],
      errorMessage: message,
    );
  }

  // Create from API response
  factory EntitlementCardModel.fromJson(Map<String, dynamic> json) {
    return EntitlementCardModel(
      zone: json['zone']?.toString() ?? '',
      dailyAllowance: (json['daily_allowance'] as num?)?.toDouble(),
      fuelRate: (json['fuel_rate'] as num?)?.toDouble(),
      lodgingLimit: (json['lodging_limit'] as num?)?.toDouble(),
      boardingLimit: (json['boarding_limit'] as num?)?.toDouble(),
      flatRate: (json['flat_rate'] as num?)?.toDouble(),
      rules: List<String>.from(json['rules'] as List<dynamic>? ?? []),
    );
  }

  // Get zone display label
  String get zoneLabel {
    switch (zone.toUpperCase()) {
      case 'HQ':
        return 'HQ - Headquarters';
      case 'EX_HQ':
        return 'EX HQ - Extended Headquarters';
      case 'OUTSTATION':
        return 'Outstation';
      case 'MEETING':
        return 'Meeting Travel';
      case 'TEAM_ENGAGEMENT':
        return 'Team Engagement';
      case 'PLASMA_TRANSPORT':
        return 'Plasma Transport';
      case 'MULTI_CITY':
        return 'Multi-City Travel';
      default:
        return zone;
    }
  }

  // Check if this is a standard zone (HQ, EX_HQ, OUTSTATION)
  bool get isStandardZone {
    return ['HQ', 'EX_HQ', 'OUTSTATION'].contains(zone.toUpperCase());
  }

  // Check if this is an outstation zone
  bool get isOutstation {
    return zone.toUpperCase() == 'OUTSTATION';
  }
}
