// AirTravelRequestScreen — employee submits an air travel booking request.
// Includes urgency detection, city search, date constraints, and post-submit state.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/air_travel_model.dart';
import '../../models/reference_models.dart';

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

final _dateFmt = DateFormat('d MMM yyyy');

// ── Business purpose options ───────────────────────────────────────────────────

const _purposes = [
  ('blood_bank_visit', 'Blood Bank Visit'),
  ('regional_meeting', 'Regional Meeting'),
  ('training',         'Training'),
  ('conference',       'Conference'),
  ('other',            'Other'),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class AirTravelRequestScreen extends StatefulWidget {
  const AirTravelRequestScreen({super.key});

  @override
  State<AirTravelRequestScreen> createState() => _AirTravelRequestScreenState();
}

class _AirTravelRequestScreenState extends State<AirTravelRequestScreen> {
  final _formKey = GlobalKey<FormState>();

  // ── Form state ────────────────────────────────────────────────────────────
  List<CityModel> _allCities     = [];
  bool            _citiesLoading = false;
  CityModel?      _selectedCity;
  DateTime?       _travelDate;
  DateTime?       _returnDate;
  String?         _businessPurpose;
  final _detailsCtrl = TextEditingController();

  // ── Submission ────────────────────────────────────────────────────────────
  bool               _submitting = false;
  String?            _submitError;
  AirTravelRequest?  _submitted;

  @override
  void initState() {
    super.initState();
    _loadCities();
  }

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  // ── Computed ──────────────────────────────────────────────────────────────

  bool get _isUrgent =>
      _travelDate != null &&
      _travelDate!.difference(DateTime.now()).inDays < 15;

  int get _daysUntilTravel =>
      _travelDate != null
          ? _travelDate!.difference(DateTime.now()).inDays
          : 0;

  // ── City loading ──────────────────────────────────────────────────────────

  Future<void> _loadCities() async {
    setState(() => _citiesLoading = true);
    final res = await ApiService.getAllCities();
    if (!mounted) return;
    final rawList = (res['data'] as List?) ?? (res['cities'] as List?) ?? [];
    setState(() {
      _allCities    = rawList
          .map((e) => CityModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _citiesLoading = false;
    });
  }

  // ── Pickers ───────────────────────────────────────────────────────────────

  Future<void> _pickCity() async {
    final picked = await showDialog<CityModel>(
      context: context,
      builder: (_) => _CitySearchDialog(cities: _allCities),
    );
    if (picked != null && mounted) {
      setState(() { _selectedCity = picked; });
    }
  }

  Future<void> _pickTravelDate() async {
    final now   = DateTime.now();
    final first = DateTime(now.year, now.month, now.day + 1);
    final last  = DateTime(now.year + 2, 12, 31);
    final picked = await showDatePicker(
      context:   context,
      firstDate: first,
      lastDate:  last,
      initialDate: _travelDate ?? first,
      builder:   (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: _kPrimary)),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _travelDate = picked;
        // Reset return date if it's no longer valid
        if (_returnDate != null && !_returnDate!.isAfter(picked)) {
          _returnDate = null;
        }
      });
    }
  }

  Future<void> _pickReturnDate() async {
    final first = _travelDate != null
        ? _travelDate!.add(const Duration(days: 1))
        : DateTime.now().add(const Duration(days: 2));
    final last = DateTime(DateTime.now().year + 2, 12, 31);
    final picked = await showDatePicker(
      context:     context,
      firstDate:   first,
      lastDate:    last,
      initialDate: _returnDate ?? first,
      builder:     (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: _kPrimary)),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _returnDate = picked);
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_travelDate == null) { _showSnack('Select a travel date'); return; }
    if (_returnDate == null) { _showSnack('Select a return date');  return; }

    setState(() { _submitting = true; _submitError = null; });
    try {
      final body = <String, dynamic>{
        'destination_city_id': _selectedCity?.id,
        'travel_date':         _travelDate!.toIso8601String().substring(0, 10),
        'return_date':         _returnDate!.toIso8601String().substring(0, 10),
        'business_purpose':    _businessPurpose,
        'additional_details':  _detailsCtrl.text.trim().isEmpty
                                   ? null
                                   : _detailsCtrl.text.trim(),
        'is_urgent':           _isUrgent,
      };

      final res = await ApiService.submitAirTravelRequest(body);
      if (!mounted) return;

      if (res['success'] == true && res['data'] != null) {
        setState(() {
          _submitted = AirTravelRequest.fromJson(
              res['data'] as Map<String, dynamic>);
        });
      } else if (res['error']?.toString().contains('Manager designation') == true) {
        setState(() => _submitError =
            'Air travel requires Manager designation or above.');
      } else {
        setState(() => _submitError =
            res['error']?.toString() ?? 'Submission failed. Please try again.');
      }
    } catch (e) {
      if (mounted) setState(() => _submitError = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showSnack(String msg) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        title: const Text('Air Travel Request',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: _kText),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _submitted != null
            ? _SuccessState(
                key:    const ValueKey('success'),
                result: _submitted!,
              )
            : _FormState(
                key: const ValueKey('form'),
                child: _buildForm(),
              ),
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Info banner
          const _InfoBanner(),
          const SizedBox(height: 16),

          // Form card
          Container(
            decoration: BoxDecoration(
              color:        _kSurface,
              borderRadius: BorderRadius.circular(_kRadius),
              border:       Border.all(color: _kBorder),
              boxShadow: [
                BoxShadow(
                    color:  Colors.black.withOpacity(0.04),
                    blurRadius: 8, offset: const Offset(0, 2)),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Destination city
                  _FormSection(
                    label: 'Destination City',
                    child: _CityPickerTile(
                      city:    _selectedCity,
                      loading: _citiesLoading,
                      onTap:   _pickCity,
                    ),
                  ),
                  _kDivider,

                  // Travel date (onward)
                  _FormSection(
                    label: 'Travel Date (Onward)',
                    child: _DateTile(
                      date:        _travelDate,
                      hint:        'Select onward travel date',
                      onTap:       _pickTravelDate,
                      minDaysNote: 'Must be at least 1 day from today',
                    ),
                  ),
                  _kDivider,

                  // Return date
                  _FormSection(
                    label: 'Return Date',
                    child: _DateTile(
                      date:        _returnDate,
                      hint:        'Select return date',
                      onTap:       _pickReturnDate,
                      enabled:     _travelDate != null,
                      minDaysNote: _travelDate != null
                          ? 'Must be after ${_dateFmt.format(_travelDate!)}'
                          : 'Select travel date first',
                    ),
                  ),
                  _kDivider,

                  // Business purpose
                  _FormSection(
                    label: 'Business Purpose',
                    child: DropdownButtonFormField<String>(
                      value: _businessPurpose,
                      decoration: _inputDeco('Select purpose'),
                      items: _purposes
                          .map((p) => DropdownMenuItem(
                                value: p.$1,
                                child: Text(p.$2),
                              ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _businessPurpose = v),
                      validator: (v) =>
                          (v == null || v.isEmpty)
                              ? 'Please select a business purpose'
                              : null,
                    ),
                  ),
                  _kDivider,

                  // Additional details
                  _FormSection(
                    label: 'Additional Details (optional)',
                    child: TextFormField(
                      controller:  _detailsCtrl,
                      maxLines:    3,
                      maxLength:   500,
                      decoration:  _inputDeco(
                          'Describe the purpose in more detail…'),
                      onChanged:   (_) => setState(() {}),
                    ),
                  ),
                  _kDivider,

                  // Urgency chip (auto-computed)
                  if (_travelDate != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: _UrgencyChip(isUrgent: _isUrgent,
                          daysUntil: _daysUntilTravel),
                    ),
                ],
              ),
            ),
          ),

          if (_submitError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:        _kRed.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border:       Border.all(color: _kRed.withOpacity(0.3)),
              ),
              child: Text(_submitError!,
                  style: const TextStyle(color: _kRed, fontSize: 13)),
            ),
          ],

          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: _submitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: _submitting
                ? const SizedBox(
                    height: 20, width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5))
                : const Text('Submit Request',
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

// ── Wrapper widgets to satisfy AnimatedSwitcher key semantics ─────────────────

class _FormState extends StatelessWidget {
  final Widget child;
  const _FormState({super.key, required this.child});
  @override Widget build(BuildContext context) => child;
}

// ── Info banner ───────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  const _InfoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        _kPrimary.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border:       Border.all(color: _kPrimary.withOpacity(0.25)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: _kPrimary, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Air tickets must be booked by HO Admin. Submit your request '
              'at least 15 days before travel.',
              style: TextStyle(fontSize: 13, color: _kPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Form helpers ──────────────────────────────────────────────────────────────

const _kDivider = Divider(height: 1, color: _kBorder);

class _FormSection extends StatelessWidget {
  final String label;
  final Widget child;
  const _FormSection({required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _kSubText)),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );
}

InputDecoration _inputDeco(String hint) => InputDecoration(
      hintText:     hint,
      hintStyle:    const TextStyle(color: _kSubText, fontSize: 14),
      filled:        true,
      fillColor:     _kBackground,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kRed)),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );

// ── City picker tile ──────────────────────────────────────────────────────────

class _CityPickerTile extends StatelessWidget {
  final CityModel?   city;
  final bool         loading;
  final VoidCallback onTap;
  const _CityPickerTile({
    required this.city,
    required this.loading,
    required this.onTap,
  });

  static Color _classColor(String? cls) =>
      cls?.toLowerCase() == 'metro' ? const Color(0xFF8B5CF6) : _kSubText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap:        loading ? null : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color:        _kBackground,
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: _kBorder),
        ),
        child: Row(children: [
          const Icon(Icons.location_city_rounded, color: _kPrimary, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: loading
                ? const Text('Loading cities…',
                    style: TextStyle(color: _kSubText))
                : city == null
                    ? const Text('Select destination city',
                        style: TextStyle(color: _kSubText))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(city!.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, color: _kText)),
                          if (city!.stateName != null)
                            Text(city!.stateName!,
                                style: const TextStyle(
                                    fontSize: 12, color: _kSubText)),
                        ],
                      ),
          ),
          if (city?.classification != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color:        _classColor(city!.classification)
                    .withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                city!.classification!.toLowerCase() == 'metro'
                    ? 'Metro'
                    : 'Non-Metro',
                style: TextStyle(
                    fontSize:   10,
                    fontWeight: FontWeight.w600,
                    color:      _classColor(city!.classification)),
              ),
            ),
            const SizedBox(width: 4),
          ],
          const Icon(Icons.chevron_right, color: _kSubText),
        ]),
      ),
    );
  }
}

