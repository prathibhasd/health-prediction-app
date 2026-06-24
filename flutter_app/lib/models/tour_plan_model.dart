// TourPlanModel — core data class for Tour Planning.
// All API responses are parsed through fromJson().

enum TourPlanType { collection, sourcing, both }

enum TourPlanStatus {
  pending,
  accepted,
  rejected,
  cancelled,
  // legacy values kept for backwards compat
  draft,
  submitted,
  approved,
  editRequested,
  collectionRequested,
}

enum TourPlanFilterType { all, collection, sourcing }

enum PlanAction {
  submitMonthly,
  requestEdit,
  requestCollection,
  accept,
  reject,
  cancel,
  delete,
}

class PendingDocumentModel {
  final String id;
  final String name;

  const PendingDocumentModel({required this.id, required this.name});

  factory PendingDocumentModel.fromJson(Map<String, dynamic> j) => PendingDocumentModel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? j['document_name']?.toString() ?? '',
      );

  @override
  String toString() => name;

  @override
  bool operator ==(Object other) => other is PendingDocumentModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class TourPlanModel {
  final String id;
  final DateTime date;
  final String bloodBankName;
  final String bloodBankId;
  final String city;
  final TourPlanType type;
  final TourPlanStatus status;
  final bool isEditable;
  final bool isCancellable;
  final bool isDeletable;
  // Additional fields
  final String? remarks;
  final int? quantity;
  final String? visitTime;
  final List<PendingDocumentModel> pendingDocuments;
  // RBE-assigned fields
  final String? agentId;
  final String? agentName;
  final String? agentRole;
  final String? agentEmployeeId;
  // Role information for permission checking
  final int? agentRoleId;

  const TourPlanModel({
    required this.id,
    required this.date,
    required this.bloodBankName,
    required this.bloodBankId,
    required this.city,
    required this.type,
    required this.status,
    required this.isEditable,
    required this.isCancellable,
    required this.isDeletable,
    this.remarks,
    this.quantity,
    this.visitTime,
    this.pendingDocuments = const [],
    this.agentId,
    this.agentName,
    this.agentRole,
    this.agentEmployeeId,
    this.agentRoleId,
  });

  factory TourPlanModel.fromJson(Map<String, dynamic> j) {
    final pendingDocs = <PendingDocumentModel>[];
    final rawDocs = j['pending_documents'] ?? j['pendingDocuments'];
    if (rawDocs is List) {
      for (final d in rawDocs) {
        if (d is Map<String, dynamic>) {
          pendingDocs.add(PendingDocumentModel.fromJson(d));
        }
      }
    }

    return TourPlanModel(
      id: j['id']?.toString() ?? '',
      date: _parseDate(j['plan_date'] ?? j['date']),
      bloodBankName: j['blood_bank_name'] ?? j['bloodBankName'] ?? '',
      bloodBankId: j['blood_bank_id']?.toString() ?? j['bloodBankId']?.toString() ?? '',
      city: j['city'] ?? '',
      type: _parseType(j['tour_plan_type'] ?? j['type']),
      status: _parseStatus(j['status']),
      isEditable: j['isEditable'] == true || j['is_editable'] == true,
      isCancellable: j['isCancellable'] == true || j['is_cancellable'] == true,
      isDeletable: j['isDeletable'] == true || j['is_deletable'] == true,
      remarks: j['remarks']?.toString(),
      quantity: (j['quantity'] as num?)?.toInt(),
      visitTime: j['visit_time']?.toString() ?? j['visitTime']?.toString(),
      pendingDocuments: pendingDocs,
      agentId: j['agent_id']?.toString(),
      agentName: j['agent_name']?.toString(),
      agentRole: j['agent_role']?.toString(),
      agentEmployeeId: j['agent_employee_id']?.toString(),
      agentRoleId: (j['agent_role_id'] as num?)?.toInt(),
    );
  }

  /// Parses a plan date robustly.
  /// Backend returns a plain date string "YYYY-MM-DD" (after the ::date cast).
  /// Older records may still carry a full ISO-8601 timestamp which could be
  /// UTC-midnight-for-IST (e.g. "2026-03-11T18:30:00.000Z" = 12 Mar IST).
  /// Calling .toLocal() on the parsed value corrects the day on IST devices.
  static DateTime _parseDate(dynamic raw) {
    final s = raw?.toString() ?? '';
    if (s.isEmpty) return DateTime.now();
    final dt = DateTime.tryParse(s);
    if (dt == null) return DateTime.now();
    // toLocal() is a no-op when the string has no timezone info (pure date),
    // but correctly shifts full UTC timestamps to the device timezone.
    final local = dt.toLocal();
    return DateTime(local.year, local.month, local.day); // strip time component
  }

  static TourPlanType _parseType(dynamic v) {
    final s = v?.toString().toLowerCase() ?? '';
    if (s == 'sourcing' || s == '2') return TourPlanType.sourcing;
    if (s == 'both' || s == '3') return TourPlanType.both;
    return TourPlanType.collection;
  }

  static TourPlanStatus _parseStatus(dynamic v) {
    switch (v?.toString().toLowerCase()) {
      case 'pending':
        return TourPlanStatus.pending;
      case 'accepted':
        return TourPlanStatus.accepted;
      case 'rejected':
        return TourPlanStatus.rejected;
      case 'cancelled':
      case 'canceled':
        return TourPlanStatus.cancelled;
      case 'submitted':
        return TourPlanStatus.submitted;
      case 'approved':
        return TourPlanStatus.approved;
      case 'edit_requested':
      case 'editrequested':
        return TourPlanStatus.editRequested;
      case 'collection_requested':
      case 'collectionrequested':
        return TourPlanStatus.collectionRequested;
      default:
        return TourPlanStatus.pending;
    }
  }

  List<PlanAction> get availableActions {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final planDay = DateTime(date.year, date.month, date.day);
    final isFutureOrToday = !planDay.isBefore(today);

    final actions = <PlanAction>[];

    // CA and RBE can accept/reject pending plans from sourcing agents (role 8)
    if (status == TourPlanStatus.pending && agentRoleId == 8) {
      actions.add(PlanAction.accept);
      actions.add(PlanAction.reject);
    }

    if (isDeletable && isFutureOrToday && status == TourPlanStatus.pending) {
      actions.add(PlanAction.delete);
    }

    return actions;
  }
}

