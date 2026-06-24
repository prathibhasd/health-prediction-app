// lib/screens/add_edit_patient_screen.dart - Screen for adding or editing a patient
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:email_validator/email_validator.dart';
import '../models/patient_model.dart';
import '../services/api_service.dart';

class AddEditPatientScreen extends StatefulWidget {
  final Patient? patient;

  const AddEditPatientScreen({Key? key, this.patient}) : super(key: key);

  @override
  State<AddEditPatientScreen> createState() => _AddEditPatientScreenState();
}

class _AddEditPatientScreenState extends State<AddEditPatientScreen> {
  late TextEditingController fullNameController;
  late TextEditingController emailController;
  late TextEditingController glucoseController;
  late TextEditingController haemoglobinController;
  late TextEditingController cholesterolController;

  DateTime? selectedDate;
  bool isLoading = false;
  String? errorMessage;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  /// Initialize text controllers with existing data if editing
  void _initializeControllers() {
    if (widget.patient != null) {
      final patient = widget.patient!;
      fullNameController = TextEditingController(text: patient.fullName);
      emailController = TextEditingController(text: patient.email);
      glucoseController = TextEditingController(text: patient.glucose.toString());
      haemoglobinController = TextEditingController(text: patient.haemoglobin.toString());
      cholesterolController = TextEditingController(text: patient.cholesterol.toString());
      selectedDate = patient.dateOfBirth;
    } else {
      fullNameController = TextEditingController();
      emailController = TextEditingController();
      glucoseController = TextEditingController();
      haemoglobinController = TextEditingController();
      cholesterolController = TextEditingController();
    }
  }

  @override
  void dispose() {
    fullNameController.dispose();
    emailController.dispose();
    glucoseController.dispose();
    haemoglobinController.dispose();
    cholesterolController.dispose();
    super.dispose();
  }

  /// Show date picker
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  /// Submit form (create or update patient)
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a date of birth'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final patient = Patient(
        id: widget.patient?.id,
        fullName: fullNameController.text.trim(),
        dateOfBirth: selectedDate!,
        email: emailController.text.trim(),
        glucose: double.parse(glucoseController.text),
        haemoglobin: double.parse(haemoglobinController.text),
        cholesterol: double.parse(cholesterolController.text),
      );

      if (widget.patient == null) {
        // Create new patient
        await ApiService.createPatient(patient);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Patient created successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Update existing patient
        await ApiService.updatePatient(widget.patient!.id!, patient);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Patient updated successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate data was modified
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error: ${e.toString()}';
        isLoading = false;
      });
      print('Error submitting form: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.patient != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Patient' : 'Add Patient'),
        elevation: 4,
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Error message display
                  if (errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              errorMessage!,
                              style: const TextStyle(color: Colors.red, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Form card with elevation
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ========== FULL NAME FIELD ==========
                            // Required field with basic validation
                            const Text(
                              'Full Name *',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: fullNameController,
                              decoration: InputDecoration(
                                hintText: 'Enter patient full name',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                prefixIcon: const Icon(Icons.person),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Full name is required';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // ========== DATE OF BIRTH FIELD ==========
                            // Required field with date picker (past dates only)
                            const Text(
                              'Date of Birth *',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: _selectDate,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today, color: Colors.blue),
                                    const SizedBox(width: 12),
                                    Text(
                                      selectedDate != null
                                          ? DateFormat('dd MMM yyyy').format(selectedDate!)
                                          : 'Select date of birth',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: selectedDate != null ? Colors.black : Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // ========== EMAIL FIELD ==========
                            // Required field with email format validation
                            const Text(
                              'Email *',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: emailController,
                              decoration: InputDecoration(
                                hintText: 'Enter email address',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                prefixIcon: const Icon(Icons.email),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Email is required';
                                }
                                if (!EmailValidator.validate(value)) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // ========== GLUCOSE LEVEL FIELD ==========
                            // Required numeric field (positive values only)
                            // Normal range: 70-100 mg/dL (fasting)
                            const Text(
                              'Glucose (mg/dL) *',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: glucoseController,
                              decoration: InputDecoration(
                                hintText: 'Enter glucose level',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                prefixIcon: const Icon(Icons.favorite),
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Glucose is required';
                                }
                                try {
                                  final glucose = double.parse(value);
                                  if (glucose <= 0) {
                                    return 'Glucose must be positive';
                                  }
                                } catch (e) {
                                  return 'Enter a valid number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // ========== HAEMOGLOBIN LEVEL FIELD ==========
                            // Required numeric field (positive values only)
                            // Normal range: 12-16 g/dL for women, 13-18 g/dL for men
                            const Text(
                              'Haemoglobin (g/dL) *',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: haemoglobinController,
                              decoration: InputDecoration(
                                hintText: 'Enter haemoglobin level',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                prefixIcon: const Icon(Icons.opacity),
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Haemoglobin is required';
                                }
                                try {
                                  final haemoglobin = double.parse(value);
                                  if (haemoglobin <= 0) {
                                    return 'Haemoglobin must be positive';
                                  }
                                } catch (e) {
                                  return 'Enter a valid number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // ========== CHOLESTEROL LEVEL FIELD ==========
                            // Required numeric field (positive values only)
                            // Normal range: <200 mg/dL (desirable)
                            const Text(
                              'Cholesterol (mg/dL) *',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: cholesterolController,
                              decoration: InputDecoration(
                                hintText: 'Enter cholesterol level',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                prefixIcon: const Icon(Icons.bubble_chart),
                              ),
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Cholesterol is required';
                                }
                                try {
                                  final cholesterol = double.parse(value);
                                  if (cholesterol <= 0) {
                                    return 'Cholesterol must be positive';
                                  }
                                } catch (e) {
                                  return 'Enter a valid number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // ========== FORM ACTION BUTTONS ==========
                            // Submit button (Create or Update based on mode)
                            // Shows loading indicator during API call
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isLoading ? null : _submitForm,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                child: isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                        ),
                                      )
                                    : Text(
                                        isEditing ? 'Update Patient' : 'Add Patient',
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Cancel button
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: isLoading ? null : () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
