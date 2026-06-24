// lib/services/api_service.dart - API service for backend communication
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/patient_model.dart';

class ApiService {
  // Base URL for the FastAPI backend
  static const String baseUrl = 'http://localhost:8000';

  // Create a new patient
  static Future<Patient> createPatient(Patient patient) async {
    try {
      print('Creating patient: ${patient.fullName}');

      final response = await http.post(
        Uri.parse('$baseUrl/patients'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(patient.toJson()),
      );

      if (response.statusCode == 201) {
        print('Patient created successfully');
        return Patient.fromJson(jsonDecode(response.body));
      } else if (response.statusCode == 400) {
        throw Exception('Validation Error: ${response.body}');
      } else {
        throw Exception('Failed to create patient: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating patient: $e');
      rethrow;
    }
  }

  // Get all patients
  static Future<List<Patient>> getAllPatients() async {
    try {
      print('Fetching all patients...');

      final response = await http.get(
        Uri.parse('$baseUrl/patients'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        print('Patients fetched successfully');
        final List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList.map((json) => Patient.fromJson(json)).toList();
      } else {
        throw Exception('Failed to fetch patients: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching patients: $e');
      rethrow;
    }
  }

  // Get a single patient by ID
  static Future<Patient> getPatient(int id) async {
    try {
      print('Fetching patient with ID: $id');

      final response = await http.get(
        Uri.parse('$baseUrl/patients/$id'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        print('Patient fetched successfully');
        return Patient.fromJson(jsonDecode(response.body));
      } else if (response.statusCode == 404) {
        throw Exception('Patient not found');
      } else {
        throw Exception('Failed to fetch patient: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching patient: $e');
      rethrow;
    }
  }

  // Update a patient
  static Future<Patient> updatePatient(int id, Patient patient) async {
    try {
      print('Updating patient with ID: $id');

      final response = await http.put(
        Uri.parse('$baseUrl/patients/$id'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(patient.toJson()),
      );

      if (response.statusCode == 200) {
        print('Patient updated successfully');
        return Patient.fromJson(jsonDecode(response.body));
      } else if (response.statusCode == 404) {
        throw Exception('Patient not found');
      } else if (response.statusCode == 400) {
        throw Exception('Validation Error: ${response.body}');
      } else {
        throw Exception('Failed to update patient: ${response.statusCode}');
      }
    } catch (e) {
      print('Error updating patient: $e');
      rethrow;
    }
  }

  // Delete a patient
  static Future<void> deletePatient(int id) async {
    try {
      print('Deleting patient with ID: $id');

      final response = await http.delete(
        Uri.parse('$baseUrl/patients/$id'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 204) {
        print('Patient deleted successfully');
        return;
      } else if (response.statusCode == 404) {
        throw Exception('Patient not found');
      } else {
        throw Exception('Failed to delete patient: ${response.statusCode}');
      }
    } catch (e) {
      print('Error deleting patient: $e');
      rethrow;
    }
  }

  // Check if backend is accessible
  static Future<bool> checkConnection() async {
    try {
      print('Checking connection to backend...');

      final response = await http
          .get(
            Uri.parse('$baseUrl/'),
          )
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        print('Backend is accessible');
        return true;
      } else {
        print('Backend returned status: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('Backend is not accessible: $e');
      return false;
    }
  }
}
