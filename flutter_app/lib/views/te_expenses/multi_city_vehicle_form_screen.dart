// MultiCityVehicleFormScreen — Multi-City Personal Vehicle claim.
// Manager+ only. Limit: 1 per calendar month.
// Uploads odometer photos + fuel/FASTag bills, then POSTs claim.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import 'claim_status_screen.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary    = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface    = Colors.white;
const Color _kBorder     = Color(0xFFE5E7EB);
const Color _kText       = Color(0xFF111827);
const Color _kSubText    = Color(0xFF6B7280);
const Color _kGreen      = Color(0xFF10B981);
const Color _kAmber      = Color(0xFFF59E0B);
const Color _kRed        = Color(0xFFEF4444);
const double _kRadius    = 12;

const double _kFuelRate = 6.0;   // ₹ per km
const int    _kMaxKm    = 1000;
const int    _kWarnKm   = 900;
const int    _kMaxNights = 3;

final _dateFmt  = DateFormat('d MMM yyyy');
final _moneyFmt = NumberFormat('#,##0.00', 'en_IN');

String _monthKey(DateTime d) {
  final mm = d.month.toString().padLeft(2, '0');
  return '${d.year}-$mm';
}

// ── Photo model ───────────────────────────────────────────────────────────────

class _Photo {
  final Uint8List bytes;
  final String    fileName;
  _Photo(this.bytes, this.fileName);
}

// ── Screen ────────────────────────────────────────────────────────────────────

class MultiCityVehicleFormScreen extends StatefulWidget {
  const MultiCityVehicleFormScreen({super.key});

  @override
  State<MultiCityVehicleFormScreen> createState() =>
      _MultiCityVehicleFormScreenState();
}

