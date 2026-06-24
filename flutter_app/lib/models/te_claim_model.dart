// TeClaimModel — T&E expense claim with zone classification and multi-level approval status.
// Maps to the tp_expenses backend table; zone is derived from tour plan or set on creation.

import 'package:intl/intl.dart';

// ── Enums ─────────────────────────────────────────────────────────────────────

enum ClaimZone { hq, exHq, outstation }

enum ClaimStatus { submitted, managerApproved, processed, rejected }

extension ClaimZoneLabel on ClaimZone {
  String get label => switch (this) {
        ClaimZone.hq => 'HQ',
        ClaimZone.exHq => 'Ex HQ',
        ClaimZone.outstation => 'Outstation',
      };

  static ClaimZone parse(String? v) => switch (v?.toLowerCase()) {
        'ex hq' || 'ex_hq' || 'exhq' => ClaimZone.exHq,
        'outstation' => ClaimZone.outstation,
        _ => ClaimZone.hq,
      };
}

extension ClaimStatusLabel on ClaimStatus {
  String get label => switch (this) {
        ClaimStatus.submitted => 'Submitted',
        ClaimStatus.managerApproved => 'Mgr. Approved',
        ClaimStatus.processed => 'Processed',
        ClaimStatus.rejected => 'Rejected',
      };

  static ClaimStatus parse(String? v) => switch (v?.toLowerCase()) {
        'approved' || 'manager_approved' => ClaimStatus.managerApproved,
        'processed' => ClaimStatus.processed,
        'rejected' => ClaimStatus.rejected,
        _ => ClaimStatus.submitted,
      };
}

// ── Model ─────────────────────────────────────────────────────────────────────

class TeClaimModel {
  final int id;
  final DateTime claimDate;
  final ClaimZone zone;
  final ClaimStatus status;
  final double amount;
  final String? description;
  final double food;
  final double convention;
  final double telFax;
  final double lodging;
  final double sundry;
  final bool billAvailable;
  final String? rejectionRemarks;
  final String? tourPlanName;
  final String? approvedByName;
  final DateTime? approvedAt;
  final String? managerStatus;
  final String? caStatus;
  final DateTime createdAt;

  const TeClaimModel({
    required this.id,
    required this.claimDate,
    required this.zone,
    required this.status,
    required this.amount,
    this.description,
    this.food = 0,
    this.convention = 0,
    this.telFax = 0,
    this.lodging = 0,
    this.sundry = 0,
    this.billAvailable = false,
    this.rejectionRemarks,
    this.tourPlanName,
    this.approvedByName,
    this.approvedAt,
    this.managerStatus,
    this.caStatus,
    required this.createdAt,
  });

  factory TeClaimModel.fromJson(Map<String, dynamic> j) {
    // Derive zone from tour_plan_name or description heuristic.
    // Real apps would store zone in the DB; for now we infer it.
    final rawZone =
        (j['zone'] ?? j['travel_zone'] ?? j['zone_type'])?.toString();
    final desc = (j['description'] ?? '').toString().toLowerCase();
    final zone = rawZone != null
        ? ClaimZoneExtParse.parse(rawZone)
        : desc.contains('outstation')
            ? ClaimZone.outstation
            : desc.contains('ex hq') || desc.contains('ex_hq')
                ? ClaimZone.exHq
                : ClaimZone.hq;

    return TeClaimModel(
      id: ((j['id'] ?? j['claim_id']) as num).toInt(),
      claimDate: DateTime.tryParse(
              (j['expense_date'] ?? j['date'])?.toString() ?? '') ??
          DateTime.now(),
      zone: zone,
      status: ClaimStatusExtParse.parse(j['status']?.toString()),
      amount:
          ((j['total_price'] ?? j['total_amount']) as num?)?.toDouble() ?? 0,
      description: j['description']?.toString(),
      food: (j['food'] as num?)?.toDouble() ?? 0,
      convention: (j['convention'] as num?)?.toDouble() ?? 0,
      telFax: (j['tel_fax'] as num?)?.toDouble() ?? 0,
      lodging: (j['lodging'] as num?)?.toDouble() ?? 0,
      sundry: (j['sundry'] as num?)?.toDouble() ?? 0,
      billAvailable: j['bill_available'] == true,
      rejectionRemarks: j['rejection_remarks']?.toString(),
      tourPlanName: j['tour_plan_name']?.toString(),
      approvedByName: j['approved_by_name']?.toString(),
      approvedAt: j['approved_at'] != null
          ? DateTime.tryParse(j['approved_at'].toString())
          : null,
      managerStatus: j['manager_status']?.toString(),
      caStatus: j['ca_status']?.toString(),
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  bool get isSubmitted => status == ClaimStatus.submitted;
  bool get isManagerApproved => status == ClaimStatus.managerApproved;
  bool get isProcessed => status == ClaimStatus.processed;
  bool get isRejected => status == ClaimStatus.rejected;
  bool get isPending =>
      status == ClaimStatus.submitted || status == ClaimStatus.managerApproved;

  String get formattedAmount {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    return '₹${fmt.format(amount)}';
  }

  String get formattedDate {
    return DateFormat('d MMM yyyy').format(claimDate);
  }
}

// Private extension aliases used by fromJson (avoid circular references)
extension ClaimZoneExtParse on ClaimZone {
  static ClaimZone parse(String? v) => ClaimZoneLabel.parse(v);
}

extension ClaimStatusExtParse on ClaimStatus {
  static ClaimStatus parse(String? v) => ClaimStatusLabel.parse(v);
}
