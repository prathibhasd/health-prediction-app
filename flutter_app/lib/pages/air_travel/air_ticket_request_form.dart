import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../services/air_ticket_service.dart';
import '../../url_api.dart';

class AirTicketRequestForm extends StatefulWidget {
  const AirTicketRequestForm({super.key});

  @override
  State<AirTicketRequestForm> createState() => _AirTicketRequestFormState();
}

class _AirTicketRequestFormState extends State<AirTicketRequestForm> {
  final _formKey = GlobalKey<FormState>();

  // Employee Details (Read-only)
  String _empId = '';
  String _empName = '';
  String _department = '';
  String _designation = '';

  // Travel Details
  String _tripType = 'one-way';
  String _purpose = 'Business Visit';

  // Multi-city Segments (used even for one-way/round-trip to simplify logic)
  final List<_SegmentData> _segments = [];

  // Preferences
  final _preferredAirlineController = TextEditingController();
  String _seatPref = 'Window';
  String _mealPref = 'Veg';
  bool _extraBaggage = false;

  // Additional Services
  bool _hotelRequired = false;
  bool _transportRequired = false;

  // Urgent Travel Fields
  bool _isUrgent = false;
  final _urgentJustificationController = TextEditingController();

  // Justification & Attachments
  final _justificationController = TextEditingController();
  final List<String> _attachmentUrls = [];
  final List<String> _attachmentNames = [];
  bool _isUploading = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadEmployeeDetails();
    _addSegment(); // Initial segment
  }

  Future<void> _loadEmployeeDetails() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userStr = prefs.getString('pg_user');
      if (userStr != null) {
        final u = jsonDecode(userStr);
        setState(() {
          _empId = (u['employeeId'] ?? u['employee_code'] ?? u['id'] ?? '').toString();
          _empName = (u['fullName'] ?? u['name'] ?? '').toString();
          _department = (u['department'] ?? 'Field Operations').toString();
          _designation = (u['designation'] ?? 'Field Agent').toString();
        });
      }
    } catch (_) {}
  }

  void _addSegment() {
    setState(() => _segments.add(_SegmentData()));
  }

  void _removeSegment(int index) {
    if (_segments.length > 1) {
      setState(() => _segments.removeAt(index));
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() => _isUploading = true);
      try {
        final file = File(result.files.single.path!);
        final bytes = await file.readAsBytes();
        final res = await ApiService.uploadTeFile(bytes, result.files.single.name);
        if (res['success'] == true) {
          setState(() {
            _attachmentUrls.add(res['url']);
            _attachmentNames.add(result.files.single.name);
          });
        } else {
          _showError(res['error']?.toString() ?? 'Upload failed');
        }
      } catch (e) {
        _showError('Upload failed: $e');
      } finally {
        setState(() => _isUploading = false);
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: AppColors.danger));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // Validation: All segments must have date
    for (var s in _segments) {
      if (s.date == null) {
        _showError('Please select date for all segments');
        return;
      }
    }

    if (_tripType == 'round-trip' && _segments.length < 2) {
      _showError('Round trip requires at least 2 segments (Departure and Return)');
      return;
    }

    // Validation: If urgent, justification is mandatory
    if (_isUrgent && _urgentJustificationController.text.trim().isEmpty) {
      _showError('Urgent justification is required for urgent travel requests');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final data = {
        'trip_type': _tripType,
        'purpose': _purpose,
        'justification': _justificationController.text,
        'preferred_airline': _preferredAirlineController.text,
        'seat_preference': _seatPref,
        'meal_preference': _mealPref,
        'extra_baggage': _extraBaggage,
        'hotel_required': _hotelRequired,
        'transport_required': _transportRequired,
        'is_urgent': _isUrgent,
        'urgent_justification': _isUrgent ? _urgentJustificationController.text : null,
        'segments': _segments.map((s) => s.toJson()).toList(),
        'attachment_urls': _attachmentUrls,
      };

      await AirTicketService.submitRequest(data);
      if (mounted) {
        final msg = _isUrgent
            ? 'Urgent request submitted for Manager approval (will route to COO)'
            : 'Request submitted for Manager approval';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: AppColors.success));
        context.pop(true);
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.primary), onPressed: () => context.pop()),
        title: Text('New Air Ticket Request', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Employee Details'),
              _buildReadOnlyCard(),
              const SizedBox(height: 24),
              _buildSectionTitle('Travel Type'),
              _buildTravelDetails(),
              const SizedBox(height: 24),
              _buildSectionTitle('Journey Segments'),
              _buildJourneySegments(),
              const SizedBox(height: 24),
              _buildSectionTitle('Preferences & More'),
              _buildPreferences(),
              _buildAdditionalServices(),
              const SizedBox(height: 24),
              _buildSectionTitle('Urgent Travel (Optional)'),
              _buildUrgentTravelFields(),
              const SizedBox(height: 24),
              _buildSectionTitle('Justification & Attachments'),
              _buildJustificationAndAttachments(),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: CupertinoButton(
                  color: AppColors.primary,
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const CupertinoActivityIndicator(color: Colors.white)
                      : const Text('Submit Request', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(title.toUpperCase(),
          style: AppTypography.caption
              .copyWith(fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 1.2)),
    );
  }

  Widget _buildReadOnlyCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.separator)),
      child: Column(
        children: [
          _buildDetailRow('Employee ID', _empId),
          _buildDetailRow('Name', _empName),
          _buildDetailRow('Department', _department),
          _buildDetailRow('Designation', _designation),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
          Text(value, style: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildTravelDetails() {
    return Column(
      children: [
        _buildDropdown('Trip Type', _tripType, ['one-way', 'round-trip', 'multi-city'], (v) {
          setState(() {
            _tripType = v!;
            if (_tripType == 'round-trip' && _segments.length < 2) _addSegment();
            if (_tripType == 'one-way' && _segments.length > 1) _segments.removeRange(1, _segments.length);
          });
        }),
        const SizedBox(height: 12),
        _buildDropdown(
            'Purpose',
            _purpose,
            ['Business Visit', 'Training', 'Meeting', 'Conference', 'Relocation', 'Other'],
            (v) => setState(() => _purpose = v!)),
      ],
    );
  }

  Widget _buildJourneySegments() {
    return Column(
      children: [
        ...List.generate(_segments.length, (i) {
          final s = _segments[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.separator)),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Segment ${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                    if (_tripType == 'multi-city' && _segments.length > 1)
                      IconButton(
                          icon: const Icon(CupertinoIcons.minus_circle, color: AppColors.danger),
                          onPressed: () => _removeSegment(i)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildTextField('From City', s.fromCtrl, 'Origin', required: true)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildTextField('To City', s.toCtrl, 'Destination', required: true)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildDatePicker('Date', s.date, (d) => setState(() => s.date = d))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _buildDropdown('Time Pref.', s.timePref, ['Morning', 'Afternoon', 'Evening', 'Night'],
                            (v) => setState(() => s.timePref = v))),
                  ],
                ),
              ],
            ),
          );
        }),
        if (_tripType == 'multi-city')
          CupertinoButton(
            onPressed: _addSegment,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [Icon(CupertinoIcons.add_circled), SizedBox(width: 8), Text('Add Destination')],
            ),
          ),
      ],
    );
  }

  Widget _buildPreferences() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.separator)),
      child: Column(
        children: [
          _buildTextField('Preferred Airline', _preferredAirlineController, 'Optional'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _buildDropdown('Seat Pref.', _seatPref, ['Window', 'Aisle', 'Middle', 'Any'],
                      (v) => setState(() => _seatPref = v!))),
              const SizedBox(width: 12),
              Expanded(
                  child: _buildDropdown('Meal Pref.', _mealPref, ['Veg', 'Non-Veg', 'Jain', 'None'],
                      (v) => setState(() => _mealPref = v!))),
            ],
          ),
          const SizedBox(height: 12),
          _buildSwitch('Extra Baggage Required', _extraBaggage, (v) => setState(() => _extraBaggage = v)),
        ],
      ),
    );
  }

  Widget _buildAdditionalServices() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.separator)),
        child: Column(
          children: [
            _buildSwitch('Hotel Required', _hotelRequired, (v) => setState(() => _hotelRequired = v)),
            const Divider(height: 16),
            _buildSwitch('Local Transport Required', _transportRequired, (v) => setState(() => _transportRequired = v)),
          ],
        ),
      ),
    );
  }

  Widget _buildUrgentTravelFields() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _isUrgent ? AppColors.danger : AppColors.separator),
        boxShadow: _isUrgent ? [BoxShadow(color: AppColors.danger.withOpacity(0.1), blurRadius: 8)] : null,
      ),
      child: Column(
        children: [
          _buildSwitch('Mark as Urgent Travel', _isUrgent, (v) => setState(() => _isUrgent = v)),
          if (_isUrgent) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                'Urgent requests will be routed to COO for approval after manager review',
                style: AppTypography.footnote.copyWith(color: AppColors.warning, fontStyle: FontStyle.italic),
              ),
            ),
            const SizedBox(height: 12),
            _buildTextField(
              'Urgent Justification',
              _urgentJustificationController,
              'Explain why this travel is urgent and cannot be postponed',
              maxLines: 3,
              required: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJustificationAndAttachments() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField('Justification', _justificationController, 'Explain why this trip is necessary',
            maxLines: 3, required: true),
        const SizedBox(height: 16),
        const Text('Attachments', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...List.generate(
            _attachmentUrls.length,
            (i) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.appleGray6, borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      const Icon(CupertinoIcons.doc, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_attachmentNames[i], overflow: TextOverflow.ellipsis)),
                      IconButton(
                          icon: const Icon(CupertinoIcons.trash, size: 18, color: AppColors.danger),
                          onPressed: () => setState(() {
                                _attachmentUrls.removeAt(i);
                                _attachmentNames.removeAt(i);
                              })),
                    ],
                  ),
                )),
        CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _isUploading ? null : _pickFile,
            child: _isUploading
                ? const CupertinoActivityIndicator()
                : const Row(children: [
                    Icon(CupertinoIcons.paperclip),
                    SizedBox(width: 8),
                    Text('Attach Document (Passport, Visa, etc.)')
                  ])),
      ],
    );
  }

  // --- UI Helpers (mostly reused from previous version with minor tweaks) ---

  Widget _buildTextField(String label, TextEditingController ctrl, String hint,
      {int maxLines = 1, bool required = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label + (required ? ' *' : ''), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppColors.cardBackground,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.separator)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.separator)),
          ),
          validator: required ? (v) => (v == null || v.isEmpty) ? 'Required' : null : null,
        ),
      ],
    );
  }

  Widget _buildDropdown(String label, String? current, List<String> items, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.separator)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: current,
              items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDatePicker(String label, DateTime? date, ValueChanged<DateTime> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 6),
        InkWell(
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: date ?? DateTime.now().add(const Duration(days: 1)),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (d != null) onChanged(d);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.separator)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(date == null ? 'Select Date' : DateFormat('dd/MM/yy').format(date)),
                const Icon(CupertinoIcons.calendar, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSwitch(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        CupertinoSwitch(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _SegmentData {
  final fromCtrl = TextEditingController();
  final toCtrl = TextEditingController();
  DateTime? date;
  String? timePref = 'Morning';

  Map<String, dynamic> toJson() => {
        'from_city': fromCtrl.text,
        'to_city': toCtrl.text,
        'journey_date': date != null ? DateFormat('yyyy-MM-dd').format(date!) : null,
        'time_preference': timePref,
      };
}
