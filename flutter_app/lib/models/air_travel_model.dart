// Updated AirTravelRequest model matching the finalized database schema.

import 'package:intl/intl.dart';

final _dateFmt = DateFormat('d MMM yyyy');

class AirTravelRequest {
  final int id;
  final String status; // pending_manager, pending_coo, pending_admin, booked, rejected
  final String tripType;
  final String purpose;
  final String justification;
  final String? preferredAirline;
  final String? seatPreference;
  final String? mealPreference;
  final bool extraBaggage;
  final bool hotelRequired;
  final bool transportRequired;
  final bool managerApproved;
  final int? adminId;
  final String? airlineName;
  final String? pnrNumber;
  final double? ticketCost;
  final DateTime createdAt;
  final String? employeeName;
  final String? employeeCode;
  final String? adminNotes;
  // Urgent travel fields
  final bool isUrgent;
  final String? urgentJustification;
  final bool cooApproved;
  final int? cooId;
  final DateTime? cooApprovalDate;
  final String? cooRemarks;
  final List<JourneySegment>? segments;
  final List<Attachment>? attachments;
  final List<ApprovalLog>? logs;

  const AirTravelRequest({
    required this.id,
    required this.status,
    required this.tripType,
    required this.purpose,
    required this.justification,
    this.preferredAirline,
    this.seatPreference,
    this.mealPreference,
    this.extraBaggage = false,
    this.hotelRequired = false,
    this.transportRequired = false,
    this.managerApproved = false,
    this.adminId,
    this.airlineName,
    this.pnrNumber,
    this.ticketCost,
    required this.createdAt,
    this.employeeName,
    this.employeeCode,
    this.adminNotes,
    this.isUrgent = false,
    this.urgentJustification,
    this.cooApproved = false,
    this.cooId,
    this.cooApprovalDate,
    this.cooRemarks,
    this.segments,
    this.attachments,
    this.logs,
  });

  factory AirTravelRequest.fromJson(Map<String, dynamic> j) {
    return AirTravelRequest(
      id: (j['id'] as num).toInt(),
      status: j['status']?.toString() ?? 'pending_manager',
      tripType: j['trip_type']?.toString() ?? 'one-way',
      purpose: j['purpose']?.toString() ?? '',
      justification: j['justification']?.toString() ?? '',
      preferredAirline: j['preferred_airline']?.toString(),
      seatPreference: j['seat_preference']?.toString(),
      mealPreference: j['meal_preference']?.toString(),
      extraBaggage: j['extra_baggage'] == true,
      hotelRequired: j['hotel_required'] == true,
      transportRequired: j['transport_required'] == true,
      managerApproved: j['manager_approved'] == true,
      adminId: (j['admin_id'] as num?)?.toInt(),
      airlineName: j['airline_name']?.toString(),
      pnrNumber: j['pnr_number']?.toString(),
      ticketCost: j['ticket_cost'] != null
          ? (j['ticket_cost'] is num
              ? (j['ticket_cost'] as num).toDouble()
              : double.tryParse(j['ticket_cost'].toString()))
          : null,
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      employeeName: j['employee_name']?.toString(),
      employeeCode: j['employee_code']?.toString(),
      adminNotes: j['admin_notes']?.toString(),
      isUrgent: j['is_urgent'] == true,
      urgentJustification: j['urgent_justification']?.toString(),
      cooApproved: j['coo_approved'] == true,
      cooId: (j['coo_id'] as num?)?.toInt(),
      cooApprovalDate: DateTime.tryParse(j['coo_approval_date']?.toString() ?? ''),
      cooRemarks: j['coo_remarks']?.toString(),
      segments: j['segments'] != null ? (j['segments'] as List).map((s) => JourneySegment.fromJson(s)).toList() : null,
      attachments:
          j['attachments'] != null ? (j['attachments'] as List).map((a) => Attachment.fromJson(a)).toList() : null,
      logs: j['logs'] != null ? (j['logs'] as List).map((l) => ApprovalLog.fromJson(l)).toList() : null,
    );
  }

