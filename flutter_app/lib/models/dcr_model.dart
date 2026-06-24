// Phase 7 — DCR Approvals | Manager workflow
import 'package:flutter/cupertino.dart';
import '../core/theme/app_colors.dart';

// ── DCR Status Enum ──────────────────────────────────────────────────────────

enum DcrStatus {
  pending,
  approved,
  rejected;

  String get label {
    switch (this) {
      case DcrStatus.pending:
        return 'Pending';
      case DcrStatus.approved:
        return 'Approved';
      case DcrStatus.rejected:
        return 'Rejected';
    }
  }

  Color get color {
    switch (this) {
      case DcrStatus.pending:
        return AppColors.warning;
      case DcrStatus.approved:
        return AppColors.success;
      case DcrStatus.rejected:
        return AppColors.danger;
    }
  }

  static DcrStatus fromString(String? s) {
    switch (s) {
      case 'approved':
        return DcrStatus.approved;
      case 'rejected':
        return DcrStatus.rejected;
      default:
        return DcrStatus.pending;
    }
  }
}

// ── DCR Counts ────────────────────────────────────────────────────────────────

class DcrCounts {
  final int all;
  final int pending;
  final int approved;
  final int rejected;

  const DcrCounts({
    required this.all,
    required this.pending,
    required this.approved,
    required this.rejected,
  });

  static const zero = DcrCounts(all: 0, pending: 0, approved: 0, rejected: 0);

  factory DcrCounts.fromJson(Map<String, dynamic> j) => DcrCounts(
        all: int.tryParse(j['all']?.toString() ?? '0') ?? 0,
        pending: int.tryParse(j['pending']?.toString() ?? '0') ?? 0,
        approved: int.tryParse(j['approved']?.toString() ?? '0') ?? 0,
        rejected: int.tryParse(j['rejected']?.toString() ?? '0') ?? 0,
      );
}

// ── DCR Visit ─────────────────────────────────────────────────────────────────

class DcrVisit {
  final int id;
  final int dcrSubmissionId;
  final String visitType;
  final String? facilityName;
  final String? contactPerson;
  final String? visitTime;
  final DateTime? visitDate;
  final DateTime? reportDate; // Actual report date from collection_reports
  final String? notes;
  final String? outcome;
  final int unitsCollected;

  // Reference fields
  final int? bloodBankId;
  final int? tourPlanId;
  final int? userId;
  final String? status; // draft, submitted, approved, rejected

  // Additional fields from report visit form
  final int? quantityCollected;
  final int? remainingQuantity;
  final double? price;
  final double? partAInvoicePrice;
  final double? partBInvoicePrice;
  final double? partCInvoicePrice;
  final bool? includeGst;
  final double? totalInvoicePrice;
  final int? numberOfBoxes;
  final int? numberOfUnits;
  final double? numberOfLitres;
  final int? warehouseId;
  final String? warehouseName;
  final bool? differentTransport;
  final double? gpsLat;
  final double? gpsLng;
  final String? collectionTime;

  // Additional fields from UpdateVisitReportPage (detailed blood units & sourcing)
  final int? wholeBloodUnits;
  final int? plateletsUnits;
  final int? plasmaUnits;
  final int? packedRbcUnits;
  final int? totalUnits; // Total of all blood units
  final double? invoicePricePerUnit;
  final double? gstPercent;
  final int? boxesCount;
  final String? transportMode;
  final String? courierName;
  final int? newDonorsRegistered;
  final int? repeatDonors;
  final int? donorFollowups;
  final String? contactPersonSourcing;
  final String? contactPhoneSourcing;
  final double? plasmaPrice;
  final double? sourcingGstPercent;
  final double? totalPlasmaValue;

