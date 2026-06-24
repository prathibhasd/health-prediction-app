// OutstationExpenseFormScreen — 3-step outstation T&E claim.
// Step 1: Trip details (date range, city, travel mode, ticket)
// Step 2: Lodging & Boarding (flat rate OR itemised per-night)
// Step 3: Review & Submit

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/entitlement_model.dart';
import '../../models/reference_models.dart';
import '../../models/te_claim_model.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface = Colors.white;
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kText = Color(0xFF111827);
const Color _kSubText = Color(0xFF6B7280);
const Color _kGreen = Color(0xFF10B981);
const Color _kRed = Color(0xFFEF4444);
const Color _kAmber = Color(0xFFF59E0B);
const Color _kPurple = Color(0xFF8B5CF6);
const double _kRadius = 8;

final _fmt = DateFormat('dd MMM yyyy');
final _fmtShort = DateFormat('dd MMM');
final _fmtMonth = DateFormat('yyyy-MM');
final _fmtIso = DateFormat('yyyy-MM-dd');

// ── Local data classes ────────────────────────────────────────────────────────

class _Photo {
  final Uint8List bytes;
  final String fileName;
  _Photo({required this.bytes, required this.fileName});
}

enum OutstationMode { train3Tier, train2Tier, acBus, economyAir }

extension OutstationModeExt on OutstationMode {
  String get label => switch (this) {
        OutstationMode.train3Tier => '3-Tier AC Train',
        OutstationMode.train2Tier => '2-Tier AC Train',
        OutstationMode.acBus => 'AC Bus',
        OutstationMode.economyAir => 'Economy Air',
      };
  IconData get icon => switch (this) {
        OutstationMode.train3Tier => Icons.train_rounded,
        OutstationMode.train2Tier => Icons.train_rounded,
        OutstationMode.acBus => Icons.directions_bus_rounded,
        OutstationMode.economyAir => Icons.flight_rounded,
      };
  String get apiValue => switch (this) {
        OutstationMode.train3Tier => '3_tier_ac_train',
        OutstationMode.train2Tier => '2_tier_ac_train',
        OutstationMode.acBus => 'ac_bus',
        OutstationMode.economyAir => 'economy_air',
      };
}

enum CityClassification { metro, nonMetro }

extension CityClassificationExt on CityClassification {
  String get label => this == CityClassification.metro ? 'Metro' : 'Non-Metro';
  String get apiValue => this == CityClassification.metro ? 'metro' : 'non_metro';
  Color get color => this == CityClassification.metro ? _kPurple : _kSubText;
}

class _LodgingEntry {
  final DateTime nightDate;
  final TextEditingController amountCtrl;
  final TextEditingController gstCtrl;
  _Photo? billFile;

  _LodgingEntry(this.nightDate)
      : amountCtrl = TextEditingController(),
        gstCtrl = TextEditingController();

  void dispose() {
    amountCtrl.dispose();
    gstCtrl.dispose();
  }

  double get amount => double.tryParse(amountCtrl.text) ?? 0;
}

// ── Screen ────────────────────────────────────────────────────────────────────

class OutstationExpenseFormScreen extends StatefulWidget {
  final EntitlementModel entitlement;

  const OutstationExpenseFormScreen({
    super.key,
    required this.entitlement,
  });

  @override
  State<OutstationExpenseFormScreen> createState() => _OutstationExpenseFormScreenState();
}

class _OutstationExpenseFormScreenState extends State<OutstationExpenseFormScreen> {
  // ── Step ──────────────────────────────────────────────────────────────────
  int _step = 0;

  // ── Step 1 state ──────────────────────────────────────────────────────────
  DateTime? _startDate;
  DateTime? _endDate;
  CityModel? _destCity;
  CityClassification _cityClass = CityClassification.nonMetro;
  OutstationMode _travelMode = OutstationMode.train3Tier;
  _Photo? _travelTicket;
  bool _airConfirmed = false;

  List<CityModel> _allCities = [];
  bool _citiesLoading = false;

  // ── Step 2 state ──────────────────────────────────────────────────────────
  bool _useFlatRate = false;
  bool _flatRateAvailable = true;
  String? _flatRateDisabledReason;
  List<_LodgingEntry> _lodgingEntries = [];
  final _boardingCtrl = TextEditingController();
  final _transitCtrl = TextEditingController();
  final _laundryCtrl = TextEditingController();
  final List<_Photo> _boardingBills = [];

  // ── Step 3 state ──────────────────────────────────────────────────────────
  final _remarksCtrl = TextEditingController();
  bool _submitting = false;
  String? _submitError;

  // ── Form keys ─────────────────────────────────────────────────────────────
  final _formKey1 = GlobalKey<FormState>();
  final _formKey2 = GlobalKey<FormState>();
  final _formKey3 = GlobalKey<FormState>();

