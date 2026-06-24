// lib/models/lodging_boarding_model.dart

class LodgingBoardingAssignment {
  final int id;
  final int userId;
  final int assignedByUserId;
  final String eventName;
  final DateTime eventDate;
  final String location;
  final String? lodgingArrangement;
  final Map<String, dynamic>? lodgingDetails;
  final String? boardingArrangement;
  final Map<String, dynamic>? boardingDetails;
  final String? travelArrangement;
  final Map<String, dynamic>? travelDetails;
  final String status; // assigned, confirmed, completed, cancelled
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  // Joined fields
  final String? userName;
  final String? userEmail;
  final String? assignedByName;

  const LodgingBoardingAssignment({
    required this.id,
    required this.userId,
    required this.assignedByUserId,
    required this.eventName,
    required this.eventDate,
    required this.location,
    this.lodgingArrangement,
    this.lodgingDetails,
    this.boardingArrangement,
    this.boardingDetails,
    this.travelArrangement,
    this.travelDetails,
    required this.status,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.userName,
    this.userEmail,
    this.assignedByName,
  });

  factory LodgingBoardingAssignment.fromJson(Map<String, dynamic> j) {
    return LodgingBoardingAssignment(
      id: (j['id'] as num).toInt(),
      userId: (j['user_id'] as num).toInt(),
      assignedByUserId: (j['assigned_by_user_id'] as num).toInt(),
      eventName: j['event_name']?.toString() ?? '',
      eventDate: DateTime.tryParse(j['event_date']?.toString() ?? '') ?? DateTime.now(),
      location: j['location']?.toString() ?? '',
      lodgingArrangement: j['lodging_arrangement']?.toString(),
      lodgingDetails: j['lodging_details'] is Map ? Map<String, dynamic>.from(j['lodging_details']) : null,
      boardingArrangement: j['boarding_arrangement']?.toString(),
      boardingDetails: j['boarding_details'] is Map ? Map<String, dynamic>.from(j['boarding_details']) : null,
      travelArrangement: j['travel_arrangement']?.toString(),
      travelDetails: j['travel_details'] is Map ? Map<String, dynamic>.from(j['travel_details']) : null,
      status: j['status']?.toString() ?? 'assigned',
      notes: j['notes']?.toString(),
      createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(j['updated_at']?.toString() ?? '') ?? DateTime.now(),
      userName: j['user_name']?.toString(),
      userEmail: j['email']?.toString(),
      assignedByName: j['assigned_by_name']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'event_name': eventName,
        'event_date': eventDate.toIso8601String().split('T')[0],
        'location': location,
        'lodging_arrangement': lodgingArrangement,
        'lodging_details': lodgingDetails,
        'boarding_arrangement': boardingArrangement,
        'boarding_details': boardingDetails,
        'travel_arrangement': travelArrangement,
        'travel_details': travelDetails,
        'notes': notes,
      };

  String get statusLabel => switch (status) {
        'assigned' => 'Assigned',
        'confirmed' => 'Confirmed',
        'completed' => 'Completed',
        'cancelled' => 'Cancelled',
        _ => status,
      };

  bool get isAssigned => status == 'assigned';
  bool get isConfirmed => status == 'confirmed';
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
}

class SimpleUser {
  final int id;
  final String fullName;
  final String email;
  final String? roleName;

  const SimpleUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.roleName,
  });

  factory SimpleUser.fromJson(Map<String, dynamic> j) => SimpleUser(
        id: (j['id'] as num).toInt(),
        fullName: j['full_name']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        roleName: j['role_name']?.toString(),
      );
}
