import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/entity_model.dart';
import '../../models/reference_models.dart';
import '../../url_api.dart';
import '../../views/entity/entity_form_view.dart';

class EntityFormPage extends StatefulWidget {
  /// Non-null when editing an existing entity.
  final EntityModel? editEntity;

  const EntityFormPage({super.key, this.editEntity});

  @override
  State<EntityFormPage> createState() => _EntityFormPageState();
}

class _EntityFormPageState extends State<EntityFormPage> {
  // ── Text controllers ──────────────────────────────────────────────────────
  final _nameCtrl                   = TextEditingController();
  final _licenseCtrl                = TextEditingController();
  final _panCtrl                    = TextEditingController();
  final _addressCtrl                = TextEditingController();
  final _pincodeCtrl                = TextEditingController();
  final _faxCtrl                    = TextEditingController();
  final _emailCtrl                  = TextEditingController();
  final _mobileCtrl                 = TextEditingController();
  final _bankAccountCtrl            = TextEditingController();
  final _ifscCtrl                   = TextEditingController();
  final _customerCareCtrl           = TextEditingController();
  final _gstinCtrl                  = TextEditingController();
  final _billingAddressCtrl         = TextEditingController();
  final _latitudeCtrl               = TextEditingController();
  final _longitudeCtrl              = TextEditingController();
  final _manufacturerMarketingCtrl  = TextEditingController();
  final _usernameCtrl               = TextEditingController();
  final _passwordCtrl               = TextEditingController();
  final _confirmPasswordCtrl        = TextEditingController();

  // ── Dropdown state ────────────────────────────────────────────────────────
  List<EntityTypeModel> _entityTypes = [];
  List<StateModel>      _states      = [];
  List<CityModel>       _cities      = [];

  int?      _selectedEntityTypeId;
  int?      _selectedStateId;
  int?      _selectedCityId;
  DateTime? _licenseValidity;

  // ── Logo ──────────────────────────────────────────────────────────────────
  XFile?     _logoFile;
  Uint8List? _logoBytes;

  bool _isLoadingDropdowns = true;
  bool _isSaving           = false;
  bool _isCitiesLoading    = false;

  bool get _isEdit => widget.editEntity != null;

  String? get _existingLogoUrl {
    final u = widget.editEntity?.logoUrl;
    if (u == null) return null;
    return '${ApiService.baseUrl.replaceAll('/api', '')}$u';
  }

  @override
  void initState() {
    super.initState();
    _loadDropdowns();
    _prefillIfEdit();
  }

  void _prefillIfEdit() {
    final e = widget.editEntity;
    if (e == null) return;
    _nameCtrl.text                  = e.name;
    _licenseCtrl.text               = e.entityLicenseNumber ?? '';
    _panCtrl.text                   = e.panId ?? '';
    _addressCtrl.text               = e.address ?? '';
    _pincodeCtrl.text               = e.pincode ?? '';
    _faxCtrl.text                   = e.faxNumber ?? '';
    _emailCtrl.text                 = e.email ?? '';
    _mobileCtrl.text                = e.mobileNo;
    _bankAccountCtrl.text           = e.bankAccountNumber ?? '';
    _ifscCtrl.text                  = e.ifscCode ?? '';
    _customerCareCtrl.text          = e.entityCustomerCareNo ?? '';
    _gstinCtrl.text                 = e.gstin ?? '';
    _billingAddressCtrl.text        = e.billingAddress ?? '';
    _latitudeCtrl.text              = e.latitude?.toString() ?? '';
    _longitudeCtrl.text             = e.longitude?.toString() ?? '';
    _manufacturerMarketingCtrl.text = e.manufacturerMarketing ?? '';
    _usernameCtrl.text              = e.username ?? '';
    _selectedEntityTypeId           = e.entityTypeId;
    _selectedStateId                = e.stateId;
    _selectedCityId                 = e.cityId;
    _licenseValidity                = e.licenseValidity;
  }