// ── Date tile ─────────────────────────────────────────────────────────────────

class _DateTile extends StatelessWidget {
  final DateTime?  date;
  final String     hint;
  final String?    minDaysNote;
  final bool       enabled;
  final VoidCallback onTap;
  const _DateTile({
    required this.date,
    required this.hint,
    required this.onTap,
    this.minDaysNote,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap:        enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color:        _kBackground,
            borderRadius: BorderRadius.circular(8),
            border:       Border.all(color: _kBorder),
          ),
          child: Row(children: [
            const Icon(Icons.calendar_today_rounded, color: _kPrimary, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date != null ? _dateFmt.format(date!) : hint,
                    style: TextStyle(
                        fontWeight: date != null
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: date != null ? _kText : _kSubText),
                  ),
                  if (minDaysNote != null && date == null)
                    Text(minDaysNote!,
                        style: const TextStyle(
                            fontSize: 11,
                            color: _kSubText,
                            fontStyle: FontStyle.italic)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _kSubText),
          ]),
        ),
      ),
    );
  }
}

// ── Urgency chip ──────────────────────────────────────────────────────────────

class _UrgencyChip extends StatelessWidget {
  final bool isUrgent;
  final int  daysUntil;
  const _UrgencyChip({required this.isUrgent, required this.daysUntil});

  @override
  Widget build(BuildContext context) {
    final color = isUrgent ? _kAmber : _kGreen;
    final icon  = isUrgent
        ? Icons.warning_amber_rounded
        : Icons.check_circle_rounded;
    final text  = isUrgent
        ? 'Urgent — COO approval required ($daysUntil days away)'
        : 'Normal request — submitted with $daysUntil days notice';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
        border:       Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color)),
        ),
      ]),
    );
  }
}

