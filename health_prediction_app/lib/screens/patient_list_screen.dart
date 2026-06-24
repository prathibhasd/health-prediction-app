// lib/screens/patient_list_screen.dart - Main screen showing all patients
import 'package:flutter/material.dart';
import '../models/patient_model.dart';
import '../services/api_service.dart';
import '../widgets/patient_card.dart';
import 'add_edit_patient_screen.dart';

class PatientListScreen extends StatefulWidget {
  const PatientListScreen({Key? key}) : super(key: key);

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  List<Patient> patients = [];
  bool isLoading = true;
  String? errorMessage;
  bool backendConnected = false;

  @override
  void initState() {
    super.initState();
    _loadPatients();
    _checkConnection();
  }

  /// Load all patients from backend
  Future<void> _loadPatients() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final loadedPatients = await ApiService.getAllPatients();

      setState(() {
        patients = loadedPatients;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = 'Error loading patients: $e';
        isLoading = false;
      });
      print('Error: $e');
    }
  }

  /// Check if backend is accessible
  Future<void> _checkConnection() async {
    final connected = await ApiService.checkConnection();
    setState(() {
      backendConnected = connected;
    });
  }

  /// Delete a patient
  Future<void> _deletePatient(Patient patient) async {
    try {
      await ApiService.deletePatient(patient.id!);

      // Remove from list
      setState(() {
        patients.removeWhere((p) => p.id == patient.id);
      });

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${patient.fullName} deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting patient: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Navigate to add/edit screen
  void _navigateToAddEditScreen({Patient? patient}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditPatientScreen(patient: patient),
      ),
    );

    // Reload patients if data was modified
    if (result == true) {
      _loadPatients();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Prediction App'),
        elevation: 4,
        // Connection status indicator in top-right
        actions: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Tooltip(
                message: backendConnected ? 'Backend connected' : 'Backend not connected',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: backendConnected ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        backendConnected ? Icons.cloud_done : Icons.cloud_off,
                        color: backendConnected ? Colors.green : Colors.red,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        backendConnected ? 'Connected' : 'Disconnected',
                        style: TextStyle(
                          fontSize: 12,
                          color: backendConnected ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(),
      // Floating Action Button for adding new patient
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToAddEditScreen(),
        tooltip: 'Add New Patient',
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Build the main body based on connection and loading state
  /// Handles: disconnected state, loading state, error state, empty state, and patient list display
  Widget _buildBody() {
    if (!backendConnected) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Backend Not Connected',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Make sure the FastAPI backend is running on localhost:8000',
              style: TextStyle(color: Colors.grey, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _checkConnection,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Connection'),
            ),
          ],
        ),
      );
    }

    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              errorMessage!,
              style: const TextStyle(fontSize: 16, color: Colors.red),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadPatients,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (patients.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Patients Yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap the + button to add a new patient',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPatients,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        itemCount: patients.length,
        itemBuilder: (context, index) {
          final patient = patients[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PatientCard(
              patient: patient,
              onEdit: () => _navigateToAddEditScreen(patient: patient),
              onDelete: () => _deletePatient(patient),
            ),
          );
        },
      ),
    );
  }
}