class _MultiCityVehicleFormScreenState
    extends State<MultiCityVehicleFormScreen> {
  // ── Eligibility ────────────────────────────────────────────────────────────
  bool    _eligLoading = true;
  bool    _eligible    = false;
  int     _usedCount   = 0;
  String? _eligReason;

  // ── Form ───────────────────────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();

  // Dates
  DateTime? _startDate;
  DateTime? _endDate;

  // Cities
  final GlobalKey<AnimatedListState> _citiesKey = GlobalKey();
  final List<TextEditingController>  _cityCtrlList = [];

  // Odometer
  final _oStartCtrl = TextEditingController();
  final _oEndCtrl   = TextEditingController();
  _Photo? _oStartPhoto;
  _Photo? _oEndPhoto;

  // Bills
  final List<_Photo> _fuelBills   = [];
  final List<_Photo> _fastagBills = [];

  // Purpose
  final _purposeCtrl = TextEditingController();

  // Submit
  bool    _submitting = false;
  String? _submitError;

  // ── Computed ────────────────────────────────────────────────────────────────
  int get _nights =>
      (_startDate != null && _endDate != null)
          ? _endDate!.difference(_startDate!).inDays
          : 0;

  int get _oStart => int.tryParse(_oStartCtrl.text.trim()) ?? 0;
  int get _oEnd   => int.tryParse(_oEndCtrl.text.trim())   ?? 0;
  int get _km     => (_oEnd > _oStart) ? _oEnd - _oStart   : 0;
  double get _fuelAmount => _km * _kFuelRate;

  bool get _kmOverLimit => _km > _kMaxKm;

  @override
  void initState() {
    super.initState();
    _addCityRow(animate: false);
    _addCityRow(animate: false);
    _loadEligibility();
  }

  @override
  void dispose() {
    _oStartCtrl.dispose();
    _oEndCtrl.dispose();
    _purposeCtrl.dispose();
    for (final c in _cityCtrlList) { c.dispose(); }
    super.dispose();
  }

  // ── Eligibility ────────────────────────────────────────────────────────────

  Future<void> _loadEligibility() async {
    setState(() => _eligLoading = true);
    final res = await ApiService.getMultiCityEligibility(
        _monthKey(DateTime.now()));
    if (!mounted) return;
    final data = res['success'] == true
        ? res['data'] as Map<String, dynamic>
        : null;
    setState(() {
      _eligLoading = false;
      _eligible    = data?['eligible'] == true;
      _usedCount   = (data?['used_count'] as num?)?.toInt() ?? 0;
      _eligReason  = data?['reason']?.toString();
    });
  }

  // ── City list ──────────────────────────────────────────────────────────────

  void _addCityRow({bool animate = true}) {
    final ctrl = TextEditingController();
    _cityCtrlList.add(ctrl);
    if (animate) {
      _citiesKey.currentState?.insertItem(
        _cityCtrlList.length - 1,
        duration: const Duration(milliseconds: 220),
      );
    }
    setState(() {});
  }

  void _removeCityRow(int index) {
    if (_cityCtrlList.length <= 2) return;
    _cityCtrlList[index].dispose();
    _cityCtrlList.removeAt(index);
    _citiesKey.currentState?.removeItem(
      index,
      (ctx, anim) => SizeTransition(
        sizeFactor: anim,
        child: _CityRow(
          index:      index,
          controller: TextEditingController(),
          onRemove:   () {},
          canRemove:  false,
        ),
      ),
      duration: const Duration(milliseconds: 180),
    );
    setState(() {});
  }

  // ── Photo picking ──────────────────────────────────────────────────────────

  Future<_Photo?> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return _Photo(bytes, picked.name);
  }

  Future<void> _pickOdometerStart() async {
    final p = await _pickPhoto();
    if (p != null && mounted) setState(() => _oStartPhoto = p);
  }

  Future<void> _pickOdometerEnd() async {
    final p = await _pickPhoto();
    if (p != null && mounted) setState(() => _oEndPhoto = p);
  }

  Future<void> _addFuelBill() async {
    final p = await _pickPhoto();
    if (p != null && mounted) setState(() => _fuelBills.add(p));
  }

  Future<void> _addFastagBill() async {
    final p = await _pickPhoto();
    if (p != null && mounted) setState(() => _fastagBills.add(p));
  }

  // ── Date range picker ──────────────────────────────────────────────────────

  Future<void> _pickDateRange() async {
    final initial = DateTimeRange(
      start: _startDate ?? DateTime.now(),
      end:   _endDate   ?? DateTime.now().add(const Duration(days: 1)),
    );
    final picked = await showDateRangePicker(
      context:      context,
      firstDate:    DateTime(2024),
      lastDate:     DateTime.now(),
      initialDateRange: initial,
      helpText:     'Select trip dates (max $_kMaxNights nights)',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _kPrimary),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final nights = picked.end.difference(picked.start).inDays;
    if (nights > _kMaxNights) {
      _showSnack('Maximum $_kMaxNights nights allowed. Please adjust dates.');
      return;
    }
    setState(() {
      _startDate = picked.start;
      _endDate   = picked.end;
    });
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Manual checks
    if (_startDate == null || _endDate == null) {
      _showSnack('Please select trip start and end dates');
      return;
    }
    if (_nights > _kMaxNights) {
      _showSnack('Trip cannot exceed $_kMaxNights nights');
      return;
    }

    final cities = _cityCtrlList
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (cities.length < 2) {
      _showSnack('At least 2 cities are required');
      return;
    }

    if (_oStartPhoto == null) {
      _showSnack('Please upload the start odometer photo');
      return;
    }
    if (_oEndPhoto == null) {
      _showSnack('Please upload the end odometer photo');
      return;
    }
    if (_oEnd <= _oStart) {
      _showSnack('End odometer must be greater than start odometer');
      return;
    }
    if (_kmOverLimit) {
      _showSnack('Total distance exceeds the 1,000 km limit');
      return;
    }
    if (_fuelBills.isEmpty) {
      _showSnack('Please attach at least one fuel bill');
      return;
    }
    if (_fastagBills.isEmpty) {
      _showSnack('Please attach at least one FASTag bill');
      return;
    }

    setState(() { _submitting = true; _submitError = null; });

    // ── Upload all files ────────────────────────────────────────────────────
    Future<String?> upload(_Photo p) async {
      final r = await ApiService.uploadTeFile(p.bytes, p.fileName);
      return r['success'] == true ? r['url']?.toString() : null;
    }

    final oStartUrl = await upload(_oStartPhoto!);
    if (!mounted) return;
    if (oStartUrl == null) {
      setState(() { _submitting = false; _submitError = 'Failed to upload start odometer photo'; });
      return;
    }

    final oEndUrl = await upload(_oEndPhoto!);
    if (!mounted) return;
    if (oEndUrl == null) {
      setState(() { _submitting = false; _submitError = 'Failed to upload end odometer photo'; });
      return;
    }

    final fuelUrls = <String>[];
    for (final p in _fuelBills) {
      final url = await upload(p);
      if (!mounted) return;
      if (url == null) {
        setState(() { _submitting = false; _submitError = 'Failed to upload a fuel bill'; });
        return;
      }
      fuelUrls.add(url);
    }

    final fastagUrls = <String>[];
    for (final p in _fastagBills) {
      final url = await upload(p);
      if (!mounted) return;
      if (url == null) {
        setState(() { _submitting = false; _submitError = 'Failed to upload a FASTag bill'; });
        return;
      }
      fastagUrls.add(url);
    }

    // ── POST claim ──────────────────────────────────────────────────────────
    final res = await ApiService.submitMultiCityClaim({
      'start_date':               DateFormat('yyyy-MM-dd').format(_startDate!),
      'end_date':                 DateFormat('yyyy-MM-dd').format(_endDate!),
      'cities_visited':           cities,
      'odometer_start':           _oStart,
      'odometer_start_photo_url': oStartUrl,
      'odometer_end':             _oEnd,
      'odometer_end_photo_url':   oEndUrl,
      'computed_km':              _km,
      'fuel_bill_urls':           fuelUrls,
      'fastag_bill_urls':         fastagUrls,
      'purpose':                  _purposeCtrl.text.trim(),
    });
    if (!mounted) return;

    setState(() => _submitting = false);

    if (res['success'] == true) {
      final claimId = res['data']['id']?.toString() ?? '';
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ClaimStatusScreen(claimId: claimId),
      ));
    } else {
      setState(() =>
          _submitError = res['error']?.toString() ?? 'Submission failed');
    }
  }

  void _showSnack(String msg) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        title: const Text('Multi-City Personal Vehicle',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: _kText),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _eligLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildForm(),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Eligibility card
            _EligibilityCard(
              eligible:  _eligible,
              usedCount: _usedCount,
              reason:    _eligReason,
            ),
            const SizedBox(height: 16),

            if (!_eligible) ...[
              const SizedBox(height: 48),
              Center(
                child: Text(
                  _eligReason ?? 'Not eligible for this claim.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _kSubText),
                ),
              ),
            ] else ...[
              // ── Trip dates ───────────────────────────────────────────────
              const _SectionLabel('Trip Dates'),
              _DateRangeTile(
                startDate: _startDate,
                endDate:   _endDate,
                onTap:     _pickDateRange,
              ),
              if (_startDate != null && _endDate != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '$_nights night${_nights == 1 ? '' : 's'}  '
                    '(max $_kMaxNights)',
                    style: TextStyle(
                        fontSize: 12,
                        color: _nights > _kMaxNights ? _kRed : _kSubText),
                  ),
                ),
              const SizedBox(height: 16),

              // ── Cities ───────────────────────────────────────────────────
              const _SectionLabel('Cities Visited'),
              _buildCityList(),
              const SizedBox(height: 6),
              if (_cityCtrlList.length < 10)
                TextButton.icon(
                  onPressed: _addCityRow,
                  icon:  const Icon(Icons.add_location_alt_rounded, size: 18),
                  label: const Text('Add City'),
                  style: TextButton.styleFrom(
                      foregroundColor: _kPrimary,
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.zero),
                ),
              const SizedBox(height: 16),

              // ── Odometer ─────────────────────────────────────────────────
              const _SectionLabel('Odometer Readings'),
              _OdometerRow(
                label:     'Start Odometer (km)',
                ctrl:      _oStartCtrl,
                photo:     _oStartPhoto,
                onPick:    _pickOdometerStart,
                onClear:   () => setState(() => _oStartPhoto = null),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              _OdometerRow(
                label:     'End Odometer (km)',
                ctrl:      _oEndCtrl,
                photo:     _oEndPhoto,
                onPick:    _pickOdometerEnd,
                onClear:   () => setState(() => _oEndPhoto = null),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n <= 0) return 'Required';
                  if (_oStart > 0 && n <= _oStart) {
                    return 'Must be greater than start odometer';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // KM chip
              if (_km > 0) _KmChip(km: _km, fuelAmount: _fuelAmount),
              const SizedBox(height: 16),

              // ── Fuel bills ────────────────────────────────────────────────
              const _SectionLabel('Fuel Bills'),
              _MultiBillTile(
                label:     'Fuel receipts',
                photos:    _fuelBills,
                onAdd:     _addFuelBill,
                onRemove:  (i) => setState(() => _fuelBills.removeAt(i)),
                required:  true,
              ),
              const SizedBox(height: 16),

              // ── FASTag bills ──────────────────────────────────────────────
              const _SectionLabel('FASTag Bills'),
              _MultiBillTile(
                label:     'FASTag receipts',
                photos:    _fastagBills,
                onAdd:     _addFastagBill,
                onRemove:  (i) => setState(() => _fastagBills.removeAt(i)),
                required:  true,
              ),
              const SizedBox(height: 16),

              // ── Purpose ───────────────────────────────────────────────────
              const _SectionLabel('Purpose'),
              TextFormField(
                controller: _purposeCtrl,
                minLines:   3,
                maxLines:   6,
                decoration: _inputDec(
                    'Describe the business purpose (min 20 characters)'),
                validator: (v) {
                  if (v == null || v.trim().length < 20) {
                    return 'Purpose must be at least 20 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Error banner
              if (_submitError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ErrorBanner(message: _submitError!),
                ),

              // Submit
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  minimumSize:     const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: _submitting
                    ? const SizedBox(
                        height: 18, width: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Submit for Approval',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 15)),
              ),
              const SizedBox(height: 32),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCityList() {
    return Container(
      decoration: BoxDecoration(
        color:        _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border:       Border.all(color: _kBorder),
      ),
      child: AnimatedList(
        key:        _citiesKey,
        shrinkWrap: true,
        physics:    const NeverScrollableScrollPhysics(),
        initialItemCount: _cityCtrlList.length,
        itemBuilder: (ctx, index, animation) => SizeTransition(
          sizeFactor: animation,
          child: _CityRow(
            index:      index,
            controller: _cityCtrlList[index],
            onRemove:   () => _removeCityRow(index),
            canRemove:  _cityCtrlList.length > 2,
          ),
        ),
      ),
    );
  }
}

// ── Input decoration helper ────────────────────────────────────────────────────

InputDecoration _inputDec(String hint) => InputDecoration(
      hintText:        hint,
      hintStyle:       const TextStyle(color: _kSubText, fontSize: 13),
      filled:          true,
      fillColor:       _kSurface,
      contentPadding:  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border:          OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder)),
      enabledBorder:   OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder)),
      focusedBorder:   OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:     OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kRed)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kRed, width: 1.5)),
    );

