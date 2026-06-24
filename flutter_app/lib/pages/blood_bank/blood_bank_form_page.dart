import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/blood_bank_onboard_model.dart';
import '../../models/reference_models.dart';
import '../../models/user_model.dart';
import '../../url_api.dart';
import '../../views/blood_bank/blood_bank_form_view.dart';
// ignore_for_file: use_build_context_synchronously

class BloodBankFormPage extends StatefulWidget {
  final BloodBankOnboardModel? editBloodBank;
  const BloodBankFormPage({super.key, this.editBloodBank});
  @override State<BloodBankFormPage> createState() => _BloodBankFormPageState();
}

class _BloodBankFormPageState extends State<BloodBankFormPage> {
  // Controllers
  final _nameCtrl               = TextEditingController();
  final _licenseNumberCtrl      = TextEditingController();
  final _contactPersonCtrl      = TextEditingController();
  final _bloodBankCodeCtrl      = TextEditingController();
  final _emailCtrl              = TextEditingController();
  final _mobileCtrl             = TextEditingController();
  final _gstinCtrl              = TextEditingController();
  final _panIdCtrl              = TextEditingController();
  final _addressCtrl            = TextEditingController();
  final _pincodeCtrl            = TextEditingController();
  final _ffpCompanyCtrl         = TextEditingController();
  final _finalOfferCtrl         = TextEditingController();
  final _paymentTermsCtrl       = TextEditingController();
  final _faxCtrl                = TextEditingController();
  final _bankAccountCtrl        = TextEditingController();
  final _ifscCtrl               = TextEditingController();
  final _customerCareCtrl       = TextEditingController();
  final _billingAddressCtrl     = TextEditingController();
  final _latCtrl                = TextEditingController();
  final _lngCtrl                = TextEditingController();

  // Dropdowns
  List<CountryModel>  _countries       = [];
  List<StateModel>    _states          = [];
  List<CityModel>     _cities          = [];
  int?  _selectedCountryId;
  int?  _selectedStateId;
  int?  _selectedCityId;
  int   _selectedStatus = 1; // 1=active 0=inactive
  DateTime? _licenseValidity;

  // Loading flags
  bool _isLoadingDropdowns = true;
  bool _isStatesLoading    = false;
  bool _isCitiesLoading    = false;
  bool _isSaving           = false;

  // Media
  XFile?     _logoFile;
  Uint8List? _logoBytes;
  List<XFile>     _docFiles  = [];
  List<Uint8List> _docBytes  = [];

  bool get _isEdit => widget.editBloodBank != null;
  String? get _existingLogoUrl {
    final l = widget.editBloodBank?.logo;
    if (l == null) return null;
    return '${ApiService.baseUrl.replaceAll('/api', '')}$l';
  }

  @override
  void initState() { super.initState(); _loadDropdowns(); _prefillIfEdit(); }

  void _prefillIfEdit() {
    final bb = widget.editBloodBank;
    if (bb == null) return;
    _nameCtrl.text           = bb.name;
    _licenseNumberCtrl.text  = bb.entityLicenseNumber;
    _contactPersonCtrl.text  = bb.entityContactPerson  ?? '';
    _bloodBankCodeCtrl.text  = bb.bloodBankCode        ?? '';
    _emailCtrl.text          = bb.email                ?? '';
    _mobileCtrl.text         = bb.mobileNo             ?? '';
    _gstinCtrl.text          = bb.gstin                ?? '';
    _panIdCtrl.text          = bb.panId                ?? '';
    _addressCtrl.text        = bb.address              ?? '';
    _pincodeCtrl.text        = bb.pincode              ?? '';
    _ffpCompanyCtrl.text     = bb.ffpProcurementCompany ?? '';
    _finalOfferCtrl.text     = bb.finalAcceptedOffer   ?? '';
    _paymentTermsCtrl.text   = bb.paymentTerms         ?? '';
    _faxCtrl.text            = bb.faxNumber            ?? '';
    _bankAccountCtrl.text    = bb.bankAccountNumber    ?? '';
    _ifscCtrl.text           = bb.ifscCode             ?? '';
    _customerCareCtrl.text   = bb.entityCustomerCareNo ?? '';
    _billingAddressCtrl.text = bb.billingAddress       ?? '';
    _latCtrl.text            = bb.latitude             ?? '';
    _lngCtrl.text            = bb.longitude            ?? '';
    _selectedCountryId       = bb.countryId;
    _selectedStateId         = bb.stateId;
    _selectedCityId          = bb.cityId;
    _selectedStatus          = bb.accountStatus == 'active' ? 1 : 0;
    if (bb.licenseValidity != null) {
      _licenseValidity = DateTime.tryParse(bb.licenseValidity!);
    }
  }

