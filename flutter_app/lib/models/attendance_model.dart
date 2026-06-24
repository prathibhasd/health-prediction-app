// Phase 9 — Profile & Polish (Attendance)

/// Represents one agent_attendance row returned by the API.
class AttendanceRecord {
  final int        id;
  final int        userId;
  final DateTime   attendanceDate;

  // Check-in
  final DateTime?  checkedInAt;
  final double?    checkinLat;
  final double?    checkinLng;
  final String?    checkinAddress;
  final String?    checkinNote;

  // Check-out
  final DateTime?  checkedOutAt;
  final double?    checkoutLat;
  final double?    checkoutLng;
  final String?    checkoutAddress;
  final String?    checkoutNote;

  // Computed
  final int?       workDurationMinutes;
  final String     status; // present | half_day | absent | on_leave

  final int?       tourPlanId;
  final DateTime   createdAt;
  final DateTime   updatedAt;

  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.attendanceDate,
    this.checkedInAt,
    this.checkinLat,
    this.checkinLng,
    this.checkinAddress,
    this.checkinNote,
    this.checkedOutAt,
    this.checkoutLat,
    this.checkoutLng,
    this.checkoutAddress,
    this.checkoutNote,
    this.workDurationMinutes,
    required this.status,
    this.tourPlanId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> j) {
    return AttendanceRecord(
      id:                   (j['id']       as num).toInt(),
      userId:               (j['user_id']  as num).toInt(),
      attendanceDate:       DateTime.parse(j['attendance_date'].toString()),
      checkedInAt:          j['checked_in_at']  != null
          ? DateTime.parse(j['checked_in_at'].toString())
          : null,
      checkinLat:           (j['checkin_lat']  as num?)?.toDouble(),
      checkinLng:           (j['checkin_lng']  as num?)?.toDouble(),
      checkinAddress:       j['checkin_address']?.toString(),
      checkinNote:          j['checkin_note']?.toString(),
      checkedOutAt:         j['checked_out_at'] != null
          ? DateTime.parse(j['checked_out_at'].toString())
          : null,
      checkoutLat:          (j['checkout_lat']  as num?)?.toDouble(),
      checkoutLng:          (j['checkout_lng']  as num?)?.toDouble(),
      checkoutAddress:      j['checkout_address']?.toString(),
      checkoutNote:         j['checkout_note']?.toString(),
      workDurationMinutes:  (j['work_duration_minutes'] as num?)?.toInt(),
      status:               j['status']?.toString() ?? 'absent',
      tourPlanId:           (j['tour_plan_id'] as num?)?.toInt(),
      createdAt:            DateTime.tryParse(j['created_at']?.toString() ?? '')
                              ?? DateTime.now(),
      updatedAt:            DateTime.tryParse(j['updated_at']?.toString() ?? '')
                              ?? DateTime.now(),
    );
  }

  // ── Computed helpers ──────────────────────────────────────────────────────

  bool get isCheckedIn  => checkedInAt  != null;
  bool get isCheckedOut => checkedOutAt != null;

  /// Human-readable work duration, e.g. "8 hrs 30 mins".
  String? get workDurationLabel {
    final mins = workDurationMinutes;
    if (mins == null) return null;
    final h = mins ~/ 60;
    final m = mins % 60;
    if (h > 0 && m > 0) return '$h hr${h != 1 ? 's' : ''} $m min${m != 1 ? 's' : ''}';
    if (h > 0)          return '$h hr${h != 1 ? 's' : ''}';
    return '$m min${m != 1 ? 's' : ''}';
  }

  /// Live elapsed time since check-in (only useful when not checked out).
  Duration get elapsed =>
      isCheckedIn ? DateTime.now().difference(checkedInAt!) : Duration.zero;
}

/// Monthly attendance summary returned by GET /api/attendance/summary.
class AttendanceSummary {
  final String month;
  final int    presentDays;
  final int    absentDays;
  final int    halfDays;
  final int    leaveDays;
  final double totalHours;
  final double avgHours;

  const AttendanceSummary({
    required this.month,
    required this.presentDays,
    required this.absentDays,
    required this.halfDays,
    required this.leaveDays,
    required this.totalHours,
    required this.avgHours,
  });

  factory AttendanceSummary.fromJson(Map<String, dynamic> j) {
    return AttendanceSummary(
      month:       j['month']?.toString() ?? '',
      presentDays: (j['presentDays'] as num?)?.toInt() ?? 0,
      absentDays:  (j['absentDays']  as num?)?.toInt() ?? 0,
      halfDays:    (j['halfDays']    as num?)?.toInt() ?? 0,
      leaveDays:   (j['leaveDays']   as num?)?.toInt() ?? 0,
      totalHours:  (j['totalHours']  as num?)?.toDouble() ?? 0.0,
      avgHours:    (j['avgHours']    as num?)?.toDouble() ?? 0.0,
    );
  }

  int get totalDays => presentDays + absentDays + halfDays + leaveDays;
}

/// Profile stats returned by GET /api/profile/stats.
class ProfileStats {
  final int    toursCount;
  final int    dcrsCount;
  final int    expensesCount;
  final double expensesTotal;

  const ProfileStats({
    required this.toursCount,
    required this.dcrsCount,
    required this.expensesCount,
    required this.expensesTotal,
  });

  factory ProfileStats.fromJson(Map<String, dynamic> j) {
    return ProfileStats(
      toursCount:    (j['toursCount']    as num?)?.toInt()    ?? 0,
      dcrsCount:     (j['dcrsCount']     as num?)?.toInt()    ?? 0,
      expensesCount: (j['expensesCount'] as num?)?.toInt()    ?? 0,
      expensesTotal: (j['expensesTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
