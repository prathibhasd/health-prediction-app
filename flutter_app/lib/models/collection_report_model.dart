// CollectionReportModel — Phase 5 Report Visits.
// Mirrors collection_reports table from phase5_report_visits.sql.

import 'package:flutter/material.dart';

// ── Status enum ───────────────────────────────────────────────────────────────

enum CollectionReportStatus {
  draft,
  submitted,
  approved,
  rejected;

  String get label {
    switch (this) {
      case CollectionReportStatus.draft:     return 'Draft';
      case CollectionReportStatus.submitted: return 'Submitted';
      case CollectionReportStatus.approved:  return 'Approved';
      case CollectionReportStatus.rejected:  return 'Rejected';
    }
  }

  Color get color {
    switch (this) {
      case CollectionReportStatus.draft:     return const Color(0xFF8E8E93);
      case CollectionReportStatus.submitted: return const Color(0xFF007AFF);
      case CollectionReportStatus.approved:  return const Color(0xFF34C759);
      case CollectionReportStatus.rejected:  return const Color(0xFFFF3B30);
    }
  }

  static CollectionReportStatus parse(String? v) {
    switch (v?.toLowerCase()) {
      case 'submitted': return CollectionReportStatus.submitted;
      case 'approved':  return CollectionReportStatus.approved;
      case 'rejected':  return CollectionReportStatus.rejected;
      default:          return CollectionReportStatus.draft;
    }
  }
}

// ── Document model ────────────────────────────────────────────────────────────

class CollectionDocument {
  final int id;
  final String filename;
  final String? fileUrl;
  final String fileType;
  final DateTime uploadedAt;

  const CollectionDocument({
    required this.id,
    required this.filename,
    this.fileUrl,
    required this.fileType,
    required this.uploadedAt,
  });