  const DcrVisit({
    required this.id,
    required this.dcrSubmissionId,
    required this.visitType,
    this.facilityName,
    this.contactPerson,
    this.visitTime,
    this.visitDate,
    this.reportDate,
    this.notes,
    this.outcome,
    required this.unitsCollected,
    this.bloodBankId,
    this.tourPlanId,
    this.userId,
    this.status,
    this.quantityCollected,
    this.remainingQuantity,
    this.price,
    this.partAInvoicePrice,
    this.partBInvoicePrice,
    this.partCInvoicePrice,
    this.includeGst,
    this.totalInvoicePrice,
    this.numberOfBoxes,
    this.numberOfUnits,
    this.numberOfLitres,
    this.warehouseId,
    this.warehouseName,
    this.differentTransport,
    this.gpsLat,
    this.gpsLng,
    this.collectionTime,
    this.wholeBloodUnits,
    this.plateletsUnits,
    this.plasmaUnits,
    this.packedRbcUnits,
    this.totalUnits,
    this.invoicePricePerUnit,
    this.gstPercent,
    this.boxesCount,
    this.transportMode,
    this.courierName,
    this.newDonorsRegistered,
    this.repeatDonors,
    this.donorFollowups,
    this.contactPersonSourcing,
    this.contactPhoneSourcing,
    this.plasmaPrice,
    this.sourcingGstPercent,
    this.totalPlasmaValue,
  });

  factory DcrVisit.fromJson(Map<String, dynamic> j) => DcrVisit(
        id: (j['id'] as num).toInt(),
        dcrSubmissionId: int.tryParse(
                (j['dcr_submission_id'] ?? j['dcrSubmissionId'])?.toString() ??
                    '0') ??
            0,
        visitType: j['visit_type']?.toString() ?? 'clinic',
        facilityName: j['facility_name']?.toString() ??
            j['bloodBankName']?.toString() ??
            j['locationName']?.toString(),
        contactPerson: j['contact_person']?.toString(),
        visitTime: j['visit_time']?.toString(),
        visitDate: DateTime.tryParse(j['visit_date']?.toString() ?? ''),
        reportDate: DateTime.tryParse(j['report_date']?.toString() ?? ''),
        notes: j['notes']?.toString() ?? j['remarks']?.toString(),
        outcome: j['outcome']?.toString(),
        unitsCollected: int.tryParse(
                (j['units_collected'] ?? j['unitsCollected'])?.toString() ??
                    '0') ??
            0,
        bloodBankId: int.tryParse(
            (j['blood_bank_id'] ?? j['bloodBankId'])?.toString() ?? ''),
        tourPlanId: int.tryParse(
            (j['tour_plan_id'] ?? j['tourPlanId'])?.toString() ?? ''),
        userId: int.tryParse((j['user_id'] ?? j['userId'])?.toString() ?? ''),
        status: j['status']?.toString(),
        quantityCollected: int.tryParse(
            (j['quantity_collected'] ?? j['quantityCollected'])?.toString() ??
                ''),
        remainingQuantity: int.tryParse(
            (j['remaining_quantity'] ?? j['remainingQuantity'])?.toString() ??
                ''),
        price: double.tryParse((j['price'])?.toString() ?? ''),
        partAInvoicePrice: double.tryParse(
            (j['part_a_invoice_price'] ?? j['partAInvoicePrice'])?.toString() ??
                ''),
        partBInvoicePrice: double.tryParse(
            (j['part_b_invoice_price'] ?? j['partBInvoicePrice'])?.toString() ??
                ''),
        partCInvoicePrice: double.tryParse(
            (j['part_c_invoice_price'] ?? j['partCInvoicePrice'])?.toString() ??
                ''),
        includeGst: j['include_gst'] == true || j['includeGst'] == true,
        totalInvoicePrice: double.tryParse(
            (j['total_invoice_price'] ?? j['totalInvoicePrice'])?.toString() ??
                ''),
        numberOfBoxes: int.tryParse((j['number_of_boxes'] ??
                    j['numberOfBoxes'] ??
                    j['boxesCount'] ??
                    j['boxes_count'])
                ?.toString() ??
            ''),
        numberOfUnits: int.tryParse(
            (j['number_of_units'] ?? j['numberOfUnits'])?.toString() ?? ''),
        numberOfLitres: double.tryParse((j['number_of_litres'] ??
                    j['numberOfLitres'] ??
                    j['litresCollected'] ??
                    j['litres_collected'])
                ?.toString() ??
            ''),
        warehouseId: int.tryParse(
            (j['warehouse_id'] ?? j['warehouseId'])?.toString() ?? ''),
        warehouseName:
            j['warehouse_name']?.toString() ?? j['warehouseName']?.toString(),
        differentTransport: j['different_transport'] == true ||
            j['differentTransport'] == true ||
            j['different_transport'] == 1 ||
            j['differentTransport'] == 1,
        gpsLat:
            double.tryParse((j['gps_lat'] ?? j['gpsLat'])?.toString() ?? ''),
        gpsLng:
            double.tryParse((j['gps_lng'] ?? j['gpsLng'])?.toString() ?? ''),
        collectionTime:
            j['collection_time']?.toString() ?? j['collectionTime']?.toString(),
        wholeBloodUnits: int.tryParse(
            (j['whole_blood_units'] ?? j['wholeBloodUnits'])?.toString() ?? ''),
        plateletsUnits: int.tryParse(
            (j['platelets_units'] ?? j['plateletsUnits'])?.toString() ?? ''),
        plasmaUnits: int.tryParse(
            (j['plasma_units'] ?? j['plasmaUnits'])?.toString() ?? ''),
        packedRbcUnits: int.tryParse(
            (j['packed_rbc_units'] ?? j['packedRbcUnits'])?.toString() ?? ''),
        totalUnits: int.tryParse(
            (j['total_units'] ?? j['totalUnits'])?.toString() ?? ''),
        invoicePricePerUnit: double.tryParse(
            (j['invoice_price_per_unit'] ?? j['invoicePricePerUnit'])
                    ?.toString() ??
                ''),
        gstPercent: double.tryParse(
            (j['gst_percent'] ?? j['gstPercent'])?.toString() ?? ''),
        boxesCount: int.tryParse(
            (j['boxes_count'] ?? j['boxesCount'])?.toString() ?? ''),
        transportMode:
            j['transport_mode']?.toString() ?? j['transportMode']?.toString(),
        courierName:
            j['courier_name']?.toString() ?? j['courierName']?.toString(),
        newDonorsRegistered: int.tryParse(
            (j['new_donors_registered'] ?? j['newDonorsRegistered'])
                    ?.toString() ??
                ''),
        repeatDonors: int.tryParse(
            (j['repeat_donors'] ?? j['repeatDonors'])?.toString() ?? ''),
        donorFollowups: int.tryParse(
            (j['donor_followups'] ?? j['donorFollowups'])?.toString() ?? ''),
        contactPersonSourcing: j['contact_person_sourcing']?.toString() ??
            j['contactPersonSourcing']?.toString(),
        contactPhoneSourcing: j['contact_phone_sourcing']?.toString() ??
            j['contactPhoneSourcing']?.toString() ??
            j['contact_phone']?.toString() ??
            j['contactPhone']?.toString(),
        plasmaPrice: double.tryParse(
            (j['plasma_price'] ?? j['plasmaPrice'])?.toString() ?? ''),
        sourcingGstPercent: double.tryParse(
            (j['sourcing_gst_percent'] ?? j['sourcingGstPercent'])
                    ?.toString() ??
                ''),
        totalPlasmaValue: double.tryParse(
            (j['total_plasma_value'] ?? j['totalPlasmaValue'])?.toString() ??
                ''),
      );