// ── Eligibility card ──────────────────────────────────────────────────────────

class _EligibilityCard extends StatelessWidget {
  final bool    eligible;
  final int     usedCount;
  final String? reason;
  const _EligibilityCard({
    required this.eligible,
    required this.usedCount,
    this.reason,
  });

  @override
  Widget build(BuildContext context) {
    final color = eligible ? _kGreen : _kRed;
    final icon  = eligible
        ? Icons.check_circle_outline_rounded
        : Icons.block_rounded;
    final label = eligible
        ? 'Eligible — $usedCount of 1 claims used this month'
        : 'Limit reached — already claimed this month';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(_kRadius),
        border:       Border.all(color: color.withOpacity(0.30)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color)),
        ),
      ]),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _kText)),
      );
}

// ── Date range tile ───────────────────────────────────────────────────────────

class _DateRangeTile extends StatelessWidget {
  final DateTime?    startDate;
  final DateTime?    endDate;
  final VoidCallback onTap;
  const _DateRangeTile({
    required this.startDate,
    required this.endDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasRange = startDate != null && endDate != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color:        _kSurface,
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: _kBorder),
        ),
        child: Row(children: [
          const Icon(Icons.date_range_rounded, size: 18, color: _kPrimary),
          const SizedBox(width: 10),
          Text(
            hasRange
                ? '${_dateFmt.format(startDate!)}  →  ${_dateFmt.format(endDate!)}'
                : 'Select trip start & end date',
            style: TextStyle(
                fontSize: 14,
                color: hasRange ? _kText : _kSubText),
          ),
        ]),
      ),
    );
  }
}

