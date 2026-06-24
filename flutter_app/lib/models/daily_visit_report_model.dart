// DailyVisitReportModel — Phase 5 Report Visits.
// Mirrors daily_visit_reports table. Also contains VisitWithCollections
// which pairs a VisitModel with its list of CollectionReportModels.

import 'collection_report_model.dart';
import 'visit_model.dart';

// ── DCR submit status ─────────────────────────────────────────────────────────

enum DCRSubmitStatus {
  draft,
  submitted,
  approved,
  rejected;

  String get label {
    switch (this) {
      case DCRSubmitStatus.draft:     return 'Draft';
      case DCRSubmitStatus.submitted: return 'Submitted';
      case DCRSubmitStatus.approved:  return 'Approved';
      case DCRSubmitStatus.rejected:  return 'Rejected';
    }
  }

  static DCRSubmitStatus parse(String? v) {
    switch (v?.toLowerCase()) {
      case 'submitted': return DCRSubmitStatus.submitted;
      case 'approved':  return DCRSubmitStatus.approved;
      case 'rejected':  return DCRSubmitStatus.rejected;
      default:          return DCRSubmitStatus.draft;
    }
  }
}

// ── Visit + collections pairing ───────────────────────────────────────────────

class VisitWithCollections {
  final VisitModel visit;
  final List<CollectionReportModel> collections;

  const VisitWithCollections({
    required this.visit,
    required this.collections,
  });

  int get totalUnits =>
      collections.fold(0, (sum, c) => sum + c.totalUnits);

  bool get hasUnsubmitted =>
      collections.any((c) => c.status == CollectionReportStatus.draft);
}

// ── Daily visit report model ──────────────────────────────────────────────────

class DailyVisitReportModel {
  final int id;
  final int userId;
  final DateTime reportDate;

  final int totalVisits;
  final int totalCollectionUnits;
  final int totalSourcingContacts;

  final DCRSubmitStatus dcrStatus;
  final DateTime? submittedAt;
  final DateTime? approvedAt;
  final String? rejectionRemarks;

  final DateTime createdAt;
  final DateTime updatedAt;

  const DailyVisitReportModel({
    required this.id,
    required this.userId,
    required this.reportDate,
    required this.totalVisits,
    required this.totalCollectionUnits,
    required this.totalSourcingContacts,
    required this.dcrStatus,
    this.submittedAt,
    this.approvedAt,
    this.rejectionRemarks,
    required this.createdAt,
    required this.updatedAt,
  });

  /// True when the DCR is in draft state — user can still submit.
  bool get canSubmitFinalDCR => dcrStatus == DCRSubmitStatus.draft;

  factory DailyVisitReportModel.fromJson(Map<String, dynamic> j) {
    return DailyVisitReportModel(
      id:                    (j['id'] as num).toInt(),
      userId:                (j['user_id'] as num).toInt(),
      reportDate:            DateTime.tryParse(j['report_date']?.toString() ?? '') ?? DateTime.now(),
      totalVisits:           (j['total_visits'] as num?)?.toInt() ?? 0,
      totalCollectionUnits:  (j['total_collection_units'] as num?)?.toInt() ?? 0,
      totalSourcingContacts: (j['total_sourcing_contacts'] as num?)?.toInt() ?? 0,
      dcrStatus:             DCRSubmitStatus.parse(j['dcr_status'] as String?),
      submittedAt:           j['submitted_at']    != null ? DateTime.tryParse(j['submitted_at'].toString())    : null,
      approvedAt:            j['approved_at']     != null ? DateTime.tryParse(j['approved_at'].toString())     : null,
      rejectionRemarks:      j['rejection_remarks'] as String?,
      createdAt:             DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt:             DateTime.tryParse(j['updated_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  DailyVisitReportModel copyWith({
    int?             id,
    int?             userId,
    DateTime?        reportDate,
    int?             totalVisits,
    int?             totalCollectionUnits,
    int?             totalSourcingContacts,
    DCRSubmitStatus? dcrStatus,
    DateTime?        submittedAt,
    DateTime?        approvedAt,
    String?          rejectionRemarks,
    DateTime?        createdAt,
    DateTime?        updatedAt,
  }) {
    return DailyVisitReportModel(
      id:                    id                    ?? this.id,
      userId:                userId                ?? this.userId,
      reportDate:            reportDate            ?? this.reportDate,
      totalVisits:           totalVisits           ?? this.totalVisits,
      totalCollectionUnits:  totalCollectionUnits  ?? this.totalCollectionUnits,
      totalSourcingContacts: totalSourcingContacts ?? this.totalSourcingContacts,
      dcrStatus:             dcrStatus             ?? this.dcrStatus,
      submittedAt:           submittedAt           ?? this.submittedAt,
      approvedAt:            approvedAt            ?? this.approvedAt,
      rejectionRemarks:      rejectionRemarks      ?? this.rejectionRemarks,
      createdAt:             createdAt             ?? this.createdAt,
      updatedAt:             updatedAt             ?? this.updatedAt,
    );
  }
}