  final _picker = ImagePicker();

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  @override
  void dispose() {
    for (final e in _lodgingEntries) {
      e.dispose();
    }
    _boardingCtrl.dispose();
    _transitCtrl.dispose();
    _laundryCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  // ── Computed ──────────────────────────────────────────────────────────────

  int get _nights => (_startDate != null && _endDate != null && _endDate!.isAfter(_startDate!))
      ? _endDate!.difference(_startDate!).inDays
      : 0;

  double get _lodgingLimit => _cityClass == CityClassification.metro
      ? (widget.entitlement.lodgingLimitMetro ?? 0)
      : (widget.entitlement.lodgingLimitNonMetro ?? 0);

  double get _boardingTotalLimit => widget.entitlement.boardingLimit * _nights;

  double get _transitCap => _lodgingLimit * 0.20;

  double get _flatRateTotal => (widget.entitlement.flatRateAmount ?? 0) * _nights;

  double get _totalLodging => _lodgingEntries.fold(0.0, (s, e) => s + e.amount);

  double get _boardingAmount => double.tryParse(_boardingCtrl.text) ?? 0;
  double get _transitAmount => double.tryParse(_transitCtrl.text) ?? 0;
  double get _laundryAmount => double.tryParse(_laundryCtrl.text) ?? 0;

  double get _grandTotal =>
      _useFlatRate ? _flatRateTotal : _totalLodging + _boardingAmount + _transitAmount + _laundryAmount;

  bool get _hasSundayInRange {
    if (_startDate == null || _endDate == null) return false;
    for (var d = _startDate!; !d.isAfter(_endDate!); d = d.add(const Duration(days: 1))) {
      if (d.weekday == DateTime.sunday) return true;
    }
    return false;
  }

  List<DateTime> get _sundaysInRange {
    final result = <DateTime>[];
    if (_startDate == null || _endDate == null) return result;
    for (var d = _startDate!; !d.isAfter(_endDate!); d = d.add(const Duration(days: 1))) {
      if (d.weekday == DateTime.sunday) result.add(d);
    }
    return result;
  }

  // ── City loading ──────────────────────────────────────────────────────────

  Future<void> _loadCities() async {
    setState(() => _citiesLoading = true);
    final res = await ApiService.getAllCities();
    if (!mounted) return;
    final rawList = (res['data'] as List?) ?? (res['cities'] as List?) ?? [];
    setState(() {
      _allCities = rawList.map((e) => CityModel.fromJson(e as Map<String, dynamic>)).toList();
      _citiesLoading = false;
    });
  }

  // ── Date range ────────────────────────────────────────────────────────────

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year, now.month - 3),
      lastDate: now,
      initialDateRange:
          (_startDate != null && _endDate != null) ? DateTimeRange(start: _startDate!, end: _endDate!) : null,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: _kPrimary),
        ),
        child: child!,
      ),
    );
    if (range == null || !mounted) return;
    setState(() {
      _startDate = range.start;
      _endDate = range.end;
      _rebuildLodgingEntries();
    });
    _checkFlatRate();
  }

  void _rebuildLodgingEntries() {
    for (final e in _lodgingEntries) {
      e.dispose();
    }
    _lodgingEntries = [];
    if (_startDate == null || _endDate == null || _nights <= 0) return;
    for (var i = 0; i < _nights; i++) {
      _lodgingEntries.add(_LodgingEntry(_startDate!.add(Duration(days: i))));
    }
  }

  Future<void> _checkFlatRate() async {
    if (_startDate == null) return;
    final month = _fmtMonth.format(_startDate!);
    final res = await ApiService.getExpensesFlatRateUsed(month);
    if (!mounted) return;
    final used = res['used'] == true;
    setState(() {
      _flatRateAvailable = !used;
      _flatRateDisabledReason = used ? 'Flat rate already used this month (${res['claim_date'] ?? ''})' : null;
      if (used) _useFlatRate = false;
    });
  }

  // ── City picker ───────────────────────────────────────────────────────────

  Future<void> _pickCity() async {
    final picked = await showDialog<CityModel>(
      context: context,
      builder: (_) => _CitySearchDialog(
        cities: _allCities,
        selectedClassification: _cityClass,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _destCity = picked;
      _cityClass =
          (picked.classification?.toLowerCase() == 'metro') ? CityClassification.metro : CityClassification.nonMetro;
    });
  }

  // ── Image picker ──────────────────────────────────────────────────────────

  Future<_Photo?> _pickPhoto() async {
    final xfile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (xfile == null) return null;
    final bytes = await xfile.readAsBytes();
    return _Photo(bytes: bytes, fileName: xfile.name);
  }

  Future<void> _pickTravelTicket() async {
    final p = await _pickPhoto();
    if (p != null && mounted) setState(() => _travelTicket = p);
  }

  Future<void> _pickLodgingBill(int idx) async {
    final p = await _pickPhoto();
    if (p != null && mounted) {
      setState(() => _lodgingEntries[idx].billFile = p);
    }
  }

  Future<void> _addBoardingBill() async {
    final p = await _pickPhoto();
    if (p != null && mounted) setState(() => _boardingBills.add(p));
  }

  // ── Step navigation ───────────────────────────────────────────────────────

  Future<void> _nextStep() async {
    if (_step == 0) {
      if (!(_formKey1.currentState?.validate() ?? false)) return;
      if (_startDate == null || _endDate == null) {
        _showSnack('Please select travel dates');
        return;
      }
      if (_destCity == null) {
        _showSnack('Please select a destination city');
        return;
      }
      if (_travelTicket == null) {
        _showSnack('Please attach your travel ticket');
        return;
      }
      if (_travelMode == OutstationMode.economyAir && !_airConfirmed) {
        _showSnack('Please confirm the air travel request status');
        return;
      }
      setState(() => _step = 1);
    } else if (_step == 1) {
      if (!_useFlatRate) {
        if (!(_formKey2.currentState?.validate() ?? false)) return;
        for (var i = 0; i < _lodgingEntries.length; i++) {
          if (_lodgingEntries[i].billFile == null) {
            _showSnack('Please attach hotel bill for night ${i + 1}');
            return;
          }
        }
      }
      if (_hasSundayInRange) {
        final approved = await _showSundayApprovalSheet();
        if (!approved) return;
      }
      setState(() => _step = 2);
    }
  }

  void _prevStep() {
    if (_step > 0) setState(() => _step--);
  }

  // ── Sunday approval sheet ─────────────────────────────────────────────────

  Future<bool> _showSundayApprovalSheet() async {
    return await showModalBottomSheet<bool>(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (_) => _SundayApprovalSheet(sundays: _sundaysInRange),
        ) ??
        false;
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!(_formKey3.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      // 1 — Upload travel ticket
      String? ticketUrl;
      if (_travelTicket != null) {
        final r = await ApiService.uploadTeFile(_travelTicket!.bytes, _travelTicket!.fileName);
        ticketUrl = r['url']?.toString();
      }

      // 2 — Upload per-night lodging bills
      final lodgingPayload = <Map<String, dynamic>>[];
      for (final entry in _lodgingEntries) {
        String? billUrl;
        if (entry.billFile != null) {
          final r = await ApiService.uploadTeFile(entry.billFile!.bytes, entry.billFile!.fileName);
          billUrl = r['url']?.toString();
        }
        lodgingPayload.add({
          'night_date': _fmtIso.format(entry.nightDate),
          'amount': entry.amount,
          'bill_url': billUrl,
          'gst_number': entry.gstCtrl.text.trim(),
        });
      }

      // 3 — Upload boarding bills
      final boardingUrls = <String>[];
      for (final b in _boardingBills) {
        final r = await ApiService.uploadTeFile(b.bytes, b.fileName);
        final u = r['url']?.toString();
        if (u != null) boardingUrls.add(u);
      }

      // 4 — POST /expenses/submit
      final body = <String, dynamic>{
        'date': _fmtIso.format(_startDate!),
        'start_date': _fmtIso.format(_startDate!),
        'end_date': _fmtIso.format(_endDate!),
        'nights': _nights,
        'zone': ClaimZone.outstation.name,
        'destination_city': _destCity?.name,
        'city_id': _destCity?.id,
        'city_classification': _cityClass.apiValue,
        'travel_mode': _travelMode.apiValue,
        'travel_ticket_url': ticketUrl,
        'use_flat_rate': _useFlatRate,
        if (_useFlatRate) 'flat_rate_amount': _flatRateTotal,
        if (!_useFlatRate) ...{
          'lodging_entries': lodgingPayload,
          'boarding_amount': _boardingAmount,
          'boarding_bill_urls': boardingUrls,
          'transit_allowance': _transitAmount,
          if (_nights > 3) 'laundry_amount': _laundryAmount,
        },
        'total_amount': _grandTotal,
        'remarks': _remarksCtrl.text.trim(),
      };

      final res = await ApiService.submitExpense(body);
      if (!mounted) return;

      if (res['success'] == true) {
        _showSuccessSheet();
      } else if ((res['status'] as int?) == 409 || (res['error']?.toString().contains('already have') ?? false)) {
        setState(() => _submitError = 'An expense for this trip period already exists.');
      } else if ((res['status'] as int?) == 423 || (res['error']?.toString().contains('deadline') ?? false)) {
        setState(() => _submitError = 'Expense window for this month is closed (after the 5th).');
      } else {
        setState(() => _submitError = res['error']?.toString() ?? 'Submission failed. Try again.');
      }
    } catch (e) {
      if (mounted) setState(() => _submitError = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showSuccessSheet() {
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SuccessSheet(totalAmount: _grandTotal),
    ).then((_) {
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    });
  }

  void _showSnack(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Outstation Allowance',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
            Text('Step ${_step + 1} of 3', style: const TextStyle(fontSize: 12, color: _kSubText)),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _kText),
          onPressed: _step > 0 ? _prevStep : () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          _StepDots(currentStep: _step),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _buildStepBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBody() {
    return switch (_step) {
      0 => _step1(key: const ValueKey(0)),
      1 => _step2(key: const ValueKey(1)),
      _ => _step3(key: const ValueKey(2)),
    };
  }

  // ── Step 1 ────────────────────────────────────────────────────────────────

  Widget _step1({Key? key}) {
    return SingleChildScrollView(
      key: key,
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SectionLabel('Travel Dates'),
            _DateRangeTile(
              start: _startDate,
              end: _endDate,
              nights: _nights,
              onTap: _pickDateRange,
            ),
            const SizedBox(height: 16),
            const _SectionLabel('City Type'),
            _ClassificationToggle(
              value: _cityClass,
              onChange: (v) => setState(() {
                _cityClass = v;
                _destCity = null; // Reset city when type changes
              }),
            ),
            const SizedBox(height: 16),
            const _SectionLabel('Destination City'),
            _CityPickerTile(
              city: _destCity,
              classification: _cityClass,
              loading: _citiesLoading,
              onTap: _pickCity,
            ),
            const SizedBox(height: 16),
            const _SectionLabel('Mode of Travel'),
            DropdownButtonFormField<OutstationMode>(
              value: _travelMode,
              decoration: _inputDeco('Select travel mode'),
              items: OutstationMode.values
                  .map((m) => DropdownMenuItem(
                        value: m,
                        child: Row(children: [
                          Icon(m.icon, size: 18, color: _kPrimary),
                          const SizedBox(width: 8),
                          Text(m.label),
                        ]),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null)
                  setState(() {
                    _travelMode = v;
                    _airConfirmed = false;
                  });
              },
            ),
            const SizedBox(height: 16),
            if (_travelMode == OutstationMode.economyAir) ...[
              _AirTravelCard(
                confirmed: _airConfirmed,
                onConfirm: (v) => setState(() => _airConfirmed = v),
              ),
              const SizedBox(height: 16),
            ],
            const _SectionLabel('Travel Ticket'),
            _travelTicket != null
                ? _TicketPreviewTile(
                    photo: _travelTicket!,
                    onRemove: () => setState(() => _travelTicket = null),
                  )
                : _DashedPickerTile(
                    label: 'Attach ticket (photo or PDF)',
                    onTap: _pickTravelTicket,
                  ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _nextStep,
              style: _btnStyle(),
              child:
                  const Text('Next: Lodging & Boarding', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 2 ────────────────────────────────────────────────────────────────

  Widget _step2({Key? key}) {
    return SingleChildScrollView(
      key: key,
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Flat rate toggle
            Card(
              elevation: 0,
              color: _kSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(_kRadius),
                side: const BorderSide(color: _kBorder),
              ),
              child: SwitchListTile.adaptive(
                title:
                    const Text('Use flat rate instead', style: TextStyle(fontWeight: FontWeight.w600, color: _kText)),
                subtitle: Text(
                  _flatRateDisabledReason ??
                      'INR ${(widget.entitlement.flatRateAmount ?? 0).toStringAsFixed(0)}/day'
                          ' · Total: INR ${_flatRateTotal.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: _flatRateDisabledReason != null ? _kRed : _kSubText,
                  ),
                ),
                value: _useFlatRate,
                onChanged: _flatRateAvailable ? (v) => setState(() => _useFlatRate = v) : null,
                activeColor: _kGreen,
              ),
            ),
            const SizedBox(height: 16),

            if (_useFlatRate) ...[
              _FlatRateCard(
                perDay: widget.entitlement.flatRateAmount ?? 0,
                nights: _nights,
                total: _flatRateTotal,
              ),
            ] else ...[
              // Per-night lodging
              _SectionLabel(
                  'Lodging (per night) — limit: INR ${_lodgingLimit.toStringAsFixed(0)}/${_cityClass.label.toLowerCase()} night'),
              const SizedBox(height: 8),
              ...List.generate(
                _lodgingEntries.length,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _LodgingNightTile(
                    entry: _lodgingEntries[i],
                    nightNum: i + 1,
                    limit: _lodgingLimit,
                    onPickBill: () => _pickLodgingBill(i),
                    onRemoveBill: () => setState(() => _lodgingEntries[i].billFile = null),
                  ),
                ),
              ),
              if (_lodgingEntries.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _kBackground,
                    borderRadius: BorderRadius.circular(_kRadius),
                    border: Border.all(color: _kBorder),
                  ),
                  child: const Text(
                    'Select travel dates in Step 1 to see nightly lodging fields.',
                    style: TextStyle(color: _kSubText, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 16),

              // Boarding & Conveyance
              _SectionLabel('Boarding & Conveyance — limit: INR ${_boardingTotalLimit.toStringAsFixed(0)} total'),
              TextFormField(
                controller: _boardingCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                decoration: _inputDeco('Amount (INR)').copyWith(
                  helperText: 'INR ${widget.entitlement.boardingLimit.toStringAsFixed(0)}/day × $_nights nights',
                  helperStyle: const TextStyle(fontSize: 11, color: _kSubText, fontStyle: FontStyle.italic),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final amt = double.tryParse(v ?? '') ?? 0;
                  if (_boardingTotalLimit > 0 && amt > _boardingTotalLimit) {
                    return 'Exceeds limit INR ${_boardingTotalLimit.toStringAsFixed(0)}';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              if (_boardingBills.isEmpty)
                _DashedPickerTile(
                  label: 'Attach meals bills (optional)',
                  onTap: _addBoardingBill,
                  compact: true,
                )
              else
                _MultiBillRow(
                  photos: _boardingBills,
                  onAdd: _addBoardingBill,
                  onRemove: (i) => setState(() => _boardingBills.removeAt(i)),
                ),
              const SizedBox(height: 16),

              // Transit allowance
              const _SectionLabel('Transit Allowance (optional)'),
              TextFormField(
                controller: _transitCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                decoration: _inputDeco('Amount (INR)').copyWith(
                  helperText: 'Max: INR ${_transitCap.toStringAsFixed(0)} (20% of lodging limit)',
                  helperStyle: const TextStyle(fontSize: 11, color: _kSubText, fontStyle: FontStyle.italic),
                ),
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  final amt = double.tryParse(v) ?? 0;
                  if (_transitCap > 0 && amt > _transitCap) {
                    return 'Exceeds transit cap INR ${_transitCap.toStringAsFixed(0)}';
                  }
                  return null;
                },
              ),

              // Laundry — only for trips > 3 nights
              if (_nights > 3) ...[
                const SizedBox(height: 16),
                const _SectionLabel('Laundry (optional)'),
                TextFormField(
                  controller: _laundryCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                  decoration: _inputDeco('Amount (INR)').copyWith(
                    helperText: 'Applicable for trips longer than 3 nights',
                    helperStyle: const TextStyle(fontSize: 11, color: _kSubText, fontStyle: FontStyle.italic),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ],

            const SizedBox(height: 16),
            _TotalPreviewRow(total: _grandTotal),
            const SizedBox(height: 28),

            ElevatedButton(
              onPressed: _nextStep,
              style: _btnStyle(),
              child: const Text('Next: Review & Submit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 3 ────────────────────────────────────────────────────────────────

  Widget _step3({Key? key}) {
    return SingleChildScrollView(
      key: key,
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey3,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ReviewCard(
              startDate: _startDate!,
              endDate: _endDate!,
              nights: _nights,
              destCity: _destCity?.name ?? '-',
              cityClass: _cityClass,
              travelMode: _travelMode,
              useFlatRate: _useFlatRate,
              flatRateTotal: _flatRateTotal,
              entries: _lodgingEntries,
              lodgingLimit: _lodgingLimit,
              boarding: _boardingAmount,
              boardingLimit: _boardingTotalLimit,
              transit: _transitAmount,
              transitCap: _transitCap,
              laundry: _laundryAmount,
              grandTotal: _grandTotal,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _remarksCtrl,
              maxLines: 3,
              decoration: _inputDeco('Remarks (optional)'),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(_kRadius),
                  border: Border.all(color: _kRed.withOpacity(0.3)),
                ),
                child: Text(_submitError!, style: const TextStyle(color: _kRed, fontSize: 13)),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: _btnStyle(),
              child: _submitting
                  ? const SizedBox(
                      height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : const Text('Submit for Approval', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────

  ButtonStyle _btnStyle() => ElevatedButton.styleFrom(
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      );
}

// ── Input decoration ──────────────────────────────────────────────────────────

InputDecoration _inputDeco(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _kSubText, fontSize: 14),
      filled: true,
      fillColor: _kSurface,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_kRadius), borderSide: const BorderSide(color: _kBorder)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_kRadius), borderSide: const BorderSide(color: _kBorder)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_kRadius), borderSide: const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:
          OutlineInputBorder(borderRadius: BorderRadius.circular(_kRadius), borderSide: const BorderSide(color: _kRed)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_kRadius), borderSide: const BorderSide(color: _kRed, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );

// ── Step dots ─────────────────────────────────────────────────────────────────

class _StepDots extends StatelessWidget {
  final int currentStep;
  const _StepDots({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kSurface,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (i) {
          final isActive = i == currentStep;
          final isCompleted = i < currentStep;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: isCompleted
                  ? _kGreen
                  : isActive
                      ? _kPrimary
                      : _kBorder,
            ),
          );
        }),
      ),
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
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _kText)),
      );
}

// ── Date range tile ───────────────────────────────────────────────────────────

class _DateRangeTile extends StatelessWidget {
  final DateTime? start;
  final DateTime? end;
  final int nights;
  final VoidCallback onTap;
  const _DateRangeTile({
    required this.start,
    required this.end,
    required this.nights,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_kRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.date_range_rounded, color: _kPrimary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: start == null
                  ? const Text('Select travel dates', style: TextStyle(color: _kSubText))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_fmt.format(start!)} → ${_fmt.format(end!)}',
                          style: const TextStyle(fontWeight: FontWeight.w600, color: _kText),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$nights night${nights == 1 ? '' : 's'}',
                          style: const TextStyle(fontSize: 12, color: _kSubText),
                        ),
                      ],
                    ),
            ),
            const Icon(Icons.chevron_right, color: _kSubText),
          ],
        ),
      ),
    );
  }
}

