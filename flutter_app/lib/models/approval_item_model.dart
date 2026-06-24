// ApprovalItem — unified approval queue item.

import 'package:intl/intl.dart';

final _dateFmt = DateFormat('d MMM yyyy');

enum ApprovalType {
  expense,
  multiCity,
  sunday,
  airTravel,
  teamEngagement,
  teamEngagementClaim;

  static ApprovalType fromString(String s) => switch (s) {
        'multi_city'             => ApprovalType.multiCity,
        'sunday'                 => ApprovalType.sunday,
        'air_travel'             => ApprovalType.airTravel,
        'team_engagement'        => ApprovalType.teamEngagement,
        'team_engagement_claim'  => ApprovalType.teamEngagementClaim,
        _                        => ApprovalType.expense,
      };

  String get label => switch (this) {
        ApprovalType.expense             => 'Expense',
        ApprovalType.multiCity           => 'Multi-City Vehicle',
        ApprovalType.sunday              => 'Sunday Travel',
        ApprovalType.airTravel           => 'Air Travel',
        ApprovalType.teamEngagement      => 'Team Engagement',
        ApprovalType.teamEngagementClaim => 'TE Final Claim',
      };

  String get filterKey => switch (this) {
        ApprovalType.expense             => 'expenses',
        ApprovalType.multiCity           => 'expenses',
        ApprovalType.sunday              => 'overnight',
        ApprovalType.airTravel           => 'air_travel',
        ApprovalType.teamEngagement      => 'special',
        ApprovalType.teamEngagementClaim => 'special',
      };
}

class ApprovalItem {
  final String   approvalId;
  final ApprovalType type;
  final int      sourceId;
  final String   employeeName;
  final String?  designation;
  final double   amount;
  final DateTime expenseDate;
  final String?  zone;
  final String?  description;
  final DateTime submittedAt;
  final DateTime slaDeadline;
  final String?  extraLabel;

  ApprovalItem({
    required this.approvalId,
    required this.type,
    required this.sourceId,
    required this.employeeName,
    this.designation,
    required this.amount,
    required this.expenseDate,
    this.zone,
    this.description,
    required this.submittedAt,
    required this.slaDeadline,
    this.extraLabel,
  });

  factory ApprovalItem.fromJson(Map<String, dynamic> j) {
    return ApprovalItem(
      approvalId:   j['approval_id']?.toString() ?? '',
      type:         ApprovalType.fromString(j['type']?.toString() ?? ''),
      sourceId:     (j['source_id'] as num?)?.toInt() ?? 0,
      employeeName: j['employee_name']?.toString() ?? 'Unknown',
      designation:  j['designation']?.toString(),
      amount:       (j['amount'] as num?)?.toDouble() ?? 0.0,
      expenseDate:  DateTime.tryParse(j['expense_date']?.toString() ?? '') ??
                    DateTime.now(),
      zone:         j['zone']?.toString(),
      description:  j['description']?.toString(),
      submittedAt:  DateTime.parse(j['submitted_at']?.toString() ??
                    DateTime.now().toIso8601String()),
      slaDeadline:  DateTime.tryParse(j['sla_deadline']?.toString() ?? '') ??
                    DateTime.now().add(const Duration(hours: 48)),
      extraLabel:   j['extra_label']?.toString(),
    );
  }

  Duration get slaRemaining => slaDeadline.difference(DateTime.now());
  bool get isExpired   => slaRemaining.isNegative;
  bool get isUrgent    => !isExpired && slaRemaining.inHours < 4;
  bool get isWarning   => !isExpired && slaRemaining.inHours < 12;

  /// 0.0 → 1.0 (0 = just submitted, 1 = deadline reached)
  double get slaProgress {
    final totalMs = slaDeadline.difference(submittedAt).inMilliseconds;
    if (totalMs <= 0) return 1.0;
    final elapsedMs = DateTime.now().difference(submittedAt).inMilliseconds;
    return (elapsedMs / totalMs).clamp(0.0, 1.0);
  }

  String get slaLabel {
    if (isExpired) return 'Overdue!';
    final h = slaRemaining.inHours;
    final m = slaRemaining.inMinutes % 60;
    if (h >= 24) {
      final days = slaRemaining.inDays;
      return 'Approve within $days day${days == 1 ? '' : 's'}';
    }
    if (h > 0) return 'Approve within ${h}h ${m}m';
    return 'Approve within ${m}m';
  }

  String get dateLabel => _dateFmt.format(expenseDate);
}