  IconData get icon {
    switch (visitType) {
      case 'blood_bank':
        return CupertinoIcons.drop_fill;
      case 'hospital':
        return CupertinoIcons.heart_fill;
      default:
        return CupertinoIcons.building_2_fill;
    }
  }

  Color get typeColor {
    switch (visitType) {
      case 'blood_bank':
        return AppColors.danger;
      case 'hospital':
        return AppColors.primary;
      default:
        return AppColors.appleGray;
    }
  }

  String get typeLabel {
    switch (visitType) {
      case 'blood_bank':
        return 'Blood Bank';
      case 'hospital':
        return 'Hospital';
      default:
        return 'Clinic';
    }
  }
}

// ── DCR Document ─────────────────────────────────────────────────────────────

class DcrDocument {
  final int id;
  final String documentType;
  final String? fileUrl;
  final String? fileName;

  const DcrDocument({
    required this.id,
    required this.documentType,
    this.fileUrl,
    this.fileName,
  });

  factory DcrDocument.fromJson(Map<String, dynamic> j) => DcrDocument(
        id: (j['id'] as num).toInt(),
        documentType: j['document_type']?.toString() ?? 'file',
        fileUrl: (j['file_url'] ?? j['fileUrl'])?.toString(),
        fileName: (j['file_name'] ?? j['fileName'])?.toString(),
      );
}