// ── City picker tile ──────────────────────────────────────────────────────────

class _CityPickerTile extends StatelessWidget {
  final CityModel? city;
  final CityClassification classification;
  final bool loading;
  final VoidCallback onTap;
  const _CityPickerTile({
    required this.city,
    required this.classification,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(_kRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_city_rounded, color: _kPrimary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: loading
                  ? const Text('Loading cities…', style: TextStyle(color: _kSubText))
                  : city == null
                      ? const Text('Select destination city', style: TextStyle(color: _kSubText))
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(city!.name, style: const TextStyle(fontWeight: FontWeight.w600, color: _kText)),
                            if (city!.stateName != null)
                              Text(city!.stateName!, style: const TextStyle(fontSize: 12, color: _kSubText)),
                          ],
                        ),
            ),
            if (city != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: classification.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  classification.label,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: classification.color),
                ),
              ),
              const SizedBox(width: 4),
            ],
            const Icon(Icons.chevron_right, color: _kSubText),
          ],
        ),
      ),
    );
  }
}

// ── Classification toggle (Metro / Non-Metro) ─────────────────────────────────

class _ClassificationToggle extends StatelessWidget {
  final CityClassification value;
  final ValueChanged<CityClassification> onChange;
  const _ClassificationToggle({required this.value, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: CityClassification.values.map((c) {
        final selected = c == value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: c == CityClassification.metro ? 4 : 0),
            child: OutlinedButton(
              onPressed: () => onChange(c),
              style: OutlinedButton.styleFrom(
                backgroundColor: selected ? c.color.withOpacity(0.10) : null,
                foregroundColor: selected ? c.color : _kSubText,
                side: BorderSide(color: selected ? c.color : _kBorder),
                padding: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(c.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Air travel info card ──────────────────────────────────────────────────────

class _AirTravelCard extends StatelessWidget {
  final bool confirmed;
  final ValueChanged<bool> onConfirm;
  const _AirTravelCard({required this.confirmed, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kAmber.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.info_outline_rounded, color: _kAmber, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Air tickets must be booked through HO Admin.',
                style: TextStyle(fontWeight: FontWeight.w600, color: _kText, fontSize: 13),
              ),
            ),
          ]),
          const SizedBox(height: 4),
          const Text('Have you raised an air travel request?', style: TextStyle(fontSize: 13, color: _kText)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: confirmed ? null : () => onConfirm(true),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kGreen,
                  side: BorderSide(color: confirmed ? _kGreen : _kBorder),
                  backgroundColor: confirmed ? _kGreen.withOpacity(0.08) : null,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: confirmed
                    ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.check, size: 14),
                        SizedBox(width: 4),
                        Text('Confirmed'),
                      ])
                    : const Text('Yes, already raised'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: null, // Placeholder — HO Admin flow out of scope
                icon: const Icon(Icons.open_in_new, size: 14),
                label: const Text('Raise now'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _kPrimary,
                  side: const BorderSide(color: _kPrimary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ── Dashed picker tile ────────────────────────────────────────────────────────

class _DashedPickerTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool compact;
  const _DashedPickerTile({
    required this.label,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: compact ? 44 : 80,
        decoration: BoxDecoration(
          color: _kBackground,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_photo_alternate_outlined, color: _kPrimary, size: compact ? 16 : 22),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: _kPrimary, fontSize: compact ? 13 : 14, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Ticket preview tile ───────────────────────────────────────────────────────

class _TicketPreviewTile extends StatelessWidget {
  final _Photo photo;
  final VoidCallback onRemove;
  const _TicketPreviewTile({required this.photo, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kGreen.withOpacity(0.4)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.memory(photo.bytes, width: 56, height: 56, fit: BoxFit.cover),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(photo.fileName,
                maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: _kText)),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close, color: _kRed, size: 20),
          ),
        ],
      ),
    );
  }
}

// ── Flat rate card ────────────────────────────────────────────────────────────

class _FlatRateCard extends StatelessWidget {
  final double perDay;
  final int nights;
  final double total;
  const _FlatRateCard({required this.perDay, required this.nights, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kGreen.withOpacity(0.08),
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kGreen.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: _kGreen.withOpacity(0.15), shape: BoxShape.circle),
            child: const Icon(Icons.receipt_long_rounded, color: _kGreen, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INR ${perDay.toStringAsFixed(0)}/day × $nights nights',
                  style: const TextStyle(color: _kText, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  'INR ${total.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: _kGreen),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Lodging night tile ────────────────────────────────────────────────────────

class _LodgingNightTile extends StatelessWidget {
  final _LodgingEntry entry;
  final int nightNum;
  final double limit;
  final VoidCallback onPickBill;
  final VoidCallback onRemoveBill;

  const _LodgingNightTile({
    required this.entry,
    required this.nightNum,
    required this.limit,
    required this.onPickBill,
    required this.onRemoveBill,
  });

  static final _gstRe = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$');

  @override
  Widget build(BuildContext context) {
    final overLimit = limit > 0 && entry.amount > limit;
    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: overLimit ? _kRed.withOpacity(0.5) : _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: _kBackground,
              borderRadius: BorderRadius.vertical(top: Radius.circular(_kRadius)),
            ),
            child: Row(children: [
              const Icon(Icons.hotel_rounded, size: 14, color: _kSubText),
              const SizedBox(width: 6),
              Text(
                'Night $nightNum · ${_fmtShort.format(entry.nightDate)}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _kSubText),
              ),
            ]),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Amount
                TextFormField(
                  controller: entry.amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
                  decoration: _inputDeco('Lodging amount (INR)').copyWith(
                    helperText: 'Limit: INR ${limit.toStringAsFixed(0)}',
                    helperStyle:
                        TextStyle(fontSize: 11, color: overLimit ? _kRed : _kSubText, fontStyle: FontStyle.italic),
                    errorText: overLimit ? 'Exceeds limit of INR ${limit.toStringAsFixed(0)}' : null,
                  ),
                ),
                const SizedBox(height: 8),

                // GST number
                TextFormField(
                  controller: entry.gstCtrl,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 15,
                  decoration: _inputDeco('GST number (optional)').copyWith(
                    counterText: '',
                    hintText: '22AAAAA0000A1Z5',
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return null;
                    return _gstRe.hasMatch(v) ? null : 'Invalid GST number (15-char format)';
                  },
                ),
                const SizedBox(height: 8),

                // Bill
                entry.billFile == null
                    ? _DashedPickerTile(
                        label: 'Attach hotel bill',
                        onTap: onPickBill,
                        compact: true,
                      )
                    : _TicketPreviewTile(
                        photo: entry.billFile!,
                        onRemove: onRemoveBill,
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Multi-bill row (boarding bills) ───────────────────────────────────────────

class _MultiBillRow extends StatelessWidget {
  final List<_Photo> photos;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  const _MultiBillRow({
    required this.photos,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ...photos.asMap().entries.map((e) => Stack(
                children: [
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 72,
                    height: 72,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(e.value.bytes, fit: BoxFit.cover),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => onRemove(e.key),
                      child: Container(
                        decoration: const BoxDecoration(color: _kRed, shape: BoxShape.circle),
                        child: const Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              )),
          GestureDetector(
            onTap: onAdd,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _kBackground,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kBorder),
              ),
              child: const Icon(Icons.add, color: _kPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Total preview row ─────────────────────────────────────────────────────────

class _TotalPreviewRow extends StatelessWidget {
  final double total;
  const _TotalPreviewRow({required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _kPrimary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kPrimary.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Estimated Total', style: TextStyle(fontWeight: FontWeight.w600, color: _kText)),
          Text(
            'INR ${total.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kPrimary),
          ),
        ],
      ),
    );
  }
}

// ── Review card (Step 3) ──────────────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final int nights;
  final String destCity;
  final CityClassification cityClass;
  final OutstationMode travelMode;
  final bool useFlatRate;
  final double flatRateTotal;
  final List<_LodgingEntry> entries;
  final double lodgingLimit;
  final double boarding;
  final double boardingLimit;
  final double transit;
  final double transitCap;
  final double laundry;
  final double grandTotal;

  const _ReviewCard({
    required this.startDate,
    required this.endDate,
    required this.nights,
    required this.destCity,
    required this.cityClass,
    required this.travelMode,
    required this.useFlatRate,
    required this.flatRateTotal,
    required this.entries,
    required this.lodgingLimit,
    required this.boarding,
    required this.boardingLimit,
    required this.transit,
    required this.transitCap,
    required this.laundry,
    required this.grandTotal,
  });

  @override
  Widget build(BuildContext context) {
    final totalLodging = entries.fold<double>(0, (s, e) => s + e.amount);
    final anyOver = entries.any((e) => lodgingLimit > 0 && e.amount > lodgingLimit);

    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(0.06),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(_kRadius)),
            ),
            child: Row(children: [
              const Icon(Icons.summarize_rounded, color: _kPrimary, size: 18),
              const SizedBox(width: 8),
              const Text('Expense Summary', style: TextStyle(fontWeight: FontWeight.w700, color: _kText)),
              const Spacer(),
              Text(
                'INR ${grandTotal.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kPrimary),
              ),
            ]),
          ),
          _RR(
            label: 'Trip',
            value: '${_fmt.format(startDate)} – ${_fmtShort.format(endDate)}'
                ' ($nights nights)',
          ),
          _RR(label: 'Destination', value: '$destCity (${cityClass.label})'),
          _RR(label: 'Travel Mode', value: travelMode.label),
          const Divider(height: 1, color: _kBorder),
          if (useFlatRate)
            _RR(label: 'Flat Rate', value: 'INR ${flatRateTotal.toStringAsFixed(0)}', ok: true)
          else ...[
            _RR(
              label: 'Lodging',
              value: 'INR ${totalLodging.toStringAsFixed(0)}'
                  ' (limit INR ${lodgingLimit.toStringAsFixed(0)}/night)',
              ok: !anyOver,
              warn: anyOver,
            ),
            _RR(
              label: 'Boarding',
              value: 'INR ${boarding.toStringAsFixed(0)}'
                  ' (limit INR ${boardingLimit.toStringAsFixed(0)})',
              ok: boardingLimit == 0 || boarding <= boardingLimit,
              warn: boardingLimit > 0 && boarding > boardingLimit,
            ),
            if (transit > 0)
              _RR(
                label: 'Transit',
                value: 'INR ${transit.toStringAsFixed(0)}'
                    ' (cap INR ${transitCap.toStringAsFixed(0)})',
                ok: transitCap == 0 || transit <= transitCap,
                warn: transitCap > 0 && transit > transitCap,
              ),
            if (laundry > 0) _RR(label: 'Laundry', value: 'INR ${laundry.toStringAsFixed(0)}', ok: true),
          ],
        ],
      ),
    );
  }
}

class _RR extends StatelessWidget {
  final String label;
  final String value;
  final bool ok;
  final bool warn;
  const _RR({required this.label, required this.value, this.ok = false, this.warn = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(fontSize: 13, color: _kSubText)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _kText)),
          ),
          if (ok)
            const Icon(Icons.check_circle_rounded, color: _kGreen, size: 16)
          else if (warn)
            const Icon(Icons.warning_amber_rounded, color: _kAmber, size: 16),
        ],
      ),
    );
  }
}

// ── City search dialog ────────────────────────────────────────────────────────

class _CitySearchDialog extends StatefulWidget {
  final List<CityModel> cities;
  final CityClassification selectedClassification;
  const _CitySearchDialog({
    required this.cities,
    required this.selectedClassification,
  });

