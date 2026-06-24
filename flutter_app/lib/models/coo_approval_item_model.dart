// CooApprovalItem — unified COO approval queue item.

import 'package:intl/intl.dart';

final _dateFmt = DateFormat('d MMM yyyy');

enum CooApprovalTab { urgentAir, sundayTravel, lateSubmission, teamEngagement }

enum CooRiskLevel { none, low, medium, high }

class CooRiskFlag {
  final String label;
  final String detail;
  final CooRiskLevel level;

  const CooRiskFlag({
    required this.label,
    required this.detail,
    this.level = CooRiskLevel.medium,
  });

  factory CooRiskFlag.fromJson(Map<String, dynamic> j) => CooRiskFlag(
        label:  j['label']?.toString() ?? '',
        detail: j['detail']?.toString() ?? '',
        level:  _levelFromString(j['level']?.toString()),
      );

  static CooRiskLevel _levelFromString(String? s) => switch (s) {
        'high'   => CooRiskLevel.high,
        'low'    => CooRiskLevel.low,
        'none'   => CooRiskLevel.none,
        _        => CooRiskLevel.medium,
      };
}

class CooApprovalItem {
  final String   approvalId;
  final CooApprovalTab tab;
  final int      sourceId;
  final String   employeeName;
  final String?  designation;
  final String?  managerName;
  final double   amount;
  final DateTime expenseDate;
  final String?  description;
  final DateTime submittedAt;
  final DateTime slaDeadline;
  final bool     isUrgent;
  final List<CooRiskFlag> riskFlags;
  final Map<String, dynamic> details;
  final Map<String, dynamic>? dismissedFlags;
  // Late submission specific
  final String?  month;
  final String?  reason;
  // Team engagement specific
  final String?  quarter;
  final int?     memberCount;

  CooApprovalItem({
    required this.approvalId,
    required this.tab,
    required this.sourceId,
    required this.employeeName,
    this.designation,
    this.managerName,
    required this.amount,
    required this.expenseDate,
    this.description,
    required this.submittedAt,
    required this.slaDeadline,
    this.isUrgent = false,
    this.riskFlags = const [],
    this.details = const {},
    this.dismissedFlags,
    this.month,
    this.reason,
    this.quarter,
    this.memberCount,
  });

  factory CooApprovalItem.fromJson(
      Map<String, dynamic> j, CooApprovalTab tab) {
    final flags = (j['risk_flags'] as List<dynamic>? ?? [])
        .map((f) => CooRiskFlag.fromJson(f as Map<String, dynamic>))
        .toList();

    return CooApprovalItem(
      approvalId:    j['approval_id']?.toString() ?? '',
      tab:           tab,
      sourceId:      (j['source_id'] as num?)?.toInt() ?? 0,
      employeeName:  j['employee_name']?.toString() ?? 'Unknown',
      designation:   j['designation']?.toString(),
      managerName:   j['manager_name']?.toString(),
      amount:        (j['amount'] as num?)?.toDouble() ?? 0.0,
      expenseDate:   DateTime.tryParse(j['expense_date']?.toString() ?? '') ??
                     DateTime.now(),
      description:   j['description']?.toString(),
      submittedAt:   DateTime.tryParse(j['submitted_at']?.toString() ?? '') ??
                     DateTime.now(),
      slaDeadline:   DateTime.tryParse(j['sla_deadline']?.toString() ?? '') ??
                     DateTime.now().add(const Duration(hours: 48)),
      isUrgent:      j['is_urgent'] == true,
      riskFlags:     flags,
      details:       (j['details'] as Map<String, dynamic>?) ?? {},
      dismissedFlags: j['dismissed_flags'] as Map<String, dynamic>?,
      month:         j['month']?.toString(),
      reason:        j['reason']?.toString(),
      quarter:       j['quarter']?.toString(),
      memberCount:   (j['member_count'] as num?)?.toInt(),
    );
  }

  Duration get slaRemaining => slaDeadline.difference(DateTime.now());
  bool get slaExpired  => slaRemaining.isNegative;
  bool get slaWarning  => !slaExpired && slaRemaining.inHours < 6;

  double get slaProgress {
    final totalMs = slaDeadline.difference(submittedAt).inMilliseconds;
    if (totalMs <= 0) return 1.0;
    final elapsedMs = DateTime.now().difference(submittedAt).inMilliseconds;
    return (elapsedMs / totalMs).clamp(0.0, 1.0);
  }

  String get slaLabel {
    if (slaExpired) return 'Overdue!';
    final h = slaRemaining.inHours;
    final m = slaRemaining.inMinutes % 60;
    if (h >= 24) {
      final d = slaRemaining.inDays;
      return 'Within $d day${d == 1 ? '' : 's'}';
    }
    if (h > 0) return 'Within ${h}h ${m}m';
    return 'Within ${m}m';
  }

  String get dateLabel => _dateFmt.format(expenseDate);

  bool get hasDismissedFlags =>
      dismissedFlags != null && dismissedFlags!.isNotEmpty;
}