// ── DCR Submission Model ──────────────────────────────────────────────────────

class DcrSubmission {
  final int id;
  final DcrStatus status;
  final DateTime submissionDate;
  final DateTime? submittedAt;
  final int bloodBankCount;
  final int totalVisits;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final String? rejectionRemarks;
  final DateTime? reviewedAt;

  // Agent info
  final int? agentId;
  final String agentName;
  final String agentUsername;

  // Manager info
  final int? managerId;
  final String? managerName;

  // Reviewer info
  final String? reviewerName;

  // Tour plan info
  final int? tourPlanId;
  final String? tourPlanName;
  final String? tourPlanCity;

  // Two-level approval fields (migration 016)
  final DcrStatus managerStatus;
  final String? managerRemarks;
  final String? managerStatusByName;
  final DateTime? managerStatusAt;
  final DcrStatus caStatus;
  final String? caRemarks;
  final String? caStatusByName;
  final DateTime? caStatusAt;
  final DateTime? visitDate;
  final String? travelMode;
  final double? kmTravelled;
  final String? travelRemarks;

  // Grouped submissions (migration for "multiple reports per day")
  final List<int> groupedIds;

  // Detail (loaded separately)
  final List<DcrVisit> visits;
  final List<DcrDocument> documents;

  const DcrSubmission({
    required this.id,
    required this.status,
    required this.submissionDate,
    this.submittedAt,
    required this.bloodBankCount,
    required this.totalVisits,
    this.approvedAt,
    this.rejectedAt,
    this.rejectionRemarks,
    this.reviewedAt,
    this.agentId,
    required this.agentName,
    required this.agentUsername,
    this.managerId,
    this.managerName,
    this.reviewerName,
    this.tourPlanId,
    this.tourPlanName,
    this.tourPlanCity,
    this.managerStatus = DcrStatus.pending,
    this.managerRemarks,
    this.managerStatusByName,
    this.managerStatusAt,
    this.caStatus = DcrStatus.pending,
    this.caRemarks,
    this.caStatusByName,
    this.caStatusAt,
    this.visitDate,
    this.travelMode,
    this.kmTravelled,
    this.travelRemarks,
    this.groupedIds = const [],
    this.visits = const [],
    this.documents = const [],
  });