  @override
  State<_CitySearchDialog> createState() => _CitySearchDialogState();
}

class _CitySearchDialogState extends State<_CitySearchDialog> {
  final _searchCtrl = TextEditingController();
  late List<CityModel> _filtered;

  @override
  void initState() {
    super.initState();
    _applyFilters('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilters(String q) {
    final lower = q.toLowerCase();
    setState(() {
      _filtered = widget.cities.where((c) {
        // Filter by classification
        final isMetro = c.classification?.toLowerCase() == 'metro';
        final matchesClassification = (widget.selectedClassification == CityClassification.metro && isMetro) ||
            (widget.selectedClassification == CityClassification.nonMetro && !isMetro);

        // Filter by search text
        final matchesSearch =
            c.name.toLowerCase().contains(lower) || (c.stateName?.toLowerCase().contains(lower) ?? false);

        return matchesClassification && matchesSearch;
      }).toList();
    });
  }

  void _onSearch(String q) {
    _applyFilters(q);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select ${widget.selectedClassification.label} City',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search city…',
                      prefixIcon: const Icon(Icons.search, color: _kSubText),
                      filled: true,
                      fillColor: _kBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    onChanged: _onSearch,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.location_off, color: _kSubText, size: 36),
                          const SizedBox(height: 12),
                          Text(
                            'No ${widget.selectedClassification.label.toLowerCase()} cities found',
                            style: const TextStyle(color: _kSubText),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final city = _filtered[i];
                        final isMetro = city.classification?.toLowerCase() == 'metro';
                        return ListTile(
                          title: Text(city.name),
                          subtitle: city.stateName != null
                              ? Text(city.stateName!, style: const TextStyle(fontSize: 12))
                              : null,
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: (isMetro ? _kPurple : _kSubText).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isMetro ? 'Metro' : 'Non-Metro',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isMetro ? _kPurple : _kSubText,
                              ),
                            ),
                          ),
                          onTap: () => Navigator.of(context).pop(city),
                          dense: false,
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

// ── Sunday approval sheet ─────────────────────────────────────────────────────

class _SundayApprovalSheet extends StatefulWidget {
  final List<DateTime> sundays;
  const _SundayApprovalSheet({required this.sundays});

