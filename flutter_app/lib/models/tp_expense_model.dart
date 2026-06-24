// TpExpenseModel — flat expense schema (food/convention/tel_fax/lodging/sundry)

enum TpExpenseStatus { pending, approved, rejected, flagged, partially_approved, processed }

enum WorkLocationType { hqAllowance, exHqAllowance, outstationAllowance }

extension WorkLocationTypeExt on WorkLocationType {
  String get label => switch (this) {
        WorkLocationType.hqAllowance => 'HQ Allowance',
        WorkLocationType.exHqAllowance => 'Ex HQ Allowance',
        WorkLocationType.outstationAllowance => 'Outstation Allowance',
      };

  String get description => switch (this) {
        WorkLocationType.hqAllowance => 'Local field work from home base (0-50 KM)',
        WorkLocationType.exHqAllowance => 'Day trips to nearby cities (50-150 KM)',
        WorkLocationType.outstationAllowance => 'Multi-city work with overnight stays (150+ KM)',
      };

  static WorkLocationType? parse(String? v) => switch (v?.toLowerCase()) {
        'hq_allowance' => WorkLocationType.hqAllowance,
        'ex_hq_allowance' => WorkLocationType.exHqAllowance,
        'outstation_allowance' => WorkLocationType.outstationAllowance,
        _ => null,
      };

  String toDb() => switch (this) {
        WorkLocationType.hqAllowance => 'hq_allowance',
        WorkLocationType.exHqAllowance => 'ex_hq_allowance',
        WorkLocationType.outstationAllowance => 'outstation_allowance',
      };
}

class TpExpenseModel {
  final int id;
  final int? tourPlanId;
  final int? dcrSubmissionId;
  final int userId;
  final DateTime expenseDate;
  final String? description;
  final double food;
  final double convention;
  final double telFax;
  final double lodging;
  final double sundry;
  final double totalPrice;
  final String? remarks;
  final bool billAvailable;
  final WorkLocationType? workLocationType;
  final double? kmTravelled;
  final TpExpenseStatus status;
  final int? approvedBy;
  final DateTime? approvedAt;
  final String? rejectionRemarks;
  final DateTime createdAt;
  // Joined fields
  final String? userName;
  final String? tourPlanName;
  final String? approvedByName;
  final Map<String, dynamic> lineItemStatuses;
  final String? managerStatus;
  final String? caStatus;
  final String? managerRemarks;
  final String? caRemarks;
  final String? travelMode;
  final String? odometerStartPhotoUrl;
  final String? odometerEndPhotoUrl;
  final String? travelTicketUrl;
  final String? gstNumber;
  final String? lodgingAttachmentUrl;
  final double? odometerStart;
  final double? odometerEnd;
  final double? fuelAmount;
  final List<TpExpenseDocumentModel> documents;

  const TpExpenseModel({
    required this.id,
    this.tourPlanId,
    this.dcrSubmissionId,
    required this.userId,
    required this.expenseDate,
    this.description,
    this.food = 0,
    this.convention = 0,
    this.telFax = 0,
    this.lodging = 0,
    this.sundry = 0,
    this.totalPrice = 0,
    this.remarks,
    this.billAvailable = false,
    this.workLocationType,
    this.kmTravelled,
    this.status = TpExpenseStatus.pending,
    this.lineItemStatuses = const {},
    this.managerStatus,
    this.caStatus,
    this.managerRemarks,
    this.caRemarks,
    this.travelMode,
    this.odometerStartPhotoUrl,
    this.odometerEndPhotoUrl,
    this.travelTicketUrl,
    this.gstNumber,
    this.lodgingAttachmentUrl,
    this.odometerStart,
    this.odometerEnd,
    this.fuelAmount,
    this.approvedBy,
    this.approvedAt,
    this.rejectionRemarks,
    required this.createdAt,
    this.userName,
    this.tourPlanName,
    this.approvedByName,
    this.documents = const [],
  });

