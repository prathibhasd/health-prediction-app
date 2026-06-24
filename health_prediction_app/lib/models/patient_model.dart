// lib/models/patient_model.dart - Patient data model
class Patient {
  final int? id;
  final String fullName;
  final DateTime dateOfBirth;
  final String email;
  final double glucose;
  final double haemoglobin;
  final double cholesterol;
  final String? remarks;

  Patient({
    this.id,
    required this.fullName,
    required this.dateOfBirth,
    required this.email,
    required this.glucose,
    required this.haemoglobin,
    required this.cholesterol,
    this.remarks,
  });

  /// Convert Patient object to JSON (for API request)
  Map<String, dynamic> toJson() {
    return {
      'full_name': fullName,
      'date_of_birth': dateOfBirth.toIso8601String().split('T')[0], // Format as YYYY-MM-DD
      'email': email,
      'glucose': glucose,
      'haemoglobin': haemoglobin,
      'cholesterol': cholesterol,
    };
  }

  /// Create Patient object from JSON (from API response)
  factory Patient.fromJson(Map<String, dynamic> json) {
    return Patient(
      id: json['id'],
      fullName: json['full_name'],
      dateOfBirth: DateTime.parse(json['date_of_birth']),
      email: json['email'],
      glucose: json['glucose'].toDouble(),
      haemoglobin: json['haemoglobin'].toDouble(),
      cholesterol: json['cholesterol'].toDouble(),
      remarks: json['remarks'],
    );
  }

  /// Create a copy of Patient with modified fields
  Patient copyWith({
    int? id,
    String? fullName,
    DateTime? dateOfBirth,
    String? email,
    double? glucose,
    double? haemoglobin,
    double? cholesterol,
    String? remarks,
  }) {
    return Patient(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      email: email ?? this.email,
      glucose: glucose ?? this.glucose,
      haemoglobin: haemoglobin ?? this.haemoglobin,
      cholesterol: cholesterol ?? this.cholesterol,
      remarks: remarks ?? this.remarks,
    );
  }
}