// ── City row ──────────────────────────────────────────────────────────────────

class _CityRow extends StatelessWidget {
  final int                   index;
  final TextEditingController controller;
  final VoidCallback          onRemove;
  final bool                  canRemove;
  const _CityRow({
    required this.index,
    required this.controller,
    required this.onRemove,
    required this.canRemove,
  });

  @override
  Widget build(BuildContext context) => Column(children: [
        if (index > 0) const Divider(height: 1, color: _kBorder),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            Icon(Icons.location_on_rounded,
                size: 16,
                color: index == 0 ? _kGreen : (index == 1 ? _kRed : _kSubText)),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: controller,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: index == 0
                      ? 'Starting city'
                      : index == 1
                          ? 'Destination city'
                          : 'City ${index + 1}',
                  hintStyle: const TextStyle(color: _kSubText, fontSize: 13),
                  border:         InputBorder.none,
                  isDense:        true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Required';
                  return null;
                },
              ),
            ),
            if (canRemove)
              GestureDetector(
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 18, color: _kSubText),
                ),
              ),
          ]),
        ),
      ]);
}

// ── Odometer row ──────────────────────────────────────────────────────────────

class _OdometerRow extends StatelessWidget {
  final String                         label;
  final TextEditingController          ctrl;
  final _Photo?                        photo;
  final VoidCallback                   onPick;
  final VoidCallback                   onClear;
  final void Function(String)          onChanged;
  final String? Function(String?)?     validator;

