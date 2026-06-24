// VisitModel — core data class for Phase 4 Manage Visits.
// VisitType and DCRStatus enums carry display metadata (label, color, gradients).

import 'package:flutter/material.dart';

// ── Visit Type ────────────────────────────────────────────────────────────────

enum VisitType {
  collection,
  sourcing,
  replacement,
  emergency;

  String get label {
    switch (this) {
      case VisitType.collection:  return 'Collection';
      case VisitType.sourcing:    return 'Sourcing';
      case VisitType.replacement: return 'Replacement';
      case VisitType.emergency:   return 'Emergency';
    }
  }

  Color get color {
    switch (this) {
      case VisitType.collection:  return const Color(0xFF007AFF);
      case VisitType.sourcing:    return const Color(0xFF34C759);
      case VisitType.replacement: return const Color(0xFFFF9500);
      case VisitType.emergency:   return const Color(0xFFFF3B30);
    }
  }

  List<Color> get gradientColors {
    switch (this) {
      case VisitType.collection:  return [const Color(0xFF007AFF), const Color(0xFF5AC8FA)];
      case VisitType.sourcing:    return [const Color(0xFF34C759), const Color(0xFF30D158)];
      case VisitType.replacement: return [const Color(0xFFFF9500), const Color(0xFFFFD60A)];
      case VisitType.emergency:   return [const Color(0xFFFF3B30), const Color(0xFFFF6B6B)];
    }
  }

  IconData get icon {
    switch (this) {
      case VisitType.collection:  return Icons.water_drop_rounded;
      case VisitType.sourcing:    return Icons.search_rounded;
      case VisitType.replacement: return Icons.swap_horiz_rounded;
      case VisitType.emergency:   return Icons.emergency_rounded;
    }
  }
}

// ── DCR Status ────────────────────────────────────────────────────────────────

enum DCRStatus {
  draft,
  submitted,
  approved,
  rejected,
  pending;

  String get label {
    switch (this) {
      case DCRStatus.draft:     return 'Draft';
      case DCRStatus.submitted: return 'Submitted';
      case DCRStatus.approved:  return 'Approved';
      case DCRStatus.rejected:  return 'Rejected';
      case DCRStatus.pending:   return 'Pending';
    }
  }

  Color get color {
    switch (this) {
      case DCRStatus.draft:     return const Color(0xFF8E8E93);
      case DCRStatus.submitted: return const Color(0xFF007AFF);
      case DCRStatus.approved:  return const Color(0xFF34C759);
      case DCRStatus.rejected:  return const Color(0xFFFF3B30);
      case DCRStatus.pending:   return const Color(0xFFFF9500);
    }
  }

  // Timeline step index (0-based). Used by DcrTimelineWidget.
  int get step {
    switch (this) {
      case DCRStatus.draft:     return 0;
      case DCRStatus.submitted: return 1;
      case DCRStatus.pending:   return 1;
      case DCRStatus.approved:  return 2;
      case DCRStatus.rejected:  return 2;
    }
  }
}

// ── Visit Filter ──────────────────────────────────────────────────────────────

enum VisitFilterType { all, collection, sourcing, replacement, emergency }

// ── Visit Model ───────────────────────────────────────────────────────────────

class VisitModel {
  final String id;
  final DateTime visitDate;
  final String bloodBankName;
  final String bloodBankId;
  final String city;
  final VisitType visitType;
  final DCRStatus dcrStatus;
  final String purpose;
  final String? notes;
  final int? collectedUnits;
  final int? targetUnits;
  final int? donorsContacted;
  final int? donorsDonated;
  final double? distanceKm;
  final List<String> documents;
  final DateTime? submittedAt;
  final DateTime? approvedAt;
  final String? rejectedReason;
  final String? agentName;
  final String? agentEmail;

  VisitModel({
    required this.id,
    required this.visitDate,
    required this.bloodBankName,
    required this.bloodBankId,
    required this.city,
    required this.visitType,
    required this.dcrStatus,
    required this.purpose,
    this.notes,
    this.collectedUnits,
    this.targetUnits,
    this.donorsContacted,
    this.donorsDonated,
    this.distanceKm,
    this.documents = const [],
    this.submittedAt,
    this.approvedAt,
    this.rejectedReason,
    this.agentName,
    this.agentEmail,
  });