  factory CollectionDocument.fromJson(Map<String, dynamic> j) {
    return CollectionDocument(
      id:         (j['id'] as num).toInt(),
      filename:   j['filename'] as String,
      fileUrl:    j['file_url'] as String?,
      fileType:   j['file_type'] as String? ?? 'photo',
      uploadedAt: DateTime.tryParse(j['uploaded_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

// ── Main model ────────────────────────────────────────────────────────────────

class CollectionReportModel {
  final int id;
  final int visitId;
  final int userId;
  final int bloodBankId;
  final String bloodBankName;
  final String city;
  final DateTime reportDate;
  final String visitType;

  final int wholeBloodUnits;
  final int plateletsUnits;
  final int plasmaUnits;
  final int packedRbcUnits;

  final int newDonorsRegistered;
  final int repeatDonors;
  final int donorFollowups;

  final int totalUnits;
  final String? remarks;
  final String? collectionTime;
  final double? gpsLat;
  final double? gpsLng;

  final CollectionReportStatus status;
  final DateTime? submittedAt;
  final DateTime? approvedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  final List<CollectionDocument> documents;

  const CollectionReportModel({
    required this.id,
    required this.visitId,
    required this.userId,
    required this.bloodBankId,
    required this.bloodBankName,
    required this.city,
    required this.reportDate,
    required this.visitType,
    required this.wholeBloodUnits,
    required this.plateletsUnits,
    required this.plasmaUnits,
    required this.packedRbcUnits,
    required this.newDonorsRegistered,
    required this.repeatDonors,
    required this.donorFollowups,
    required this.totalUnits,
    this.remarks,
    this.collectionTime,
    this.gpsLat,
    this.gpsLng,
    required this.status,
    this.submittedAt,
    this.approvedAt,
    required this.createdAt,
    required this.updatedAt,
    this.documents = const [],
  });

  /// A report is editable when it is in draft or rejected state.
  bool get isEditable =>
      status == CollectionReportStatus.draft ||
      status == CollectionReportStatus.rejected;

  factory CollectionReportModel.fromJson(Map<String, dynamic> j) {
    final docs = (j['documents'] as List<dynamic>? ?? [])
        .map((d) => CollectionDocument.fromJson(d as Map<String, dynamic>))
        .toList();

    return CollectionReportModel(
      id:                   (j['id'] as num).toInt(),
      visitId:              (j['visit_id'] as num).toInt(),
      userId:               (j['user_id'] as num).toInt(),
      bloodBankId:          (j['blood_bank_id'] as num).toInt(),
      bloodBankName:        j['blood_bank_name'] as String? ?? '',
      city:                 j['city'] as String? ?? '',
      reportDate:           DateTime.tryParse(j['report_date']?.toString() ?? '') ?? DateTime.now(),
      visitType:            j['visit_type'] as String? ?? 'collection',
      wholeBloodUnits:      (j['whole_blood_units'] as num?)?.toInt() ?? 0,
      plateletsUnits:       (j['platelets_units'] as num?)?.toInt() ?? 0,
      plasmaUnits:          (j['plasma_units'] as num?)?.toInt() ?? 0,
      packedRbcUnits:       (j['packed_rbc_units'] as num?)?.toInt() ?? 0,
      newDonorsRegistered:  (j['new_donors_registered'] as num?)?.toInt() ?? 0,
      repeatDonors:         (j['repeat_donors'] as num?)?.toInt() ?? 0,
      donorFollowups:       (j['donor_followups'] as num?)?.toInt() ?? 0,
      totalUnits:           (j['total_units'] as num?)?.toInt() ?? 0,
      remarks:              j['remarks'] as String?,
      collectionTime:       j['collection_time'] as String?,
      gpsLat:               (j['gps_lat'] as num?)?.toDouble(),
      gpsLng:               (j['gps_lng'] as num?)?.toDouble(),
      status:               CollectionReportStatus.parse(j['status'] as String?),
      submittedAt:          j['submitted_at'] != null ? DateTime.tryParse(j['submitted_at'].toString()) : null,
      approvedAt:           j['approved_at']  != null ? DateTime.tryParse(j['approved_at'].toString())  : null,
      createdAt:            DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt:            DateTime.tryParse(j['updated_at']?.toString() ?? '') ?? DateTime.now(),
      documents:            docs,
    );
  }

  CollectionReportModel copyWith({
    int?                       id,
    int?                       visitId,
    int?                       userId,
    int?                       bloodBankId,
    String?                    bloodBankName,
    String?                    city,
    DateTime?                  reportDate,
    String?                    visitType,
    int?                       wholeBloodUnits,
    int?                       plateletsUnits,
    int?                       plasmaUnits,
    int?                       packedRbcUnits,
    int?                       newDonorsRegistered,
    int?                       repeatDonors,
    int?                       donorFollowups,
    int?                       totalUnits,
    String?                    remarks,
    String?                    collectionTime,
    double?                    gpsLat,
    double?                    gpsLng,
    CollectionReportStatus?    status,
    DateTime?                  submittedAt,
    DateTime?                  approvedAt,
    DateTime?                  createdAt,
    DateTime?                  updatedAt,
    List<CollectionDocument>?  documents,
  }) {
    return CollectionReportModel(
      id:                  id                  ?? this.id,
      visitId:             visitId             ?? this.visitId,
      userId:              userId              ?? this.userId,
      bloodBankId:         bloodBankId         ?? this.bloodBankId,
      bloodBankName:       bloodBankName       ?? this.bloodBankName,
      city:                city                ?? this.city,
      reportDate:          reportDate          ?? this.reportDate,
      visitType:           visitType           ?? this.visitType,
      wholeBloodUnits:     wholeBloodUnits     ?? this.wholeBloodUnits,
      plateletsUnits:      plateletsUnits      ?? this.plateletsUnits,
      plasmaUnits:         plasmaUnits         ?? this.plasmaUnits,
      packedRbcUnits:      packedRbcUnits      ?? this.packedRbcUnits,
      newDonorsRegistered: newDonorsRegistered ?? this.newDonorsRegistered,
      repeatDonors:        repeatDonors        ?? this.repeatDonors,
      donorFollowups:      donorFollowups      ?? this.donorFollowups,
      totalUnits:          totalUnits          ?? this.totalUnits,
      remarks:             remarks             ?? this.remarks,
      collectionTime:      collectionTime      ?? this.collectionTime,
      gpsLat:              gpsLat              ?? this.gpsLat,
      gpsLng:              gpsLng              ?? this.gpsLng,
      status:              status              ?? this.status,
      submittedAt:         submittedAt         ?? this.submittedAt,
      approvedAt:          approvedAt          ?? this.approvedAt,
      createdAt:           createdAt           ?? this.createdAt,
      updatedAt:           updatedAt           ?? this.updatedAt,
      documents:           documents           ?? this.documents,
    );
  }
}