  Future<void> _loadDropdowns() async {
    setState(() => _isLoadingDropdowns = true);

    final results = await Future.wait([
      ApiService.get(UrlApi.entityTypes),
      ApiService.get(UrlApi.states),
    ]);

    if (!mounted) return;

    final typesRes  = results[0];
    final statesRes = results[1];

    setState(() {
      if (typesRes['success'] == true) {
        _entityTypes = (typesRes['data'] as List<dynamic>? ?? [])
            .map((e) => EntityTypeModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (statesRes['success'] == true) {
        _states = (statesRes['data'] as List<dynamic>? ?? [])
            .map((e) => StateModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      _isLoadingDropdowns = false;
    });

    if (_selectedStateId != null) {
      await _loadCities(_selectedStateId!);
    }
  }

  Future<void> _loadCities(int stateId) async {
    setState(() { _isCitiesLoading = true; _cities = []; });
    final res = await ApiService.get(UrlApi.stateCities(stateId));
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) {
        _cities = (res['data'] as List<dynamic>? ?? [])
            .map((e) => CityModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      _isCitiesLoading = false;
    });
  }

  void _onStateChanged(int? stateId) {
    setState(() {
      _selectedStateId = stateId;
      _selectedCityId  = null;
      _cities          = [];
    });
    if (stateId != null) _loadCities(stateId);
  }

  Future<void> _pickLicenseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _licenseValidity ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2050),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _licenseValidity = picked);
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _logoFile  = file;
      _logoBytes = bytes;
    });
  }

  void _reset() {
    _nameCtrl.clear();
    _licenseCtrl.clear();
    _panCtrl.clear();
    _addressCtrl.clear();
    _pincodeCtrl.clear();
    _faxCtrl.clear();
    _emailCtrl.clear();
    _mobileCtrl.clear();
    _bankAccountCtrl.clear();
    _ifscCtrl.clear();
    _customerCareCtrl.clear();
    _gstinCtrl.clear();
    _billingAddressCtrl.clear();
    _latitudeCtrl.clear();
    _longitudeCtrl.clear();
    _manufacturerMarketingCtrl.clear();
    _usernameCtrl.clear();
    _passwordCtrl.clear();
    _confirmPasswordCtrl.clear();
    setState(() {
      _selectedEntityTypeId = null;
      _selectedStateId      = null;
      _selectedCityId       = null;
      _licenseValidity      = null;
      _logoFile             = null;
      _logoBytes            = null;
      _cities               = [];
    });
  }

  Future<void> _save() async {
    final name     = _nameCtrl.text.trim();
    final mobile   = _mobileCtrl.text.trim();
    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;
    final confirm  = _confirmPasswordCtrl.text;
    final email    = _emailCtrl.text.trim();

    if (name.isEmpty)     { _showError('Name is required.');         return; }
    if (mobile.isEmpty)   { _showError('Mobile number is required.'); return; }
    if (username.isEmpty) { _showError('Username is required.');      return; }
    if (!_isEdit && password.isEmpty) {
      _showError('Password is required.');
      return;
    }
    if (password.isNotEmpty && password != confirm) {
      _showError('Passwords do not match.');
      return;
    }
    if (email.isNotEmpty) {
      final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
      if (!emailRe.hasMatch(email)) {
        _showError('Enter a valid email address.');
        return;
      }
    }

    setState(() => _isSaving = true);

    final fields = <String, String>{
      'name':     name,
      'mobileNo': mobile,
      'username': username,
      if (password.isNotEmpty) 'password': password,
      if (_selectedEntityTypeId != null)
        'entityTypeId': _selectedEntityTypeId!.toString(),
      if (_selectedStateId != null) 'stateId': _selectedStateId!.toString(),
      if (_selectedCityId  != null) 'cityId':  _selectedCityId!.toString(),
      if (_licenseCtrl.text.trim().isNotEmpty)
        'entityLicenseNumber': _licenseCtrl.text.trim(),
      if (_panCtrl.text.trim().isNotEmpty)       'panId':   _panCtrl.text.trim(),
      if (_gstinCtrl.text.trim().isNotEmpty)     'gstin':   _gstinCtrl.text.trim(),
      if (_addressCtrl.text.trim().isNotEmpty)   'address': _addressCtrl.text.trim(),
      if (_pincodeCtrl.text.trim().isNotEmpty)   'pincode': _pincodeCtrl.text.trim(),
      if (email.isNotEmpty)                      'email':   email,
      if (_faxCtrl.text.trim().isNotEmpty)       'faxNumber':           _faxCtrl.text.trim(),
      if (_customerCareCtrl.text.trim().isNotEmpty) 'entityCustomerCareNo': _customerCareCtrl.text.trim(),
      if (_bankAccountCtrl.text.trim().isNotEmpty)  'bankAccountNumber':    _bankAccountCtrl.text.trim(),
      if (_ifscCtrl.text.trim().isNotEmpty)      'ifscCode':       _ifscCtrl.text.trim(),
      if (_billingAddressCtrl.text.trim().isNotEmpty) 'billingAddress': _billingAddressCtrl.text.trim(),
      if (_latitudeCtrl.text.trim().isNotEmpty)  'latitude':  _latitudeCtrl.text.trim(),
      if (_longitudeCtrl.text.trim().isNotEmpty) 'longitude': _longitudeCtrl.text.trim(),
      if (_manufacturerMarketingCtrl.text.trim().isNotEmpty)
        'manufacturerMarketing': _manufacturerMarketingCtrl.text.trim(),
      if (_licenseValidity != null)
        'licenseValidity': DateFormat('yyyy-MM-dd').format(_licenseValidity!),
    };

    final res = _isEdit
        ? await ApiService.putMultipart(
            UrlApi.entity(widget.editEntity!.id),
            fields,
            fileBytes: _logoBytes,
            fileName:  _logoFile?.name,
          )
        : await ApiService.postMultipart(
            UrlApi.entities,
            fields,
            fileBytes: _logoBytes,
            fileName:  _logoFile?.name,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      context.pop(true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to save entity.');
    }
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            onPressed: () => context.pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _licenseCtrl.dispose();
    _panCtrl.dispose();
    _addressCtrl.dispose();
    _pincodeCtrl.dispose();
    _faxCtrl.dispose();
    _emailCtrl.dispose();
    _mobileCtrl.dispose();
    _bankAccountCtrl.dispose();
    _ifscCtrl.dispose();
    _customerCareCtrl.dispose();
    _gstinCtrl.dispose();
    _billingAddressCtrl.dispose();
    _latitudeCtrl.dispose();
    _longitudeCtrl.dispose();
    _manufacturerMarketingCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.xmark,
              color: AppColors.primary, size: 18),
        ),
        title: Text(
          _isEdit ? 'Edit Entity' : 'Add Entity',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoadingDropdowns
          ? const Center(child: CupertinoActivityIndicator())
          : EntityFormView(
              nameCtrl:                   _nameCtrl,
              licenseCtrl:                _licenseCtrl,
              panCtrl:                    _panCtrl,
              addressCtrl:                _addressCtrl,
              pincodeCtrl:                _pincodeCtrl,
              faxCtrl:                    _faxCtrl,
              emailCtrl:                  _emailCtrl,
              mobileCtrl:                 _mobileCtrl,
              bankAccountCtrl:            _bankAccountCtrl,
              ifscCtrl:                   _ifscCtrl,
              customerCareCtrl:           _customerCareCtrl,
              gstinCtrl:                  _gstinCtrl,
              billingAddressCtrl:         _billingAddressCtrl,
              latitudeCtrl:               _latitudeCtrl,
              longitudeCtrl:              _longitudeCtrl,
              manufacturerMarketingCtrl:  _manufacturerMarketingCtrl,
              usernameCtrl:               _usernameCtrl,
              passwordCtrl:               _passwordCtrl,
              confirmPasswordCtrl:        _confirmPasswordCtrl,
              entityTypes:                _entityTypes,
              states:                     _states,
              cities:                     _cities,
              selectedEntityTypeId:       _selectedEntityTypeId,
              selectedStateId:            _selectedStateId,
              selectedCityId:             _selectedCityId,
              licenseValidity:            _licenseValidity,
              isCitiesLoading:            _isCitiesLoading,
              isSaving:                   _isSaving,
              logoBytes:                  _logoBytes,
              existingLogoUrl:            _existingLogoUrl,
              isEdit:                     _isEdit,
              onEntityTypeChanged: (v) => setState(() => _selectedEntityTypeId = v),
              onStateChanged:             _onStateChanged,
              onCityChanged:   (v) => setState(() => _selectedCityId = v),
              onPickLicenseDate:          _pickLicenseDate,
              onPickLogo:                 _pickLogo,
              onSave:                     _save,
              onReset:                    _reset,
            ),
    );
  }
}