  @override
  State<_SundayApprovalSheet> createState() => _SundayApprovalSheetState();
}

class _SundayApprovalSheetState extends State<_SundayApprovalSheet> {
  final _reasonCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (_reasonCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please provide a reason');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    for (final sunday in widget.sundays) {
      final dateStr = _fmtIso.format(sunday);
      final res = await ApiService.requestSundayTravel(dateStr, _reasonCtrl.text.trim());
      if (res['success'] != true) {
        if (mounted) {
          setState(() {
            _loading = false;
            _error = res['error']?.toString() ?? 'Request failed';
          });
        }
        return;
      }
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: _kAmber.withOpacity(0.12), shape: BoxShape.circle),
              child: const Icon(Icons.wb_sunny_rounded, color: _kAmber),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sunday Travel in Trip', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(
                    '${widget.sundays.length} Sunday(s): '
                    '${widget.sundays.map((d) => _fmtShort.format(d)).join(', ')}',
                    style: const TextStyle(fontSize: 12, color: _kSubText),
                  ),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 14),
          const Text(
            'Sunday travel requires manager approval. Provide a reason:',
            style: TextStyle(color: _kText, fontSize: 13),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Reason for Sunday travel…',
              filled: true,
              fillColor: _kBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(_kRadius),
                borderSide: const BorderSide(color: _kBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(_kRadius),
                borderSide: const BorderSide(color: _kBorder),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(_error!, style: const TextStyle(color: _kRed, fontSize: 12)),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loading ? null : _request,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kAmber,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: _loading
                ? const SizedBox(
                    height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Request Sunday Approval', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel', style: TextStyle(color: _kSubText)),
          ),
        ],
      ),
    );
  }
}

// ── Success sheet ─────────────────────────────────────────────────────────────

class _SuccessSheet extends StatelessWidget {
  final double totalAmount;
  const _SuccessSheet({required this.totalAmount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: _kGreen.withOpacity(0.12), shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, color: _kGreen, size: 44),
          ),
          const SizedBox(height: 16),
          const Text('Expense Submitted!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            'INR ${totalAmount.toStringAsFixed(0)} sent for approval.',
            style: const TextStyle(color: _kSubText),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Back to Dashboard', style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