// ── Post-submit success state ─────────────────────────────────────────────────

class _SuccessState extends StatelessWidget {
  final AirTravelRequest result;
  const _SuccessState({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Success illustration
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFFEFF6FF), shape: BoxShape.circle),
            child: const Icon(Icons.flight_takeoff_rounded,
                color: _kPrimary, size: 48),
          ),
          const SizedBox(height: 20),
          const Text('Request Submitted!',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: _kText)),
          const SizedBox(height: 6),
          Text(
            result.requestNumber,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _kPrimary,
                letterSpacing: 0.5),
          ),
          const SizedBox(height: 24),

          // Status card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color:        _kSurface,
              borderRadius: BorderRadius.circular(_kRadius),
              border:       Border.all(color: _kBorder),
            ),
            child: Column(children: [
              const _StatusRow(
                icon:  Icons.schedule_rounded,
                color: _kPrimary,
                text:  'HO Admin will book your ticket within 96 hours',
              ),
              const SizedBox(height: 10),
              _StatusRow(
                icon:  Icons.place_rounded,
                color: _kSubText,
                text:  'Destination: ${result.destinationCity ?? "—"} '
                       '(${result.travelDateLabel} → ${result.returnDateLabel})',
              ),
              const SizedBox(height: 10),
              _StatusRow(
                icon:  Icons.work_outline_rounded,
                color: _kSubText,
                text:  result.purposeLabel,
              ),
              if (result.cooApprovalRequired) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:        _kAmber.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(8),
                    border:       Border.all(color: _kAmber.withOpacity(0.3)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.warning_amber_rounded, color: _kAmber, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'COO approval pending — you\'ll be notified once approved.',
                        style: TextStyle(
                            fontSize: 12,
                            color:    _kAmber,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ]),
                ),
              ],
            ]),
          ),

          const SizedBox(height: 32),

          ElevatedButton(
            onPressed: () =>
                Navigator.of(context).popUntil((r) => r.isFirst),
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              minimumSize:     const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Back to Dashboard',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   text;
  const _StatusRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 13, color: _kText)),
          ),
        ],
      );
}

// ── City search dialog ────────────────────────────────────────────────────────

class _CitySearchDialog extends StatefulWidget {
  final List<CityModel> cities;
  const _CitySearchDialog({required this.cities});

  @override
  State<_CitySearchDialog> createState() => _CitySearchDialogState();
}

class _CitySearchDialogState extends State<_CitySearchDialog> {
  final _searchCtrl = TextEditingController();
  late List<CityModel> _filtered;

  @override
  void initState() {
    super.initState();
    _filtered = widget.cities;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    final lower = q.toLowerCase();
    setState(() {
      _filtered = widget.cities
          .where((c) =>
              c.name.toLowerCase().contains(lower) ||
              (c.stateName?.toLowerCase().contains(lower) ?? false))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                autofocus:  true,
                decoration: InputDecoration(
                  hintText:   'Search city…',
                  prefixIcon: const Icon(Icons.search, color: _kSubText),
                  filled:      true,
                  fillColor:   _kBackground,
                  border:      OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide:   BorderSide.none,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                onChanged: _onSearch,
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: _filtered.isEmpty
                  ? const Center(
                      child: Text('No cities found',
                          style: TextStyle(color: _kSubText)))
                  : ListView.builder(
                      itemCount: _filtered.length,
                      itemBuilder: (_, i) {
                        final c = _filtered[i];
                        return ListTile(
                          title:    Text(c.name),
                          subtitle: c.stateName != null
                              ? Text(c.stateName!,
                                    style: const TextStyle(fontSize: 12))
                              : null,
                          trailing: c.classification != null
                              ? Text(
                                  c.classification!.toLowerCase() == 'metro'
                                      ? 'Metro'
                                      : 'Non-Metro',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: c.classification!.toLowerCase() ==
                                              'metro'
                                          ? const Color(0xFF8B5CF6)
                                          : _kSubText,
                                      fontWeight: FontWeight.w600),
                                )
                              : null,
                          onTap:  () => Navigator.of(context).pop(c),
                          dense:  true,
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
