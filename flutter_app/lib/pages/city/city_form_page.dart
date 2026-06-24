import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/reference_models.dart';
import '../../url_api.dart';
import '../../views/city/city_form_view.dart';
// ignore_for_file: use_build_context_synchronously

class CityFormPage extends StatefulWidget {
  final CityModel? editCity;
  const CityFormPage({super.key, this.editCity});

  @override
  State<CityFormPage> createState() => _CityFormPageState();
}

class _CityFormPageState extends State<CityFormPage> {
  final _nameCtrl    = TextEditingController();
  final _pinCodeCtrl = TextEditingController();
  final _latCtrl     = TextEditingController();
  final _lngCtrl     = TextEditingController();

  List<StateModel> _states          = [];
  int?             _selectedStateId;
  bool             _isLoadingStates = true;
  bool             _isSaving        = false;

  bool get _isEdit => widget.editCity != null;

  @override
  void initState() {
    super.initState();
    _loadStates();
    _prefillIfEdit();
  }

  void _prefillIfEdit() {
    final c = widget.editCity;
    if (c == null) return;
    _nameCtrl.text    = c.name;
    _pinCodeCtrl.text = c.pinCode   ?? '';
    _latCtrl.text     = c.latitude  ?? '';
    _lngCtrl.text     = c.longitude ?? '';
    _selectedStateId  = c.stateId;
  }

  Future<void> _loadStates() async {
    final res = await ApiService.get(UrlApi.states);
    if (!mounted) return;
    setState(() {
      if (res['success'] == true) {
        _states = (res['data'] as List<dynamic>? ?? [])
            .map((e) => StateModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      _isLoadingStates = false;
    });
  }

  Future<void> _viewLocation() async {
    final lat = _latCtrl.text.trim();
    final lng = _lngCtrl.text.trim();
    if (lat.isEmpty || lng.isEmpty || lat == '0' || lng == '0') {
      _showError('Please enter valid latitude and longitude first.');
      return;
    }
    final url = 'https://www.google.com/maps?q=$lat,$lng';
    // Show URL in dialog — user can copy and open in browser
    await showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('View Location'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text('Lat: $lat  Lng: $lng',
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            SelectableText(url, style: const TextStyle(fontSize: 11)),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => context.pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _clearLocation() {
    setState(() { _latCtrl.clear(); _lngCtrl.clear(); });
  }

  Future<void> _save() async {
    final name    = _nameCtrl.text.trim();
    final pinCode = _pinCodeCtrl.text.trim();
    final lat     = _latCtrl.text.trim();
    final lng     = _lngCtrl.text.trim();

    if (name.isEmpty)           { _showError('City name is required.');  return; }
    if (_selectedStateId == null){ _showError('State is required.');      return; }
    if (pinCode.isEmpty)        { _showError('Pin code is required.');   return; }
    if (lat.isNotEmpty && double.tryParse(lat) == null) {
      _showError('Latitude must be a valid number.'); return;
    }
    if (lng.isNotEmpty && double.tryParse(lng) == null) {
      _showError('Longitude must be a valid number.'); return;
    }

    setState(() => _isSaving = true);

    final body = {
      'name':    name,
      'stateId': _selectedStateId.toString(),
      'pinCode': pinCode,
      if (lat.isNotEmpty) 'latitude':  lat,
      if (lng.isNotEmpty) 'longitude': lng,
    };

    final res = _isEdit
        ? await ApiService.put(UrlApi.cityById(widget.editCity!.id), body)
        : await ApiService.post(UrlApi.cities, body, auth: true);

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] == true) {
      context.pop(true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to save city.');
    }
  }

  void _reset() {
    _nameCtrl.clear();
    _pinCodeCtrl.clear();
    _latCtrl.clear();
    _lngCtrl.clear();
    setState(() => _selectedStateId = null);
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
    _pinCodeCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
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
          _isEdit ? 'Edit City' : 'Add City',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoadingStates
          ? const Center(child: CupertinoActivityIndicator())
          : CityFormView(
              nameCtrl:        _nameCtrl,
              pinCodeCtrl:     _pinCodeCtrl,
              latCtrl:         _latCtrl,
              lngCtrl:         _lngCtrl,
              states:          _states,
              selectedStateId: _selectedStateId,
              isSaving:        _isSaving,
              isEdit:          _isEdit,
              onStateChanged:  (v) => setState(() => _selectedStateId = v),
              onViewLocation:  _viewLocation,
              onClearLocation: _clearLocation,
              onSave:          _save,
              onReset:         _reset,
            ),
    );
  }
}
