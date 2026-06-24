// ClaimDetailModel — rich detail for a single T&E claim, including
// synthesised timeline, expense breakdown, and attachment list.

import 'te_claim_model.dart';

// ── Timeline ──────────────────────────────────────────────────────────────────

enum TimelineStatus { done, pending, rejected }

class TimelineEvent {
  final String         step;
  final String         title;
  final String?        actorName;
  final String?        actorRole;
  final DateTime?      timestamp;
  final String?        remarks;
  final TimelineStatus status;

  const TimelineEvent({
    required this.step,
    required this.title,
    this.actorName,
    this.actorRole,
    this.timestamp,
    this.remarks,
    required this.status,
  });

  factory TimelineEvent.fromJson(Map<String, dynamic> j) {
    final s = j['status']?.toString().toLowerCase();
    return TimelineEvent(
      step:      j['step']?.toString()       ?? '',
      title:     j['title']?.toString()      ?? '',
      actorName: j['actor_name']?.toString(),
      actorRole: j['actor_role']?.toString(),
      timestamp: j['timestamp'] != null
          ? DateTime.tryParse(j['timestamp'].toString())
          : null,
      remarks:   j['remarks']?.toString(),
      status: s == 'rejected'
          ? TimelineStatus.rejected
          : s == 'done'
              ? TimelineStatus.done
              : TimelineStatus.pending,
    );
  }
}

// ── Expense component ─────────────────────────────────────────────────────────

class ExpenseComponent {
  final String  label;
  final double  amount;
  final double? limit;

  const ExpenseComponent({
    required this.label,
    required this.amount,
    this.limit,
  });

  factory ExpenseComponent.fromJson(Map<String, dynamic> j) => ExpenseComponent(
        label:  j['label']?.toString()  ?? '',
        amount: (j['amount'] as num?)?.toDouble() ?? 0,
        limit:  (j['limit']  as num?)?.toDouble(),
      );

  bool get overLimit => limit != null && limit! > 0 && amount > limit!;
}

// ── Claim attachment ──────────────────────────────────────────────────────────

class ClaimAttachment {
  final String url;
  final String type;  // 'image' | 'pdf'
  final String label;

  const ClaimAttachment({
    required this.url,
    required this.type,
    required this.label,
  });

  factory ClaimAttachment.fromJson(Map<String, dynamic> j) => ClaimAttachment(
        url:   j['url']?.toString()   ?? '',
        type:  j['type']?.toString()  ?? 'image',
        label: j['label']?.toString() ?? 'Attachment',
      );

  bool get isImage => type == 'image';
}

// ── Claim detail ──────────────────────────────────────────────────────────────

class ClaimDetailModel {
  // Core claim fields (mirrors TeClaimModel)
  final int          id;
  final ClaimZone    zone;
  final ClaimStatus  status;
  final double       totalAmount;
  final DateTime     claimDate;
  final DateTime?    startDate;
  final DateTime?    endDate;
  final String?      destinationCity;
  final String?      travelMode;
  final String?      tourPlanName;
  final String?      userFullName;
  final String?      approvedByName;
  final DateTime?    approvedAt;
  final DateTime     createdAt;
  final String?      rejectionRemarks;
  final bool         resubmittable;
  final bool         useFlatRate;

  // Rich data
  final List<TimelineEvent>    timelineEvents;
  final List<ExpenseComponent> components;
  final List<ClaimAttachment>  attachments;

  const ClaimDetailModel({
    required this.id,
    required this.zone,
    required this.status,
    required this.totalAmount,
    required this.claimDate,
    this.startDate,
    this.endDate,
    this.destinationCity,
    this.travelMode,
    this.tourPlanName,
    this.userFullName,
    this.approvedByName,
    this.approvedAt,
    required this.createdAt,
    this.rejectionRemarks,
    this.resubmittable = false,
    this.useFlatRate   = false,
    required this.timelineEvents,
    required this.components,
    required this.attachments,
  });

  factory ClaimDetailModel.fromJson(Map<String, dynamic> j) {
    return ClaimDetailModel(
      id:              ((j['id'] ?? j['claim_id']) as num).toInt(),
      zone:            ClaimZoneExtParse.parse(j['zone']?.toString()),
      status:          ClaimStatusExtParse.parse(j['status']?.toString()),
      totalAmount:     (j['total_price'] as num?)?.toDouble() ??
                       (j['total_amount'] as num?)?.toDouble() ?? 0,
      claimDate:       DateTime.tryParse(
                           (j['expense_date'] ?? j['start_date'] ?? j['date'])
                               ?.toString() ?? '') ??
                       DateTime.now(),
      startDate:       j['start_date'] != null
                           ? DateTime.tryParse(j['start_date'].toString())
                           : null,
      endDate:         j['end_date'] != null
                           ? DateTime.tryParse(j['end_date'].toString())
                           : null,
      destinationCity: j['destination_city']?.toString(),
      travelMode:      j['travel_mode']?.toString(),
      tourPlanName:    j['tour_plan_name']?.toString(),
      userFullName:    j['user_name']?.toString(),
      approvedByName:  j['approved_by_name']?.toString(),
      approvedAt:      j['approved_at'] != null
                           ? DateTime.tryParse(j['approved_at'].toString())
                           : null,
      createdAt:       DateTime.tryParse(j['created_at']?.toString() ?? '') ??
                       DateTime.now(),
      rejectionRemarks: j['rejection_remarks']?.toString(),
      resubmittable:   j['resubmittable'] == true,
      useFlatRate:     j['use_flat_rate'] == true,
      timelineEvents:  (j['timeline_events'] as List?)
              ?.map((e) => TimelineEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      components:      (j['components'] as List?)
              ?.map((e) => ExpenseComponent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      attachments:     (j['attachments'] as List?)
              ?.map((e) => ClaimAttachment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  bool get isPending =>
      status == ClaimStatus.submitted ||
      status == ClaimStatus.managerApproved;

  bool get isRejected  => status == ClaimStatus.rejected;
  bool get isProcessed => status == ClaimStatus.processed;

  /// Display date range string, e.g. "12 Mar – 15 Mar 2025"
  String get dateRangeLabel {
    if (startDate == null) return _fmtDate(claimDate);
    if (endDate == null || endDate == startDate) return _fmtDate(startDate!);
    if (startDate!.year == endDate!.year &&
        startDate!.month == endDate!.month) {
      return '${startDate!.day} – ${_fmtDate(endDate!)}';
    }
    return '${_fmtShort(startDate!)} – ${_fmtDate(endDate!)}';
  }

  static String _fmtDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';
  static String _fmtShort(DateTime d) => '${d.day} ${_months[d.month - 1]}';
  static const _months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec',
  ];
}