  factory VisitModel.fromJson(Map<String, dynamic> j) {
    return VisitModel(
      id:             j['id']?.toString() ?? '',
      visitDate:      DateTime.tryParse((j['visitDate'] ?? j['visit_date'])?.toString() ?? '') ?? DateTime.now(),
      bloodBankName:  j['bloodBankName'] ?? j['blood_bank_name'] ?? '',
      bloodBankId:    j['bloodBankId']?.toString() ?? j['blood_bank_id']?.toString() ?? '',
      city:           j['city'] ?? '',
      visitType:      _parseVisitType(j['visitType'] ?? j['visit_type']),
      dcrStatus:      _parseDcrStatus(j['dcrStatus'] ?? j['dcr_status']),
      purpose:        j['purpose'] ?? '',
      notes:          j['notes'],
      collectedUnits: ((j['collectedUnits'] ?? j['collected_units']) as num?)?.toInt(),
      targetUnits:    ((j['targetUnits']    ?? j['target_units'])    as num?)?.toInt(),
      donorsContacted:((j['donorsContacted']?? j['donors_contacted'])as num?)?.toInt(),
      donorsDonated:  ((j['donorsDonated']  ?? j['donors_donated'])  as num?)?.toInt(),
      distanceKm:     (j['distanceKm'] as num?)?.toDouble(),
      documents:      List<String>.from(j['documents'] ?? []),
      submittedAt:    j['submittedAt'] != null ? DateTime.tryParse(j['submittedAt'].toString()) : null,
      approvedAt:     j['approvedAt']  != null ? DateTime.tryParse(j['approvedAt'].toString())  : null,
      rejectedReason: j['rejectedReason'],
      agentName:      j['agentName']  ?? j['agent_name'],
      agentEmail:     j['agentEmail'] ?? j['agent_email'],
    );
  }

  static VisitType _parseVisitType(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'sourcing':    return VisitType.sourcing;
      case 'replacement': return VisitType.replacement;
      case 'emergency':   return VisitType.emergency;
      default:            return VisitType.collection;
    }
  }

  static DCRStatus _parseDcrStatus(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'submitted': return DCRStatus.submitted;
      case 'approved':  return DCRStatus.approved;
      case 'rejected':  return DCRStatus.rejected;
      case 'pending':   return DCRStatus.pending;
      default:          return DCRStatus.draft;
    }
  }

  VisitModel copyWith({
    String?       id,
    DateTime?     visitDate,
    String?       bloodBankName,
    String?       bloodBankId,
    String?       city,
    VisitType?    visitType,
    DCRStatus?    dcrStatus,
    String?       purpose,
    String?       notes,
    int?          collectedUnits,
    int?          targetUnits,
    int?          donorsContacted,
    int?          donorsDonated,
    double?       distanceKm,
    List<String>? documents,
    DateTime?     submittedAt,
    DateTime?     approvedAt,
    String?       rejectedReason,
    String?       agentName,
    String?       agentEmail,
  }) {
    return VisitModel(
      id:             id             ?? this.id,
      visitDate:      visitDate      ?? this.visitDate,
      bloodBankName:  bloodBankName  ?? this.bloodBankName,
      bloodBankId:    bloodBankId    ?? this.bloodBankId,
      city:           city           ?? this.city,
      visitType:      visitType      ?? this.visitType,
      dcrStatus:      dcrStatus      ?? this.dcrStatus,
      purpose:        purpose        ?? this.purpose,
      notes:          notes          ?? this.notes,
      collectedUnits: collectedUnits ?? this.collectedUnits,
      targetUnits:    targetUnits    ?? this.targetUnits,
      donorsContacted:donorsContacted?? this.donorsContacted,
      donorsDonated:  donorsDonated  ?? this.donorsDonated,
      distanceKm:     distanceKm     ?? this.distanceKm,
      documents:      documents      ?? this.documents,
      submittedAt:    submittedAt    ?? this.submittedAt,
      approvedAt:     approvedAt     ?? this.approvedAt,
      rejectedReason: rejectedReason ?? this.rejectedReason,
      agentName:      agentName      ?? this.agentName,
      agentEmail:     agentEmail     ?? this.agentEmail,
    );
  }
}