/// Field agent shown in the manager's agent-selector.
class AgentModel {
  final int id;
  final String fullName;
  final String username;
  final int roleId;
  final String roleName;
  final String? employeeId;
  final String? city;
  final String? state;
  final String? department;
  final String? profilePictureUrl;

  const AgentModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.roleId,
    required this.roleName,
    this.employeeId,
    this.city,
    this.state,
    this.department,
    this.profilePictureUrl,
  });

  factory AgentModel.fromJson(Map<String, dynamic> j) => AgentModel(
        id: (j['id'] as num).toInt(),
        fullName: j['full_name']?.toString() ?? '',
        username: j['username']?.toString() ?? '',
        roleId: (j['role_id'] as num).toInt(),
        roleName: j['role_name']?.toString() ?? '',
        employeeId: j['employee_id']?.toString(),
        city: j['city']?.toString(),
        state: j['state']?.toString(),
        department: j['department']?.toString(),
        profilePictureUrl: j['profile_picture_url']?.toString() ?? j['profilePictureUrl']?.toString(),
      );

  @override
  String toString() => fullName;
}

/// Blood bank option used in the add-plan dropdown.
class BloodBankModel {
  final String id;
  final String name;
  final String city;

  const BloodBankModel({required this.id, required this.name, required this.city});

  factory BloodBankModel.fromJson(Map<String, dynamic> j) {
    return BloodBankModel(
      id: j['id']?.toString() ?? '',
      name: j['name'] ?? '',
      city: j['city'] ?? '',
    );
  }

  @override
  String toString() => name;

  @override
  bool operator ==(Object other) => other is BloodBankModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// City option used in the sourcing plan city dropdown.
class CityModel {
  final String id;
  final String name;
  final String? state;

  const CityModel({required this.id, required this.name, this.state});

  factory CityModel.fromJson(Map<String, dynamic> j) => CityModel(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? j['city_name']?.toString() ?? '',
        state: j['state']?.toString() ?? j['state_name']?.toString(),
      );

  @override
  String toString() => name;

  @override
  bool operator ==(Object other) => other is CityModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
