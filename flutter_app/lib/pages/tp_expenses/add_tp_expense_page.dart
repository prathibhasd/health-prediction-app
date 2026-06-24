// Add TP Expense Page — create a new flat expense claim
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tp_expense_model.dart';
import '../../models/reference_models.dart';
import '../../widgets/entitlement_card.dart';
import '../../url_api.dart';

// ── GST Validation Helper ─────────────────────────────────────────────────

/// Validates Indian GST number format
bool isValidGST(String gstNumber) {
  if (gstNumber.isEmpty) return false;
  final regex = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}$');
  return regex.hasMatch(gstNumber.trim().toUpperCase());
}

String? validateGSTNumber(String? value) {
  if (value == null || value.isEmpty) {
    return 'GST number is required';
  }
  if (!isValidGST(value)) {
    return 'Invalid GST format (e.g., 27AAPPL1234A1Z5)';
  }
  return null;
}

class AddTpExpensePage extends StatefulWidget {
  final int? tourPlanId;
  const AddTpExpensePage({super.key, this.tourPlanId});

  @override
  State<AddTpExpensePage> createState() => _AddTpExpensePageState();
}

class _AddTpExpensePageState extends State<AddTpExpensePage> {
  final _formKey = GlobalKey<FormState>();
  DateTime _date = DateTime.now();
  final _descCtrl = TextEditingController();
  final _foodCtrl = TextEditingController(text: '0');
  final _convCtrl = TextEditingController(text: '0');
  final _telCtrl = TextEditingController(text: '0');
  final _lodgeCtrl = TextEditingController(text: '0');
  final _sundryCtrl = TextEditingController(text: '0');
  final _kmCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  final _odoStartCtrl = TextEditingController();
  final _odoEndCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();

  bool _billAvailable = false;
  bool _isSaving = false;
  File? _lodgingAttachment;
  String? _attachmentFileName;
  Uint8List? _attachmentBytes; // For web support
  WorkLocationType? _selectedWorkLocation;
  String _selectedCityType = 'non_metro'; // 'metro' or 'non_metro'
  CityModel? _selectedCity;
  List<CityModel> _allCities = [];
  bool _citiesLoading = false;

  // Entitlement Card State
  String? _entitlementZone;
  double? _entitlementDailyAllowance;
  double? _entitlementFuelRate;
  double? _entitlementLodgingMetro;
  double? _entitlementLodgingNonMetro;
  double? _entitlementBoarding;
  double? _entitlementFlatRate;
  List<String> _entitlementRules = [];
  bool _entitlementLoading = false;
  String? _entitlementError;

  // Overnight stay option (only for EX_HQ)
  bool _requestOvernightApproval = false;

  // Fuel claim
  bool _fuelClaimEnabled = false;
  XFile? _odometerStartPhoto;
  XFile? _odometerEndPhoto;
  XFile? _travelTicketPhoto;
  final ImagePicker _imagePicker = ImagePicker();

  // Travel Modes
  List<Map<String, dynamic>> _travelModes = [];
  String? _selectedTravelMode;
  bool _travelModesLoading = false;

  bool get _isTicketRequired =>
      _selectedWorkLocation == WorkLocationType.exHqAllowance ||
      _selectedWorkLocation == WorkLocationType.outstationAllowance;

  double get _total => (_parse(_foodCtrl) +
      _parse(_convCtrl) +
      _parse(_telCtrl) +
      _parse(_lodgeCtrl) +
      _parse(_sundryCtrl) +
      _calculateFuelAmount());

  double _calculateFuelAmount() {
    if (!_fuelClaimEnabled) return 0;
    final start = double.tryParse(_odoStartCtrl.text) ?? 0;
    final end = double.tryParse(_odoEndCtrl.text) ?? 0;
    if (end <= start) return 0;
    return (end - start) * 6.0; // Rs. 6 per KM as per request
  }