  Future<void> _loadDropdowns() async {
    setState(() => _isLoadingDropdowns = true);
    final results = await Future.wait([
      ApiService.get(UrlApi.countries),
      ApiService.get(UrlApi.states),
    ]);
    if (!mounted) return;
    setState(() {
      if (results[0]['success'] == true) {
        _countries = (results[0]['data'] as List<dynamic>? ?? [])
            .map((e) => CountryModel.fromJson(e as Map<String, dynamic>)).toList();
      }
      if (results[1]['success'] == true) {
        _states = (results[1]['data'] as List<dynamic>? ?? [])
            .map((e) => StateModel.fromJson(e as Map<String, dynamic>)).toList();
      }
      _isLoadingDropdowns = false;
    });
    if (_selectedStateId != null) await _loadCities(_selectedStateId!);
  }

  Future<void> _onCountryChanged(int? id) async {
    setState(() { _selectedCountryId = id; _selectedStateId = null; _selectedCityId = null; _states = []; _cities = []; _isStatesLoading = true; });
    final res = await ApiService.get(UrlApi.states);
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) {
        _states = (res['data'] as List<dynamic>? ?? [])
            .map((e) => StateModel.fromJson(e as Map<String, dynamic>)).toList();
      }
      _isStatesLoading = false;
    });
  }

  Future<void> _onStateChanged(int? id) async {
    setState(() { _selectedStateId = id; _selectedCityId = null; _cities = []; });
    if (id != null) await _loadCities(id);
  }

  Future<void> _loadCities(int stateId) async {
    setState(() => _isCitiesLoading = true);
    final res = await ApiService.get(UrlApi.stateCities(stateId));
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) {
        _cities = (res['data'] as List<dynamic>? ?? [])
            .map((e) => CityModel.fromJson(e as Map<String, dynamic>)).toList();
      }
      _isCitiesLoading = false;
    });
  }

  Future<void> _pickLogo() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() { _logoFile = file; _logoBytes = bytes; });
  }

  Future<void> _pickDocuments() async {
    final files = await ImagePicker().pickMultiImage(imageQuality: 80);
    if (files.isEmpty) return;
    final bytesList = await Future.wait(files.map((f) => f.readAsBytes()));
    setState(() { _docFiles = [..._docFiles, ...files]; _docBytes = [..._docBytes, ...bytesList]; });
  }

  void _removeDoc(int index) => setState(() { _docFiles.removeAt(index); _docBytes.removeAt(index); });

  Future<void> _pickLicenseValidity() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _licenseValidity ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(2000), lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(colorScheme: const ColorScheme.light(primary: AppColors.primary)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _licenseValidity = picked);
  }

  Future<void> _viewLocation() async {
    final lat = _latCtrl.text.trim();
    final lng = _lngCtrl.text.trim();
    if (lat.isEmpty || lng.isEmpty) { _showError('Enter latitude and longitude first.'); return; }
    await showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('View Location'),
        content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 6),
          Text('Lat: $lat  Lng: $lng'),
          const SizedBox(height: 8),
          SelectableText('https://www.google.com/maps?q=$lat,$lng', style: const TextStyle(fontSize: 11)),
        ]),
        actions: [CupertinoDialogAction(onPressed: () => context.pop(), child: const Text('Close'))],
      ),
    );
  }

  void _clearLocation() => setState(() { _latCtrl.clear(); _lngCtrl.clear(); });

  Future<void> _save() async {
    final name    = _nameCtrl.text.trim();
    final license = _licenseNumberCtrl.text.trim();
    final mobile  = _mobileCtrl.text.trim();
    final email   = _emailCtrl.text.trim();

    if (name.isEmpty)    { _showError('Name is required.');                  return; }
    if (license.isEmpty) { _showError('License number is required.');        return; }
    if (mobile.isEmpty)  { _showError('Mobile number is required.');         return; }
    if (email.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _showError('Enter a valid email address.'); return;
    }
    final lat = _latCtrl.text.trim();
    final lng = _lngCtrl.text.trim();
    if (lat.isNotEmpty && double.tryParse(lat) == null) { _showError('Latitude must be a number.'); return; }
    if (lng.isNotEmpty && double.tryParse(lng) == null) { _showError('Longitude must be a number.'); return; }

    setState(() => _isSaving = true);

    final fields = <String, String>{
      'name':                   name,
      'entityLicenseNumber':    license,
      if (_licenseValidity != null) 'licenseValidity': DateFormat('yyyy-MM-dd').format(_licenseValidity!),
      if (_contactPersonCtrl.text.trim().isNotEmpty)   'entityContactPerson':    _contactPersonCtrl.text.trim(),
      if (_bloodBankCodeCtrl.text.trim().isNotEmpty)   'bloodBankCode':          _bloodBankCodeCtrl.text.trim(),
      if (email.isNotEmpty)                            'email':                  email,
      'mobileNo':               mobile,
      if (_gstinCtrl.text.trim().isNotEmpty)           'gstin':                  _gstinCtrl.text.trim(),
      if (_panIdCtrl.text.trim().isNotEmpty)           'panId':                  _panIdCtrl.text.trim(),
      if (_selectedCountryId != null)                  'countryId':              _selectedCountryId.toString(),
      if (_selectedStateId   != null)                  'stateId':                _selectedStateId.toString(),
      if (_selectedCityId    != null)                  'cityId':                 _selectedCityId.toString(),
      if (_addressCtrl.text.trim().isNotEmpty)         'address':                _addressCtrl.text.trim(),
      if (_pincodeCtrl.text.trim().isNotEmpty)         'pincode':                _pincodeCtrl.text.trim(),
      if (_ffpCompanyCtrl.text.trim().isNotEmpty)      'ffpProcurementCompany':  _ffpCompanyCtrl.text.trim(),
      if (_finalOfferCtrl.text.trim().isNotEmpty)      'finalAcceptedOffer':     _finalOfferCtrl.text.trim(),
      if (_paymentTermsCtrl.text.trim().isNotEmpty)    'paymentTerms':           _paymentTermsCtrl.text.trim(),
      if (_faxCtrl.text.trim().isNotEmpty)             'faxNumber':              _faxCtrl.text.trim(),
      if (_bankAccountCtrl.text.trim().isNotEmpty)     'bankAccountNumber':      _bankAccountCtrl.text.trim(),
      if (_ifscCtrl.text.trim().isNotEmpty)            'ifscCode':               _ifscCtrl.text.trim(),
      if (_customerCareCtrl.text.trim().isNotEmpty)    'entityCustomerCareNo':   _customerCareCtrl.text.trim(),
      if (_billingAddressCtrl.text.trim().isNotEmpty)  'billingAddress':         _billingAddressCtrl.text.trim(),
      if (lat.isNotEmpty)                              'latitude':               lat,
      if (lng.isNotEmpty)                              'longitude':              lng,
      'accountStatus': _selectedStatus == 1 ? 'active' : 'inactive',
    };

    final docs = List.generate(_docBytes.length, (i) => MapEntry(_docFiles[i].name, _docBytes[i]));

    final res = _isEdit
        ? await ApiService.putMultipartFull(UrlApi.bloodBank(widget.editBloodBank!.id), fields,
            logoBytes: _logoBytes, logoFileName: _logoFile?.name, documents: docs)
        : await ApiService.postMultipartFull(UrlApi.bloodBanks, fields,
            logoBytes: _logoBytes, logoFileName: _logoFile?.name, documents: docs);

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (res['success'] == true) { context.pop(true); }
    else { _showError(res['error']?.toString() ?? 'Failed to save.'); }
  }

  void _reset() {
    for (final c in [_nameCtrl, _licenseNumberCtrl, _contactPersonCtrl, _bloodBankCodeCtrl,
      _emailCtrl, _mobileCtrl, _gstinCtrl, _panIdCtrl, _addressCtrl, _pincodeCtrl,
      _ffpCompanyCtrl, _finalOfferCtrl, _paymentTermsCtrl, _faxCtrl, _bankAccountCtrl,
      _ifscCtrl, _customerCareCtrl, _billingAddressCtrl, _latCtrl, _lngCtrl]) { c.clear(); }
    setState(() {
      _selectedCountryId = null; _selectedStateId = null; _selectedCityId = null;
      _selectedStatus = 1; _licenseValidity = null;
      _logoFile = null; _logoBytes = null; _docFiles = []; _docBytes = [];
      _cities = [];
    });
  }

  void _showError(String msg) => showCupertinoDialog<void>(
    context: context,
    builder: (_) => CupertinoAlertDialog(
      title: const Text('Error'), content: Text(msg),
      actions: [CupertinoDialogAction(onPressed: () => context.pop(), child: const Text('OK'))],
    ),
  );

  @override
  void dispose() {
    for (final c in [_nameCtrl, _licenseNumberCtrl, _contactPersonCtrl, _bloodBankCodeCtrl,
      _emailCtrl, _mobileCtrl, _gstinCtrl, _panIdCtrl, _addressCtrl, _pincodeCtrl,
      _ffpCompanyCtrl, _finalOfferCtrl, _paymentTermsCtrl, _faxCtrl, _bankAccountCtrl,
      _ifscCtrl, _customerCareCtrl, _billingAddressCtrl, _latCtrl, _lngCtrl]) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0, scrolledUnderElevation: 0,
        leading: GestureDetector(onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.xmark, color: AppColors.primary, size: 18)),
        title: Text(_isEdit ? 'Edit Blood Bank' : 'Add Blood Bank',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
      ),
      body: _isLoadingDropdowns
          ? const Center(child: CupertinoActivityIndicator())
          : BloodBankFormView(
              nameCtrl: _nameCtrl, licenseNumberCtrl: _licenseNumberCtrl,
              contactPersonCtrl: _contactPersonCtrl, bloodBankCodeCtrl: _bloodBankCodeCtrl,
              emailCtrl: _emailCtrl, mobileCtrl: _mobileCtrl, gstinCtrl: _gstinCtrl,
              panIdCtrl: _panIdCtrl, addressCtrl: _addressCtrl, pincodeCtrl: _pincodeCtrl,
              ffpCompanyCtrl: _ffpCompanyCtrl, finalOfferCtrl: _finalOfferCtrl,
              paymentTermsCtrl: _paymentTermsCtrl, faxCtrl: _faxCtrl,
              bankAccountCtrl: _bankAccountCtrl, ifscCtrl: _ifscCtrl,
              customerCareCtrl: _customerCareCtrl, billingAddressCtrl: _billingAddressCtrl,
              latCtrl: _latCtrl, lngCtrl: _lngCtrl,
              countries: _countries, states: _states, cities: _cities,
              selectedCountryId: _selectedCountryId, selectedStateId: _selectedStateId,
              selectedCityId: _selectedCityId, selectedStatus: _selectedStatus,
              licenseValidity: _licenseValidity,
              isStatesLoading: _isStatesLoading, isCitiesLoading: _isCitiesLoading,
              isSaving: _isSaving, isEdit: _isEdit,
              logoBytes: _logoBytes, existingLogoUrl: _existingLogoUrl,
              docBytes: _docBytes, existingDocs: widget.editBloodBank?.documents ?? [],
              onCountryChanged: _onCountryChanged, onStateChanged: _onStateChanged,
              onCityChanged: (v) => setState(() => _selectedCityId = v),
              onStatusChanged: (v) => setState(() => _selectedStatus = v),
              onPickLicenseValidity: _pickLicenseValidity,
              onPickLogo: _pickLogo, onPickDocuments: _pickDocuments, onRemoveDoc: _removeDoc,
              onViewLocation: _viewLocation, onClearLocation: _clearLocation,
              onSave: _save, onReset: _reset,
            ),
    );
  }
}
