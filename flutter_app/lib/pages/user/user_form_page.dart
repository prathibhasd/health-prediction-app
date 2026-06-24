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
import '../../models/user_model.dart';
import '../../url_api.dart';
import '../../views/user/user_form_view.dart';

class UserFormPage extends StatefulWidget {
  final UserModel? editUser;
  const UserFormPage({super.key, this.editUser});

  @override
  State<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends State<UserFormPage> {
  // ── Controllers ───────────────────────────────────────────────────────────
  final _nameCtrl            = TextEditingController();
  final _mobileCtrl          = TextEditingController();
  final _emailCtrl           = TextEditingController();
  final _panIdCtrl           = TextEditingController();
  final _aadharIdCtrl        = TextEditingController();
  final _pinCodeCtrl         = TextEditingController();
  final _addressCtrl         = TextEditingController();
  final _latitudeCtrl        = TextEditingController();
  final _longitudeCtrl       = TextEditingController();
  final _usernameCtrl        = TextEditingController();
  final _passwordCtrl        = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  // ── Dropdown data ─────────────────────────────────────────────────────────
  List<ParentEntityModel> _entities  = [];
  List<RoleModel>         _roles     = [];
  List<CountryModel>      _countries = [];
  List<StateModel>        _states    = [];
  List<CityModel>         _cities    = [];

  // ── Selected values ───────────────────────────────────────────────────────
  int?      _selectedEntityId;
  int?      _selectedRoleId;
  String?   _selectedGender;
  int       _selectedAccountStatus = 1;
  int?      _selectedCountryId;
  int?      _selectedStateId;
  int?      _selectedCityId;
  DateTime? _dateOfBirth;

  // ── Profile picture ───────────────────────────────────────────────────────
  XFile?     _profileFile;
  Uint8List? _profileBytes;

  // ── Flags ─────────────────────────────────────────────────────────────────
  bool _isLoadingDropdowns = true;
  bool _isSaving           = false;
  bool _isStatesLoading    = false;
  bool _isCitiesLoading    = false;

  bool get _isEdit => widget.editUser != null;

  String? get _existingProfileUrl {
    final u = widget.editUser?.profilePic;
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
    final u = widget.editUser;
    if (u == null) return;
    _nameCtrl.text      = u.name;
    _mobileCtrl.text    = u.mobile    ?? '';
    _emailCtrl.text     = u.email     ?? '';
    _panIdCtrl.text     = u.panId     ?? '';
    _aadharIdCtrl.text  = u.aadharId  ?? '';
    _pinCodeCtrl.text   = u.pinCode   ?? '';
    _addressCtrl.text   = u.address   ?? '';
    _latitudeCtrl.text  = u.latitude?.toString()  ?? '';
    _longitudeCtrl.text = u.longitude?.toString() ?? '';
    _usernameCtrl.text  = u.username  ?? '';
    _selectedEntityId        = u.entityId;
    _selectedRoleId          = u.roleId;
    _selectedGender          = u.gender;
    _selectedAccountStatus   = u.accountStatus;
    _selectedCountryId       = u.countryId;
    _selectedStateId         = u.stateId;
    _selectedCityId          = u.cityId;
    _dateOfBirth             = u.dateOfBirth;
  }

  Future<void> _loadDropdowns() async {
    setState(() => _isLoadingDropdowns = true);

    final results = await Future.wait([
      ApiService.get(UrlApi.entityParents),
      ApiService.get(UrlApi.roles),
      ApiService.get(UrlApi.countries),
      ApiService.get(UrlApi.states),
    ]);
    if (!mounted) return;

    setState(() {
      if (results[0]['success'] == true) {
        _entities = (results[0]['data'] as List<dynamic>? ?? [])
            .map((e) => ParentEntityModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (results[1]['success'] == true) {
        _roles = (results[1]['data'] as List<dynamic>? ?? [])
            .map((e) => RoleModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (results[2]['success'] == true) {
        _countries = (results[2]['data'] as List<dynamic>? ?? [])
            .map((e) => CountryModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (results[3]['success'] == true) {
        _states = (results[3]['data'] as List<dynamic>? ?? [])
            .map((e) => StateModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      _isLoadingDropdowns = false;
    });

    if (_selectedStateId != null) await _loadCities(_selectedStateId!);
  }

  Future<void> _loadStates(int countryId) async {
    // Currently states endpoint returns all states regardless of country.
    // For future multi-country support, pass countryId as a query param.
    setState(() { _isStatesLoading = true; _states = []; _cities = []; });
    final res = await ApiService.get(UrlApi.states);
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) {
        _states = (res['data'] as List<dynamic>? ?? [])
            .map((e) => StateModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      _isStatesLoading = false;
    });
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

  void _onCountryChanged(int? id) {
    setState(() {
      _selectedCountryId = id;
      _selectedStateId   = null;
      _selectedCityId    = null;
      _states = [];
      _cities = [];
    });
    if (id != null) _loadStates(id);
  }

  void _onStateChanged(int? id) {
    setState(() {
      _selectedStateId = id;
      _selectedCityId  = null;
      _cities          = [];
    });
    if (id != null) _loadCities(id);
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(1990),
      firstDate: DateTime(1940),
      lastDate:  DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme:
              const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  Future<void> _pickProfilePic() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512, maxHeight: 512, imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() { _profileFile = file; _profileBytes = bytes; });
  }

  void _reset() {
    _nameCtrl.clear();   _mobileCtrl.clear();    _emailCtrl.clear();
    _panIdCtrl.clear();  _aadharIdCtrl.clear();  _pinCodeCtrl.clear();
    _addressCtrl.clear(); _latitudeCtrl.clear();  _longitudeCtrl.clear();
    _usernameCtrl.clear(); _passwordCtrl.clear(); _confirmPasswordCtrl.clear();
    setState(() {
      _selectedEntityId      = null;
      _selectedRoleId        = null;
      _selectedGender        = null;
      _selectedAccountStatus = 1;
      _selectedCountryId     = null;
      _selectedStateId       = null;
      _selectedCityId        = null;
      _dateOfBirth           = null;
      _profileFile           = null;
      _profileBytes          = null;
      _cities                = [];
    });
  }

  Future<void> _save() async {
    final name     = _nameCtrl.text.trim();
    final mobile   = _mobileCtrl.text.trim();
    final email    = _emailCtrl.text.trim();
    final panId    = _panIdCtrl.text.trim();
    final aadharId = _aadharIdCtrl.text.trim();
    final pinCode  = _pinCodeCtrl.text.trim();
    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;
    final confirm  = _confirmPasswordCtrl.text;

    if (name.isEmpty)              { _showError('Name is required.');         return; }
    if (mobile.isEmpty)            { _showError('Mobile No is required.');    return; }
    if (_selectedRoleId == null)   { _showError('Role is required.');         return; }
    if (email.isEmpty)             { _showError('Email is required.');        return; }
    if (panId.isEmpty)             { _showError('PAN ID is required.');       return; }
    if (aadharId.isEmpty)          { _showError('Aadhar ID is required.');    return; }
    if (pinCode.isEmpty)           { _showError('Pincode is required.');      return; }
    if (username.isEmpty)          { _showError('Username is required.');     return; }
    if (!_isEdit && password.isEmpty) {
      _showError('Password is required.');
      return;
    }
    if (password.isNotEmpty && password != confirm) {
      _showError('Passwords do not match.');
      return;
    }
    final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRe.hasMatch(email)) {
      _showError('Enter a valid email address.');
      return;
    }

    setState(() => _isSaving = true);

    final fields = <String, String>{
      'name':     name,
      'mobile':   mobile,
      'email':    email,
      'panId':    panId,
      'aadharId': aadharId,
      'pinCode':  pinCode,
      'username': username,
      if (password.isNotEmpty)               'password':      password,
      if (_selectedEntityId != null)         'entityId':      _selectedEntityId!.toString(),
      if (_selectedRoleId   != null)         'roleId':        _selectedRoleId!.toString(),
      if (_selectedGender   != null)         'gender':        _selectedGender!,
      'accountStatus':                        _selectedAccountStatus.toString(),
      if (_selectedCountryId != null)        'countryId':     _selectedCountryId!.toString(),
      if (_selectedStateId   != null)        'stateId':       _selectedStateId!.toString(),
      if (_selectedCityId    != null)        'cityId':        _selectedCityId!.toString(),
      if (_addressCtrl.text.trim().isNotEmpty) 'address':     _addressCtrl.text.trim(),
      if (_latitudeCtrl.text.trim().isNotEmpty)  'latitude':  _latitudeCtrl.text.trim(),
      if (_longitudeCtrl.text.trim().isNotEmpty) 'longitude': _longitudeCtrl.text.trim(),
      if (_dateOfBirth != null)
        'dateOfBirth': DateFormat('yyyy-MM-dd').format(_dateOfBirth!),
    };

    final res = _isEdit
        ? await ApiService.putMultipart(
            UrlApi.user(widget.editUser!.id),
            fields,
            fileBytes: _profileBytes,
            fileName:  _profileFile?.name,
            fileField: 'profile_pic',
          )
        : await ApiService.postMultipart(
            UrlApi.users,
            fields,
            fileBytes: _profileBytes,
            fileName:  _profileFile?.name,
            fileField: 'profile_pic',
          );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      context.pop(true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to save user.');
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
    _nameCtrl.dispose();     _mobileCtrl.dispose();   _emailCtrl.dispose();
    _panIdCtrl.dispose();    _aadharIdCtrl.dispose();  _pinCodeCtrl.dispose();
    _addressCtrl.dispose();  _latitudeCtrl.dispose();  _longitudeCtrl.dispose();
    _usernameCtrl.dispose(); _passwordCtrl.dispose();  _confirmPasswordCtrl.dispose();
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
          _isEdit ? 'Edit User' : 'Add User',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoadingDropdowns
          ? const Center(child: CupertinoActivityIndicator())
          : UserFormView(
              nameCtrl:            _nameCtrl,
              mobileCtrl:          _mobileCtrl,
              emailCtrl:           _emailCtrl,
              panIdCtrl:           _panIdCtrl,
              aadharIdCtrl:        _aadharIdCtrl,
              pinCodeCtrl:         _pinCodeCtrl,
              addressCtrl:         _addressCtrl,
              latitudeCtrl:        _latitudeCtrl,
              longitudeCtrl:       _longitudeCtrl,
              usernameCtrl:        _usernameCtrl,
              passwordCtrl:        _passwordCtrl,
              confirmPasswordCtrl: _confirmPasswordCtrl,
              entities:            _entities,
              roles:               _roles,
              countries:           _countries,
              states:              _states,
              cities:              _cities,
              selectedEntityId:       _selectedEntityId,
              selectedRoleId:         _selectedRoleId,
              selectedGender:         _selectedGender,
              selectedAccountStatus:  _selectedAccountStatus,
              selectedCountryId:      _selectedCountryId,
              selectedStateId:        _selectedStateId,
              selectedCityId:         _selectedCityId,
              dateOfBirth:            _dateOfBirth,
              isStatesLoading:        _isStatesLoading,
              isCitiesLoading:        _isCitiesLoading,
              isSaving:               _isSaving,
              isEdit:                 _isEdit,
              profileBytes:           _profileBytes,
              existingProfileUrl:     _existingProfileUrl,
              onEntityChanged: (v) => setState(() => _selectedEntityId = v),
              onRoleChanged:   (v) => setState(() => _selectedRoleId   = v),
              onGenderChanged: (v) => setState(() => _selectedGender   = v),
              onStatusChanged: (v) => setState(() => _selectedAccountStatus = v),
              onCountryChanged: _onCountryChanged,
              onStateChanged:   _onStateChanged,
              onCityChanged: (v) => setState(() => _selectedCityId = v),
              onPickDob:        _pickDob,
              onPickProfilePic: _pickProfilePic,
              onSave:           _save,
              onReset:          _reset,
            ),
    );
  }
}