  const _OdometerRow({
    required this.label,
    required this.ctrl,
    required this.photo,
    required this.onPick,
    required this.onClear,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:        _kSurface,
        borderRadius: BorderRadius.circular(8),
        border:       Border.all(color: _kBorder),
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _kSubText)),
              const SizedBox(height: 6),
              TextFormField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: onChanged,
                decoration: const InputDecoration(
                  hintText:        '0',
                  hintStyle:       TextStyle(color: _kSubText),
                  border:          InputBorder.none,
                  isDense:         true,
                  contentPadding:  EdgeInsets.zero,
                  suffixText:      'km',
                  suffixStyle:     TextStyle(color: _kSubText, fontSize: 13),
                ),
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _kText),
                validator: validator ??
                    (v) {
                      final n = int.tryParse(v?.trim() ?? '');
                      if (n == null || n <= 0) return 'Required';
                      return null;
                    },
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: photo == null ? onPick : null,
          child: Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color:        photo != null
                  ? _kGreen.withOpacity(0.08)
                  : _kBackground,
              borderRadius: BorderRadius.circular(8),
              border:       Border.all(
                  color: photo != null
                      ? _kGreen.withOpacity(0.4)
                      : _kBorder),
            ),
            child: photo == null
                ? const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.camera_alt_rounded,
                          size: 22, color: _kSubText),
                      SizedBox(height: 2),
                      Text('Photo', style: TextStyle(
                          fontSize: 10, color: _kSubText)),
                    ],
                  )
                : Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: Image.memory(photo!.bytes,
                          fit: BoxFit.cover,
                          width: 64, height: 64),
                    ),
                    Positioned(
                      top: 2, right: 2,
                      child: GestureDetector(
                        onTap: onClear,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle),
                          child: const Icon(Icons.close_rounded,
                              size: 12, color: Colors.white),
                        ),
                      ),
                    ),
                  ]),
          ),
        ),
      ]),
    );
  }
}