  double _parse(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '')) ?? 0;

  bool _isValidKmForType() {
    if (_selectedWorkLocation == null) return true;
    final km = double.tryParse(_kmCtrl.text) ?? 0;

    switch (_selectedWorkLocation!) {
      case WorkLocationType.hqAllowance:
        return km >= 0 && km <= 50;
      case WorkLocationType.exHqAllowance:
        return km > 50 && km <= 150;
      case WorkLocationType.outstationAllowance:
        return km > 150;
    }
  }

  String? _getKmErrorMessage() {
    if (_selectedWorkLocation == null || _kmCtrl.text.isEmpty) return null;
    if (!_isValidKmForType()) {
      switch (_selectedWorkLocation!) {
        case WorkLocationType.hqAllowance:
          return 'KM should be between 0-50 for HQ Allowance';
        case WorkLocationType.exHqAllowance:
          return 'KM should be between 50-150 for Ex HQ Allowance';
        case WorkLocationType.outstationAllowance:
          return 'KM should be 150 or more for Outstation Allowance';
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadCities();
    _loadTravelModes();
    _lodgeCtrl.addListener(() => setState(() {}));
    _odoStartCtrl.addListener(() => setState(() {}));
    _odoEndCtrl.addListener(() => setState(() {}));
  }

  // Load travel modes from API
  Future<void> _pickLodgingAttachment() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        print('No file selected');
        return;
      }

      final file = result.files.first;
      print('File picked: ${file.name}, Size: ${file.size}');

      if (file.bytes == null || file.bytes!.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: Could not read file bytes'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }

      setState(() {
        _attachmentFileName = file.name;
        _attachmentBytes = file.bytes;
      });

      if (!mounted) return;

      // Show success feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('File selected: ${file.name}'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      print('File picker error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildGSTSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Lodging Details *',
            style: AppTypography.footnote.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // GST Number Field
              Text(
                'GST Number *',
                style: AppTypography.body.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _gstCtrl,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Z]')),
                ],
                decoration: InputDecoration(
                  hintText: 'e.g., 27AAPPL1234A1Z5',
                  hintStyle: AppTypography.body.copyWith(color: AppColors.textTertiary),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
                style: AppTypography.body,
                validator: (value) => validateGSTNumber(value),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              // File Upload Section
              Text(
                'Lodging Receipt/Proof *',
                style: AppTypography.body.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickLodgingAttachment,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _lodgingAttachment != null ? AppColors.primary : AppColors.separator,
                      width: _lodgingAttachment != null ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    color:
                        _lodgingAttachment != null ? AppColors.primary.withOpacity(0.05) : AppColors.systemBackground,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _lodgingAttachment != null ? Icons.check_circle : CupertinoIcons.cloud_upload,
                        size: 20,
                        color: _lodgingAttachment != null ? AppColors.primary : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _lodgingAttachment != null
                                  ? 'File: $_attachmentFileName'
                                  : 'Tap to upload receipt (PDF, JPG, PNG, DOC)',
                              style: TextStyle(
                                fontSize: 13,
                                color: _lodgingAttachment != null ? AppColors.primary : AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (_lodgingAttachment == null) ...[const SizedBox(height: 2)],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Load travel modes from API
  Future<void> _loadTravelModes() async {
    setState(() => _travelModesLoading = true);
    try {
      final res = await ApiService.get(UrlApi.tpExpensesTravelModes);
      if (!mounted) return;
      if (res['success'] == true) {
        final rows = res['data'] as List<dynamic>? ?? [];
        setState(() {
          _travelModes = List<Map<String, dynamic>>.from(rows);
          _travelModesLoading = false;
        });
      } else {
        setState(() => _travelModesLoading = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _travelModesLoading = false);
    }
  }

  // Load cities from API
  Future<void> _loadCities() async {
    setState(() => _citiesLoading = true);
    try {
      final res = await ApiService.get(UrlApi.cities);
      if (!mounted) return;
      if (res['success'] == true) {
        final rows = res['data'] as List<dynamic>? ?? [];
        setState(() {
          _allCities = rows.map((r) => CityModel.fromJson(r as Map<String, dynamic>)).toList();
          _citiesLoading = false;
        });
      } else {
        setState(() => _citiesLoading = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _citiesLoading = false);
    }
  }

  // Load entitlements based on distance, city type, and designation
  Future<void> _loadEntitlements() async {
    // Only load if we have distance and city selected
    final distance = double.tryParse(_kmCtrl.text);
    if (distance == null || distance <= 0 || _selectedCity == null) {
      setState(() {
        _entitlementZone = null;
        _entitlementDailyAllowance = null;
        _entitlementFuelRate = null;
        _entitlementLodgingMetro = null;
        _entitlementLodgingNonMetro = null;
        _entitlementBoarding = null;
        _entitlementFlatRate = null;
        _entitlementRules = [];
        _entitlementError = null;
        _requestOvernightApproval = false; // Reset overnight flag
      });
      return;
    }

    setState(() => _entitlementLoading = true);

    try {
      // Get user designation from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString('pg_user');
      String designation = 'Manager'; // Default fallback

      if (userJson != null) {
        try {
          // Assuming pg_user stores JSON like {"role_name": "Manager", ...}
          // Adjust based on actual format
          final userMap = Map<String, dynamic>.from(
            Map.from(jsonDecode(userJson) as Map<String, dynamic>? ?? {}),
          );
          designation = userMap['role_name']?.toString() ?? designation;
        } catch (_) {
          // If parsing fails, use default
        }
      }

      final res = await ApiService.getEntitlement(
        designation: designation,
        distance: distance,
        cityType: _selectedCityType == 'metro' ? 'Metro' : 'Non-Metro',
        cityName: _selectedCity?.name,
      );

      if (!mounted) return;

      if (res['success'] == true && res['data'] != null) {
        final data = res['data'] as Map<String, dynamic>;
        final newZone = data['zone']?.toString();
        setState(() {
          _entitlementZone = newZone;
          _entitlementDailyAllowance = (data['daily_allowance'] as num?)?.toDouble();
          _entitlementFuelRate = (data['fuel_rate'] as num?)?.toDouble();
          _entitlementLodgingMetro = (data['lodging_limit'] as num?)?.toDouble();
          _entitlementLodgingNonMetro = (data['lodging_limit'] as num?)?.toDouble();
          _entitlementBoarding = (data['boarding_limit'] as num?)?.toDouble();
          _entitlementFlatRate = (data['flat_rate'] as num?)?.toDouble();
          _entitlementRules = List<String>.from(data['rules'] as List<dynamic>? ?? []);
          _entitlementError = null;
          _entitlementLoading = false;
          // Reset overnight flag if not in EX_HQ zone
          if (newZone != 'EX_HQ') {
            _requestOvernightApproval = false;
          }
        });
      } else {
        setState(() {
          _entitlementError = res['error']?.toString() ?? 'Failed to load entitlements';
          _entitlementLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _entitlementError = 'Error loading entitlements: $e';
        _entitlementLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _foodCtrl.dispose();
    _convCtrl.dispose();
    _telCtrl.dispose();
    _lodgeCtrl.dispose();
    _sundryCtrl.dispose();
    _kmCtrl.dispose();
    _remarksCtrl.dispose();
    _gstCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedWorkLocation != null && _kmCtrl.text.isNotEmpty && !_isValidKmForType()) {
      _showError(_getKmErrorMessage() ?? 'Invalid KM value');
      return;
    }

    // Validate fuel claim photos
    if (_fuelClaimEnabled && (_odometerStartPhoto == null || _odometerEndPhoto == null)) {
      _showError('Please upload both odometer start and end photos for fuel claim');
      return;
    }

    // Validate transport ticket
    if (_isTicketRequired && _travelTicketPhoto == null) {
      _showError('Transport ticket is mandatory for ${(_selectedWorkLocation?.label ?? "this location")}');
      return;
    }

    // ──---- NEW: Validate GST if lodging is entered ──────
    final lodgingAmount = _parse(_lodgeCtrl);
    if (lodgingAmount > 0) {
      final gstError = validateGSTNumber(_gstCtrl.text);
      if (gstError != null) {
        _showError(gstError);
        return;
      }
      if (_attachmentBytes == null) {
        _showError('Please upload a lodging receipt/proof.');
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      // ── STEP 1: Upload all required documents FIRST ──────────────────────
      String? odometerStartPhotoUrl;
      String? odometerEndPhotoUrl;
      String? travelTicketUrl;
      String? lodgingAttachmentUrl;

      // Upload lodging attachment if present
      if (lodgingAmount > 0 && _attachmentBytes != null && _attachmentFileName != null) {
        final attachmentRes = await ApiService.postMultipart(
          '/tp-expenses/upload-lodging',
          {},
          fileBytes: _attachmentBytes!,
          fileName: _attachmentFileName!,
          fileField: 'lodgingAttachment',
        );

        if (attachmentRes['success'] != true) {
          if (mounted) {
            setState(() => _isSaving = false);
            _showError('Failed to upload lodging receipt: ${attachmentRes['error']}');
          }
          return;
        }
        lodgingAttachmentUrl = attachmentRes['url'];
      }

      // Upload transport ticket if required
      if (_isTicketRequired && _travelTicketPhoto != null) {
        final ticketBytes = await _travelTicketPhoto!.readAsBytes();
        final ticketRes = await ApiService.uploadTeFile(
          ticketBytes,
          'ticket_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        if (ticketRes['success'] != true) {
          if (mounted) {
            setState(() => _isSaving = false);
            _showError('Failed to upload travel ticket: ${ticketRes['error']}');
          }
          return;
        }
        travelTicketUrl = ticketRes['url'];
      }

      // Upload odometer photos if fuel claim is enabled
      if (_fuelClaimEnabled && _odometerStartPhoto != null && _odometerEndPhoto != null) {
        // Upload start photo
        final startPhotoBytes = await _odometerStartPhoto!.readAsBytes();
        final startUploadRes = await ApiService.postMultipart(
          '/tp-expenses/upload-odometer',
          {'photoType': 'start'},
          fileBytes: startPhotoBytes,
          fileName: 'odometer_start_${DateTime.now().millisecondsSinceEpoch}.jpg',
          fileField: 'odometerPhoto',
        );

        if (startUploadRes['success'] != true) {
          if (mounted) {
            setState(() => _isSaving = false);
            _showError('Failed to upload start odometer photo: ${startUploadRes['error']}');
          }
          return;
        }
        odometerStartPhotoUrl = startUploadRes['url'];

        // Upload end photo
        final endPhotoBytes = await _odometerEndPhoto!.readAsBytes();
        final endUploadRes = await ApiService.postMultipart(
          '/tp-expenses/upload-odometer',
          {'photoType': 'end'},
          fileBytes: endPhotoBytes,
          fileName: 'odometer_end_${DateTime.now().millisecondsSinceEpoch}.jpg',
          fileField: 'odometerPhoto',
        );

        if (endUploadRes['success'] != true) {
          if (mounted) {
            setState(() => _isSaving = false);
            _showError('Failed to upload end odometer photo: ${endUploadRes['error']}');
          }
          return;
        }
        odometerEndPhotoUrl = endUploadRes['url'];
      }

      // ── STEP 2: Validate with actual document URLs ────────────────────────
      final policyRes = await ApiService.validatePolicyComprehensive({
        'tourPlanId': widget.tourPlanId,
        'expenseDate': DateFormat('yyyy-MM-dd').format(_date),
        'amount': _total,
        'kmTravelled': double.tryParse(_kmCtrl.text),
        'cityType': _selectedCityType == 'metro' ? 'Metro' : 'Non-Metro',
        'workLocationType': _selectedWorkLocation?.toDb(),
        'travelMode': _selectedTravelMode,
        'fuelClaimEnabled': _fuelClaimEnabled,
        'fuelAmount': _calculateFuelAmount(),
        'useFlatRate': false, // Can determine from UI if added
        'odometerStart': _odoStartCtrl.text,
        'odometerEnd': _odoEndCtrl.text,
        'odometerStartPhotoUrl': odometerStartPhotoUrl,
        'odometerEndPhotoUrl': odometerEndPhotoUrl,
        'travelTicketUrl': travelTicketUrl,
      });

      if (!mounted) return;

      if (policyRes['success'] == true) {
        final errors = List<String>.from(policyRes['errors'] ?? []);
        final warnings = List<String>.from(policyRes['warnings'] ?? []);

        if (errors.isNotEmpty) {
          setState(() => _isSaving = false);
          _showError('Policy Violation:\n• ${errors.join('\n• ')}');
          return;
        }

        if (warnings.isNotEmpty) {
          final proceed = await _showWarningDialog(warnings);
          if (proceed != true) {
            setState(() => _isSaving = false);
            return;
          }
        }
      }

      final res = await ApiService.createTpExpense({
        'tourPlanId': widget.tourPlanId,
        'expenseDate': DateFormat('yyyy-MM-dd').format(_date),
        'description': _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        'food': _parse(_foodCtrl),
        'convention': _parse(_convCtrl),
        'telFax': _parse(_telCtrl),
        'lodging': _parse(_lodgeCtrl),
        'sundry': _parse(_sundryCtrl),
        'workLocationType': _selectedWorkLocation?.toDb(),
        'kmTravelled': _kmCtrl.text.isEmpty ? null : double.tryParse(_kmCtrl.text),
        'travelMode': _selectedTravelMode,
        'remarks': _remarksCtrl.text.trim().isEmpty ? null : _remarksCtrl.text.trim(),
        'billAvailable': _billAvailable,
        'requestOvernightApproval': _requestOvernightApproval,
        'fuelClaimEnabled': _fuelClaimEnabled,
        'fuelAmount': _calculateFuelAmount(),
        'odometerStart': _odoStartCtrl.text,
        'odometerEnd': _odoEndCtrl.text,
        'odometerStartPhotoUrl': odometerStartPhotoUrl,
        'odometerEndPhotoUrl': odometerEndPhotoUrl,
        'travelTicketUrl': travelTicketUrl,
        // NEW: Add GST fields if lodging is present
        if (lodgingAmount > 0) 'gst_number': _gstCtrl.text.trim().toUpperCase(),
        if (lodgingAmount > 0 && lodgingAttachmentUrl != null) 'lodging_attachment_url': lodgingAttachmentUrl,
      });

      if (!mounted) return;
      setState(() => _isSaving = false);
      if (res['success'] == true) {
        context.pop(true);
      } else {
        _showError(res['error']?.toString() ?? 'Failed to submit expense');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        _showError('Error during submission: $e');
      }
    }
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [CupertinoDialogAction(child: const Text('OK'), onPressed: () => Navigator.pop(context))],
      ),
    );
  }

  Future<bool?> _showWarningDialog(List<String> warnings) async {
    return showCupertinoDialog<bool>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Policy Warning'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('The following potential policy issues were detected:'),
            const SizedBox(height: 8),
            ...warnings.map((w) =>
                Text('• $w', textAlign: TextAlign.left, style: const TextStyle(fontSize: 13, color: Colors.orange))),
            const SizedBox(height: 12),
            const Text('Do you still wish to proceed?', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          CupertinoDialogAction(child: const Text('Cancel'), onPressed: () => Navigator.pop(context, false)),
          CupertinoDialogAction(
              isDefaultAction: true, child: const Text('Proceed'), onPressed: () => Navigator.pop(context, true)),
        ],
      ),
    );
  }

  // Pick image for transport ticket
  Future<void> _pickTicketPhoto() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() => _travelTicketPhoto = image);
      }
    } catch (e) {
      _showError('Failed to pick ticket image: $e');
    }
  }

  // Pick image for odometer photos
  Future<void> _pickOdometerPhoto(bool isStartPhoto) async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          if (isStartPhoto) {
            _odometerStartPhoto = image;
          } else {
            _odometerEndPhoto = image;
          }
        });
      }
    } catch (e) {
      _showError('Failed to pick image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.chevron_left, color: AppColors.primary, size: 20),
        ),
        title: Text('Add Expense',
            style: AppTypography.headline.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const CupertinoActivityIndicator()
                : Text('Submit',
                    style: AppTypography.subheadline.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 24,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              clipBehavior: Clip.hardEdge,
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Date picker
                    _Section(title: 'Expense Date', children: [
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) setState(() => _date = picked);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.separator),
                          ),
                          child: Row(
                            children: [
                              const Icon(CupertinoIcons.calendar, size: 18, color: AppColors.primary),
                              const SizedBox(width: 10),
                              Text(DateFormat('d MMMM yyyy').format(_date),
                                  style: AppTypography.body.copyWith(color: AppColors.textPrimary)),
                            ],
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 16),

                    // Work Location Type
                    _Section(
                      title: 'Work Location Type1',
                      children: [
                        ...WorkLocationType.values.map(
                          (type) => GestureDetector(
                            onTap: () => setState(() => _selectedWorkLocation = type),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _selectedWorkLocation == type
                                    ? AppColors.primary.withOpacity(0.1)
                                    : AppColors.systemBackground,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _selectedWorkLocation == type ? AppColors.primary : AppColors.separator,
                                  width: _selectedWorkLocation == type ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color:
                                                _selectedWorkLocation == type ? AppColors.primary : AppColors.separator,
                                            width: 2,
                                          ),
                                        ),
                                        child: _selectedWorkLocation == type
                                            ? Center(
                                                child: Container(
                                                  width: 10,
                                                  height: 10,
                                                  decoration: const BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(type.label,
                                                style: AppTypography.subheadline.copyWith(
                                                    fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                            Text(type.description,
                                                style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // City Type Selection (Metro / Non-Metro)
                    _Section(
                      title: 'City Type',
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedCityType = 'metro';
                                    _selectedCity = null;
                                  });
                                  _loadEntitlements();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    color:
                                        _selectedCityType == 'metro' ? AppColors.primary : AppColors.systemBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _selectedCityType == 'metro' ? AppColors.primary : AppColors.separator,
                                    ),
                                  ),
                                  child: Text(
                                    'Metro City',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.subheadline.copyWith(
                                      color: _selectedCityType == 'metro' ? Colors.white : AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedCityType = 'non_metro';
                                    _selectedCity = null;
                                  });
                                  _loadEntitlements();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: _selectedCityType == 'non_metro'
                                        ? AppColors.primary
                                        : AppColors.systemBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _selectedCityType == 'non_metro' ? AppColors.primary : AppColors.separator,
                                    ),
                                  ),
                                  child: Text(
                                    'Non-Metro City',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.subheadline.copyWith(
                                      color: _selectedCityType == 'non_metro' ? Colors.white : AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // City Selection
                    _Section(
                      title: 'Select City',
                      children: [
                        if (_citiesLoading)
                          const Center(child: CupertinoActivityIndicator())
                        else
                          _CityDropdown(
                            selectedCity: _selectedCity,
                            cityType: _selectedCityType,
                            allCities: _allCities,
                            onChanged: (c) {
                              setState(() => _selectedCity = c);
                              _loadEntitlements();
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Entitlement Card
                    if (_selectedCity != null)
                      EntitlementCard(
                        zone: _entitlementZone,
                        dailyAllowance: _entitlementDailyAllowance,
                        fuelRate: _entitlementFuelRate,
                        lodgingLimitMetro: _entitlementLodgingMetro,
                        lodgingLimitNonMetro: _entitlementLodgingNonMetro,
                        boardingLimit: _entitlementBoarding,
                        flatRate: _entitlementFlatRate,
                        rules: _entitlementRules,
                        isLoading: _entitlementLoading,
                        errorMessage: _entitlementError,
                        isMetro: _selectedCityType == 'metro',
                        distance: _kmCtrl.text.isNotEmpty ? '${_kmCtrl.text} km' : null,
                      ),
                    if (_selectedCity != null) const SizedBox(height: 16),

                    // Overnight Stay Request (only for EX_HQ)
                    if (_entitlementZone == 'EX_HQ')
                      _Section(
                        title: 'Overnight Stay',
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.cardBackground,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Request Approval for Overnight Stay',
                                        style: AppTypography.body.copyWith(color: AppColors.textPrimary),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Requires manager approval',
                                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                CupertinoSwitch(
                                  value: _requestOvernightApproval,
                                  onChanged: (v) => setState(() => _requestOvernightApproval = v),
                                  activeColor: AppColors.primary,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    if (_entitlementZone == 'EX_HQ') const SizedBox(height: 16),

                    // KM Input (shown if work location is selected)
                    if (_selectedWorkLocation != null)
                      _Section(
                        title: 'Distance Traveled (KM)',
                        children: [
                          FormField<String>(
                            validator: (_) {
                              if (_selectedWorkLocation == null) return null;
                              if (_kmCtrl.text.isEmpty) return 'KM is required';
                              final errorMsg = _getKmErrorMessage();
                              return errorMsg;
                            },
                            builder: (state) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _TextField(
                                  controller: _kmCtrl,
                                  hint: 'Enter KM travelled',
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  onChanged: (val) {
                                    state.didChange(_kmCtrl.text);
                                    _loadEntitlements();
                                  },
                                ),
                                if (state.hasError)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      state.errorText ?? '',
                                      style: AppTypography.caption.copyWith(color: CupertinoColors.systemRed),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    if (_selectedWorkLocation != null) const SizedBox(height: 16),

                    // Description
                    _Section(title: 'Description (optional)', children: [
                      _TextField(controller: _descCtrl, hint: 'Purpose of this expense'),
                    ]),
                    const SizedBox(height: 16),

                    // Amounts
                    _Section(title: 'Expense Amounts (₹)', children: [
                      _AmountRow('Food', _foodCtrl),
                      const SizedBox(height: 8),
                      _AmountRow('Convention', _convCtrl),
                      const SizedBox(height: 8),
                      _AmountRow('Tel / Fax', _telCtrl),
                      const SizedBox(height: 8),
                      _AmountRow('Lodging', _lodgeCtrl),
                      const SizedBox(height: 8),
                      if (_parse(_lodgeCtrl) > 0) ...[_buildGSTSection()],
                      if (_parse(_lodgeCtrl) > 0) const SizedBox(height: 8),
                      _AmountRow('Sundry', _sundryCtrl),
                      const Divider(height: 20),
                      if (_fuelClaimEnabled) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Fuel Amount Claimed',
                                style: AppTypography.subheadline
                                    .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                            Text('₹ ${_calculateFuelAmount().toStringAsFixed(2)}',
                                style:
                                    AppTypography.body.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                            '(${((double.tryParse(_odoEndCtrl.text) ?? 0) - (double.tryParse(_odoStartCtrl.text) ?? 0)).toStringAsFixed(1)} KM × ₹ 6.0)',
                            style: AppTypography.caption.copyWith(color: AppColors.textTertiary)),
                        const Divider(height: 20),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
                          Text('₹${fmt.format(_total)}',
                              style:
                                  AppTypography.title3.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ]),
                    const SizedBox(height: 16),

                    // Remarks
                    _Section(title: 'Remarks (optional)', children: [
                      _TextField(controller: _remarksCtrl, hint: 'Any additional notes', maxLines: 3),
                    ]),
                    const SizedBox(height: 16),

                    // Transport Ticket Section (Required for EX_HQ / Outstation)
                    if (_isTicketRequired) ...[
                      _Section(
                        title: 'Transport Ticket (Mandatory)',
                        children: [
                          GestureDetector(
                            onTap: _pickTicketPhoto,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _travelTicketPhoto != null
                                    ? AppColors.primary.withOpacity(0.05)
                                    : AppColors.systemBackground,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _travelTicketPhoto != null ? AppColors.primary : AppColors.separator,
                                  width: _travelTicketPhoto != null ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _travelTicketPhoto != null ? Icons.check_circle : CupertinoIcons.ticket,
                                    color: _travelTicketPhoto != null ? AppColors.primary : AppColors.textSecondary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _travelTicketPhoto != null
                                          ? 'Ticket Uploaded ✓'
                                          : 'Tap to upload Transport Ticket',
                                      style: AppTypography.body.copyWith(
                                        color: _travelTicketPhoto != null ? AppColors.primary : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Bill available toggle
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Bill / Receipt Available',
                              style: AppTypography.body.copyWith(color: AppColors.textPrimary)),
                          CupertinoSwitch(
                            value: _billAvailable,
                            onChanged: (v) => setState(() => _billAvailable = v),
                            activeColor: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Travel Mode Selection
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Travel Mode',
                              style: AppTypography.body
                                  .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('How did you travel today?',
                              style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
                          const SizedBox(height: 12),
                          _travelModesLoading
                              ? const Center(child: CupertinoActivityIndicator())
                              : _TravelModeDropdown(
                                  modes: _travelModes,
                                  selected: _selectedTravelMode,
                                  onChanged: (v) {
                                    setState(() {
                                      _selectedTravelMode = v;
                                      if (v != 'Personal Vehicle') {
                                        _fuelClaimEnabled = false;
                                      }
                                    });
                                  },
                                ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Fuel Claim Section (only for Personal Vehicle)
                    if (_selectedTravelMode == 'Personal Vehicle')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Fuel Claim',
                                        style: AppTypography.body
                                            .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 4),
                                    Text('Upload odometer photos',
                                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
                                  ],
                                ),
                                CupertinoSwitch(
                                  value: _fuelClaimEnabled,
                                  onChanged: (v) => setState(() => _fuelClaimEnabled = v),
                                  activeColor: AppColors.primary,
                                ),
                              ],
                            ),
                            // Odometer photos (shown only if fuel claim enabled)
                            if (_fuelClaimEnabled) ...[
                              const SizedBox(height: 16),
                              Text('Odometer Photos',
                                  style: AppTypography.footnote
                                      .copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 12),
                              // Start Odometer Reading
                              Text('Start Odometer Reading',
                                  style: AppTypography.caption.copyWith(color: AppColors.textPrimary)),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _odoStartCtrl,
                                keyboardType: TextInputType.number,
                                style: AppTypography.body,
                                decoration: const InputDecoration(
                                  hintText: 'Enter start reading',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                              ),
                              const SizedBox(height: 12),
                              // Start Odometer Photo
                              GestureDetector(
                                onTap: () => _pickOdometerPhoto(true),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.systemBackground,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: _odometerStartPhoto != null ? AppColors.primary : AppColors.separator,
                                      width: _odometerStartPhoto != null ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _odometerStartPhoto != null ? Icons.check_circle : CupertinoIcons.camera,
                                        color:
                                            _odometerStartPhoto != null ? AppColors.primary : AppColors.textSecondary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _odometerStartPhoto != null
                                              ? 'Start Odometer Photo ✓'
                                              : 'Tap to upload Start Odometer Photo',
                                          style: AppTypography.body.copyWith(
                                            color: _odometerStartPhoto != null
                                                ? AppColors.primary
                                                : AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // End Odometer Reading
                              Text('End Odometer Reading',
                                  style: AppTypography.caption.copyWith(color: AppColors.textPrimary)),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _odoEndCtrl,
                                keyboardType: TextInputType.number,
                                style: AppTypography.body,
                                decoration: const InputDecoration(
                                  hintText: 'Enter end reading',
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                              ),
                              const SizedBox(height: 12),
                              // End Odometer Photo
                              GestureDetector(
                                onTap: () => _pickOdometerPhoto(false),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.systemBackground,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: _odometerEndPhoto != null ? AppColors.primary : AppColors.separator,
                                      width: _odometerEndPhoto != null ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _odometerEndPhoto != null ? Icons.check_circle : CupertinoIcons.camera,
                                        color: _odometerEndPhoto != null ? AppColors.primary : AppColors.textSecondary,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _odometerEndPhoto != null
                                              ? 'End Odometer Photo ✓'
                                              : 'Tap to upload End Odometer Photo',
                                          style: AppTypography.body.copyWith(
                                            color:
                                                _odometerEndPhoto != null ? AppColors.primary : AppColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Calculation Result
                              if (_odoStartCtrl.text.isNotEmpty && _odoEndCtrl.text.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('Distance Calculated:',
                                              style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                                          Text(
                                              '${((double.tryParse(_odoEndCtrl.text) ?? 0) - (double.tryParse(_odoStartCtrl.text) ?? 0)).toStringAsFixed(1)} KM',
                                              style: AppTypography.subheadline
                                                  .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('Fuel Claim Amount:',
                                              style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                                          Text('₹ ${_calculateFuelAmount().toStringAsFixed(2)}',
                                              style: AppTypography.headline
                                                  .copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                      const Divider(height: 24),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('New Total Claim:',
                                              style: AppTypography.subheadline
                                                  .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                                          Text('₹${fmt.format(_total)}',
                                              style: AppTypography.headline
                                                  .copyWith(color: AppColors.primary, fontWeight: FontWeight.w800)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────
class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(title,
              style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  const _AmountRow(this.label, this.controller);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary)),
        ),
        Expanded(
          child: TextFormField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.right,
            style: AppTypography.body,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              prefixText: '₹ ',
            ),
          ),
        ),
      ],
    );
  }
}

class _TextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;

  const _TextField({
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: AppTypography.body,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTypography.body.copyWith(color: AppColors.textTertiary),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
    );
  }
}

// City Dropdown with Metro/Non-Metro filtering
class _CityDropdown extends StatefulWidget {
  final CityModel? selectedCity;
  final String cityType;
  final List<CityModel> allCities;
  final ValueChanged<CityModel> onChanged;

  const _CityDropdown({
    required this.selectedCity,
    required this.cityType,
    required this.allCities,
    required this.onChanged,
  });

  @override
  State<_CityDropdown> createState() => _CityDropdownState();
}

class _CityDropdownState extends State<_CityDropdown> {
  late List<CityModel> _filteredCities;

  @override
  void initState() {
    super.initState();
    _updateFilteredCities();
  }

  @override
  void didUpdateWidget(_CityDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cityType != widget.cityType || oldWidget.allCities != widget.allCities) {
      _updateFilteredCities();
    }
  }

  void _updateFilteredCities() {
    _filteredCities = widget.allCities.where((city) {
      final cityClassification = city.classification ?? 'tier2';
      if (widget.cityType == 'metro') {
        // Show only metro/tier1 cities
        return cityClassification.toLowerCase() == 'metro' || cityClassification.toLowerCase() == 'tier1';
      } else {
        // Show only non-metro cities (tier2, tier3, etc)
        return cityClassification.toLowerCase() != 'metro' && cityClassification.toLowerCase() != 'tier1';
      }
    }).toList()
      ..sort((a, b) => a.name.compareTo(b.name)); // Sort alphabetically
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _filteredCities.isEmpty ? null : () => _showCityPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.systemBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.separator),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_on_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.selectedCity?.name ?? 'Select a city',
                style: TextStyle(
                  color: widget.selectedCity != null ? AppColors.textPrimary : AppColors.textSecondary,
                  fontSize: 15,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  void _showCityPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        color: AppColors.cardBackground,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppColors.cardBackground,
                border: Border(bottom: BorderSide(color: AppColors.separator)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 60),
                  Text(
                    widget.cityType == 'metro' ? 'Select Metro City' : 'Select Non-Metro City',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _filteredCities.isEmpty
                  ? Center(
                      child: Text(
                        'No ${widget.cityType == 'metro' ? 'metro' : 'non-metro'} cities available',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredCities.length,
                      itemBuilder: (context, index) {
                        final city = _filteredCities[index];
                        final isSelected = widget.selectedCity?.id == city.id;
                        return GestureDetector(
                          onTap: () {
                            widget.onChanged(city);
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            color: isSelected ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          city.name,
                                          style: AppTypography.subheadline.copyWith(
                                            color: AppColors.textPrimary,
                                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                          ),
                                        ),
                                        if (city.stateName != null)
                                          Text(
                                            city.stateName!,
                                            style: AppTypography.caption.copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(
                                      Icons.check_rounded,
                                      color: AppColors.primary,
                                      size: 22,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TravelModeDropdown extends StatelessWidget {
  final List<Map<String, dynamic>> modes;
  final String? selected;
  final ValueChanged<String?> onChanged;

  const _TravelModeDropdown({
    required this.modes,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: modes.isEmpty ? null : () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.systemBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.separator),
        ),
        child: Row(
          children: [
            const Icon(Icons.commute_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                selected ?? 'Select Travel Mode',
                style: TextStyle(
                  color: selected != null ? AppColors.textPrimary : AppColors.textSecondary,
                  fontSize: 15,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: AppColors.cardBackground,
                  border: Border(bottom: BorderSide(color: AppColors.separator)),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 60),
                    const Text(
                      'Select Travel Mode',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: const Icon(Icons.close_rounded, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: modes.length,
                  itemBuilder: (context, index) {
                    final mode = modes[index]['name']?.toString() ?? '';
                    final isSelected = selected == mode;
                    return GestureDetector(
                      onTap: () {
                        onChanged(mode);
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        color: isSelected ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  mode,
                                  style: AppTypography.subheadline.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