  String get statusLabel => switch (status) {
        'pending_manager' => 'Pending Manager',
        'pending_coo' => 'Pending COO',
        'pending_admin' => 'Pending Admin',
        'booked' => 'Booked',
        'rejected' => 'Rejected',
        'cancelled' => 'Cancelled',
        _ => status,
      };

  String get createdAtLabel => _dateFmt.format(createdAt);

  // Compatibility getters for legacy screens
  String get requestNumber => displayId;
  String get travelDateLabel => displayDate;
  String get returnDateLabel {
    if (tripType != 'round-trip' || segments == null || segments!.length < 2) return '—';
    return DateFormat('d MMM').format(segments![1].journeyDate);
  }

  String get purposeLabel => purpose;
  bool get tripConfirmed => status == 'completed';
  String? get bookingReference => pnrNumber;
  String? get ticketUrl => (attachments != null && attachments!.isNotEmpty) ? attachments!.first.filePath : null;

  String get displayRoute {
    if (segments == null || segments!.isEmpty) return 'No Route';
    if (tripType == 'multi-city') return 'Multi-city Trip';
    return '${segments!.first.fromCity} ➔ ${segments!.first.toCity}';
  }

  String get displayDate {
    if (segments == null || segments!.isEmpty) return 'N/A';
    return DateFormat('d MMM').format(segments!.first.journeyDate);
  }

  String? get destinationCity {
    if (segments == null || segments!.isEmpty) return null;
    return segments!.first.toCity;
  }

  String? get originCity {
    if (segments == null || segments!.isEmpty) return null;
    return segments!.first.fromCity;
  }

  String? get fromCity {
    if (segments == null || segments!.isEmpty) return null;
    return segments!.first.fromCity;
  }

  String? get toCity {
    if (segments == null || segments!.isEmpty) return null;
    return segments!.first.toCity;
  }

  String get displayId => '#REQ-$id';

  // Travel date getter (DateTime for sorting)
  DateTime get travelDate {
    if (segments == null || segments!.isEmpty) return DateTime.now();
    return segments!.first.journeyDate;
  }

  // Status getters
  bool get isPending => status.contains('pending');
  bool get isBooked => status == 'booked';
  bool get isSoonTravel {
    final daysDiff = travelDate.difference(DateTime.now()).inDays;
    return daysDiff > 0 && daysDiff < 15;
  }

  bool get cooApprovalRequired => status == 'pending_admin' || status == 'coo_review';
}

class JourneySegment {
  final int id;
  final String fromCity;
  final String toCity;
  final DateTime journeyDate;
  final String? timePreference;
  final int segmentOrder;

  const JourneySegment({
    required this.id,
    required this.fromCity,
    required this.toCity,
    required this.journeyDate,
    this.timePreference,
    required this.segmentOrder,
  });

  factory JourneySegment.fromJson(Map<String, dynamic> j) {
    return JourneySegment(
      id: (j['id'] as num).toInt(),
      fromCity: j['from_city']?.toString() ?? '',
      toCity: j['to_city']?.toString() ?? '',
      journeyDate: DateTime.tryParse(j['journey_date']?.toString() ?? '') ?? DateTime.now(),
      timePreference: j['time_preference']?.toString(),
      segmentOrder: (j['segment_order'] as num? ?? 0).toInt(),
    );
  }
}

class Attachment {
  final int id;
  final String filePath;

  const Attachment({required this.id, required this.filePath});

  factory Attachment.fromJson(Map<String, dynamic> j) {
    return Attachment(
      id: (j['id'] as num).toInt(),
      filePath: j['file_path'] ?? '',
    );
  }
}

class ApprovalLog {
  final int id;
  final int actionBy;
  final String? userName;
  final String actionType;
  final String? remarks;
  final DateTime actionDate;

  const ApprovalLog({
    required this.id,
    required this.actionBy,
    this.userName,
    required this.actionType,
    this.remarks,
    required this.actionDate,
  });

  factory ApprovalLog.fromJson(Map<String, dynamic> j) {
    return ApprovalLog(
      id: (j['id'] as num).toInt(),
      actionBy: (j['action_by'] as num).toInt(),
      userName: j['user_name'],
      actionType: j['action_type'] ?? '',
      remarks: j['remarks'],
      actionDate: DateTime.tryParse(j['action_date']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