// ── KM chip ───────────────────────────────────────────────────────────────────

class _KmChip extends StatelessWidget {
  final int    km;
  final double fuelAmount;
  const _KmChip({required this.km, required this.fuelAmount});

  @override
  Widget build(BuildContext context) {
    final isOver = km > _kMaxKm;
    final isWarn = km >= _kWarnKm && !isOver;
    final color  = isOver ? _kRed : (isWarn ? _kAmber : _kSubText);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color:        color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(20),
              border:       Border.all(color: color.withOpacity(0.30)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (isOver || isWarn) ...[
                Icon(Icons.warning_amber_rounded, size: 14, color: color),
                const SizedBox(width: 4),
              ],
              Text('Total distance: $km km',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: color)),
            ]),
          ),
          const SizedBox(width: 10),
          Text('Fuel claim: ₹${_moneyFmt.format(fuelAmount)}',
              style: const TextStyle(
                  fontSize: 12, color: _kSubText)),
        ]),
        if (isOver)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Exceeds 1,000 km round-trip limit',
                style: TextStyle(fontSize: 12, color: _kRed)),
          )
        else if (isWarn)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Approaching limit (max $_kMaxKm km)',
                style: TextStyle(fontSize: 12, color: _kAmber)),
          ),
      ],
    );
  }
}

// ── Multi-bill upload tile ────────────────────────────────────────────────────

class _MultiBillTile extends StatelessWidget {
  final String           label;
  final List<_Photo>     photos;
  final VoidCallback     onAdd;
  final void Function(int) onRemove;
  final bool             required;

  const _MultiBillTile({
    required this.label,
    required this.photos,
    required this.onAdd,
    required this.onRemove,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:        _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border:       Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500,
                      color: _kSubText)),
            ),
            if (photos.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color:        _kPrimary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${photos.length} file${photos.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _kPrimary)),
              ),
          ]),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                for (var i = 0; i < photos.length; i++)
                  _BillThumb(
                    photo:    photos[i],
                    onRemove: () => onRemove(i),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color:        _kBackground,
                borderRadius: BorderRadius.circular(8),
                border:       Border.all(
                    color: _kPrimary.withOpacity(0.30),
                    style: BorderStyle.solid),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_rounded, size: 18, color: _kPrimary),
                  const SizedBox(width: 6),
                  Text(
                    photos.isEmpty ? 'Attach receipt' : 'Add another',
                    style: const TextStyle(
                        color: _kPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillThumb extends StatelessWidget {
  final _Photo       photo;
  final VoidCallback onRemove;
  const _BillThumb({required this.photo, required this.onRemove});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 56, height: 56,
        child: Stack(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(photo.bytes,
                fit: BoxFit.cover, width: 56, height: 56),
          ),
          Positioned(
            top: 2, right: 2,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                    color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded,
                    size: 11, color: Colors.white),
              ),
            ),
          ),
        ]),
      );
}

// ── Error banner ──────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color:        _kRed.withOpacity(0.07),
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: _kRed.withOpacity(0.30)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: _kRed),
          const SizedBox(width: 8),
          Expanded(
              child: Text(message,
                  style: const TextStyle(fontSize: 12, color: _kRed))),
        ]),
      );
}