  factory TpExpenseModel.fromJson(Map<String, dynamic> j) {
    final docs = (j['documents'] as List<dynamic>? ?? [])
        .map((d) => TpExpenseDocumentModel.fromJson(d as Map<String, dynamic>))
        .toList();
    return TpExpenseModel(
      id: (j['id'] as num).toInt(),
      tourPlanId: j['tour_plan_id'] != null ? (j['tour_plan_id'] as num).toInt() : null,
      dcrSubmissionId: j['dcr_submission_id'] != null ? (j['dcr_submission_id'] as num).toInt() : null,
      userId: (j['user_id'] as num).toInt(),
      expenseDate: DateTime.tryParse(j['expense_date']?.toString() ?? '') ?? DateTime.now(),
      description: j['description']?.toString(),
      food: _parseDouble(j['food']) ?? 0,
      convention: _parseDouble(j['convention']) ?? 0,
      telFax: _parseDouble(j['tel_fax']) ?? 0,
      lodging: _parseDouble(j['lodging']) ?? 0,
      sundry: _parseDouble(j['sundry']) ?? 0,
      totalPrice: _parseDouble(j['total_price']) ?? 0,
      remarks: j['remarks']?.toString(),
      billAvailable: j['bill_available'] == true,
      workLocationType: WorkLocationTypeExt.parse(j['work_location_type']),
      kmTravelled: _parseDouble(j['km_travelled']),
      status: _parseStatus(j['status']),
      lineItemStatuses: j['line_item_statuses'] as Map<String, dynamic>? ?? {},
      managerStatus: j['manager_status']?.toString(),
      caStatus: j['ca_status']?.toString(),
      managerRemarks: j['manager_remarks']?.toString(),
      caRemarks: j['ca_remarks']?.toString(),
      travelMode: j['travel_mode']?.toString(),
      approvedBy: j['approved_by'] != null ? (j['approved_by'] as num).toInt() : null,
      approvedAt: j['approved_at'] != null ? DateTime.tryParse(j['approved_at'].toString()) : null,
      rejectionRemarks: j['rejection_remarks']?.toString(),
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      userName: j['user_name']?.toString(),
      tourPlanName: j['tour_plan_name']?.toString(),
      approvedByName: j['approved_by_name']?.toString(),
      odometerStartPhotoUrl: j['odometer_start_photo_url']?.toString(),
      odometerEndPhotoUrl: j['odometer_end_photo_url']?.toString(),
      travelTicketUrl: j['travel_ticket_url']?.toString(),
      gstNumber: j['gst_number']?.toString(),
      lodgingAttachmentUrl: j['lodging_attachment_url']?.toString(),
      odometerStart: _parseDouble(j['odometer_start']),
      odometerEnd: _parseDouble(j['odometer_end']),
      fuelAmount: _parseDouble(j['fuel_amount']),
      documents: docs,
    );
  }

  static TpExpenseStatus _parseStatus(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'approved':
        return TpExpenseStatus.approved;
      case 'rejected':
        return TpExpenseStatus.rejected;
      case 'flagged':
        return TpExpenseStatus.flagged;
      case 'partially_approved':
        return TpExpenseStatus.partially_approved;
      case 'processed':
        return TpExpenseStatus.processed;
      default:
        return TpExpenseStatus.pending;
    }
  }

  /// Safely parse numeric values from JSON (handles string, num, or null)
  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    if (value is num) return value.toDouble();
    return null;
  }

  bool get isPending => status == TpExpenseStatus.pending;
  bool get isApproved => status == TpExpenseStatus.approved;
  bool get isRejected => status == TpExpenseStatus.rejected;

  String get statusLabel => switch (status) {
        TpExpenseStatus.pending => 'Pending',
        TpExpenseStatus.approved => 'Approved',
        TpExpenseStatus.rejected => 'Rejected',
        TpExpenseStatus.flagged => 'Flagged',
        TpExpenseStatus.partially_approved => 'Partially Approved',
        TpExpenseStatus.processed => 'Processed',
      };
}

// ─────────────────────────────────────────────────────────────────────────────
// TpExpenseDocumentModel
// ─────────────────────────────────────────────────────────────────────────────
class TpExpenseDocumentModel {
  final int id;
  final int tpExpenseId;
  final int attachmentType;
  final String attachmentUrl;
  final String? fileName;
  final int? uploadedBy;
  final DateTime createdAt;

  const TpExpenseDocumentModel({
    required this.id,
    required this.tpExpenseId,
    required this.attachmentType,
    required this.attachmentUrl,
    this.fileName,
    this.uploadedBy,
    required this.createdAt,
  });

  factory TpExpenseDocumentModel.fromJson(Map<String, dynamic> j) => TpExpenseDocumentModel(
        id: _parseInt(j['id']) ?? 0,
        tpExpenseId: _parseInt(j['tp_expense_id']) ?? 0,
        attachmentType: _parseInt(j['attachment_type']) ?? 1,
        attachmentUrl: j['attachment_url']?.toString() ?? '',
        fileName: j['file_name']?.toString(),
        uploadedBy: _parseInt(j['uploaded_by']),
        createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      );

  /// Human-readable label for attachment_type
  String get typeLabel => switch (attachmentType) {
        1 => 'Receipt / Bill',
        2 => 'Food Bill',
        3 => 'Hotel Invoice',
        4 => 'Travel Ticket',
        5 => 'Convention Receipt',
        6 => 'Odometer Reading',
        7 => 'Ticket Image',
        _ => 'Other',
      };

  /// Safely parse integer values from JSON (handles string, int, or null)
  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    if (value is num) return value.toInt();
    return null;
  }
}