  factory DcrSubmission.fromJson(Map<String, dynamic> j) {
    final visitsList = (j['visits'] as List<dynamic>?)
            ?.map((v) => DcrVisit.fromJson(v as Map<String, dynamic>))
            .toList() ??
        [];
    final docsList = (j['documents'] as List<dynamic>?)
            ?.map((d) => DcrDocument.fromJson(d as Map<String, dynamic>))
            .toList() ??
        [];

    return DcrSubmission(
      id: (j['id'] as num).toInt(),
      status: DcrStatus.fromString(j['status']?.toString()),
      submissionDate: DateTime.tryParse(
              (j['submission_date'] ?? j['submissionDate'])?.toString() ??
                  '') ??
          DateTime.now(),
      submittedAt: DateTime.tryParse(
          (j['submitted_at'] ?? j['submittedAt'])?.toString() ?? ''),
      bloodBankCount: int.tryParse(
              (j['blood_bank_count'] ?? j['bloodBankCount'])?.toString() ??
                  '0') ??
          0,
      totalVisits: int.tryParse(
              (j['total_visits'] ?? j['totalVisits'])?.toString() ?? '0') ??
          0,
      approvedAt: DateTime.tryParse(
          (j['approved_at'] ?? j['approvedAt'])?.toString() ?? ''),
      rejectedAt: DateTime.tryParse(
          (j['rejected_at'] ?? j['rejectedAt'])?.toString() ?? ''),
      rejectionRemarks:
          (j['rejection_remarks'] ?? j['rejectionRemarks'])?.toString(),
      reviewedAt: DateTime.tryParse(
          (j['reviewed_at'] ?? j['reviewedAt'])?.toString() ?? ''),
      agentId: int.tryParse((j['agent_id'] ?? j['agentId'])?.toString() ?? ''),
      agentName:
          (j['agent_name'] ?? j['agentName'])?.toString() ?? 'Unknown Agent',
      agentUsername:
          (j['agent_username'] ?? j['agentUsername'])?.toString() ?? '',
      managerId:
          int.tryParse((j['manager_id'] ?? j['managerId'])?.toString() ?? ''),
      managerName: (j['manager_name'] ?? j['managerName'])?.toString(),
      reviewerName: (j['reviewer_name'] ?? j['reviewerName'])?.toString(),
      tourPlanId: int.tryParse(
          (j['tour_plan_id'] ?? j['tourPlanId'])?.toString() ?? ''),
      tourPlanName: (j['tour_plan_name'] ?? j['tourPlanName'])?.toString(),
      tourPlanCity: (j['tour_plan_city'] ?? j['tourPlanCity'])?.toString(),
      managerStatus: DcrStatus.fromString(j['manager_status']?.toString()),
      managerRemarks: j['manager_remarks']?.toString(),
      managerStatusByName: j['manager_status_by_name']?.toString(),
      managerStatusAt:
          DateTime.tryParse(j['manager_status_at']?.toString() ?? ''),
      caStatus: DcrStatus.fromString(j['ca_status']?.toString()),
      caRemarks: j['ca_remarks']?.toString(),
      caStatusByName: j['ca_status_by_name']?.toString(),
      caStatusAt: DateTime.tryParse(j['ca_status_at']?.toString() ?? ''),
      visitDate: j['visit_date'] != null
          ? DateTime.tryParse(j['visit_date'].toString())
          : null,
      travelMode: (j['travel_mode'] ?? j['travelMode'])?.toString(),
      kmTravelled: double.tryParse(
          (j['km_travelled'] ?? j['kmTravelled'])?.toString() ?? ''),
      travelRemarks: (j['travel_remarks'] ?? j['travelRemarks'])?.toString(),
      groupedIds: (j['grouped_ids'] as List<dynamic>?)
              ?.map((e) => int.tryParse(e.toString()) ?? 0)
              .toList() ??
          [],
      visits: visitsList,
      documents: docsList,
    );
  }

  DcrSubmission copyWith({
    DcrStatus? status,
    String? rejectionRemarks,
    DateTime? approvedAt,
    DateTime? rejectedAt,
    DcrStatus? managerStatus,
    DcrStatus? caStatus,
    List<DcrVisit>? visits,
    List<DcrDocument>? documents,
    int? bloodBankCount,
    int? totalVisits,
    List<int>? groupedIds,
  }) {
    return DcrSubmission(
      id: id,
      status: status ?? this.status,
      submissionDate: submissionDate,
      submittedAt: submittedAt,
      bloodBankCount: bloodBankCount ?? this.bloodBankCount,
      totalVisits: totalVisits ?? this.totalVisits,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      rejectionRemarks: rejectionRemarks ?? this.rejectionRemarks,
      reviewedAt: reviewedAt,
      agentId: agentId,
      agentName: agentName,
      agentUsername: agentUsername,
      managerId: managerId,
      managerName: managerName,
      reviewerName: reviewerName,
      tourPlanId: tourPlanId,
      tourPlanName: tourPlanName,
      tourPlanCity: tourPlanCity,
      managerStatus: managerStatus ?? this.managerStatus,
      managerRemarks: managerRemarks,
      managerStatusByName: managerStatusByName,
      managerStatusAt: managerStatusAt,
      caStatus: caStatus ?? this.caStatus,
      caRemarks: caRemarks,
      caStatusByName: caStatusByName,
      caStatusAt: caStatusAt,
      visitDate: visitDate,
      groupedIds: groupedIds ?? this.groupedIds,
      visits: visits ?? this.visits,
      documents: documents ?? this.documents,
    );
  }

  /// Agent initials for avatar display.
  String get agentInitials {
    final parts = agentName.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return agentName.isNotEmpty ? agentName[0].toUpperCase() : '?';
  }

  /// Time elapsed since submission.
  String get submittedTimeAgo {
    final now = DateTime.now();
    final at = submittedAt ?? submissionDate;
    final diff = now.difference(at);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  int get hospitalCount =>
      visits.where((v) => v.visitType == 'hospital').length;
  int get clinicCount => visits.where((v) => v.visitType == 'clinic').length;
}
