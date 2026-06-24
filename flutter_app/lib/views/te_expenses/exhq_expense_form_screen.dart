// ExHQExpenseFormScreen — Ex-HQ zone expense claim.
// Travel mode selects which sub-sections appear (odometer vs. ticket).
// Optional overnight-stay flow triggers an approval request before submit.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/entitlement_model.dart';
import '../../models/te_claim_model.dart';
import 'te_expense_widgets.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface = Colors.white;
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kText = Color(0xFF111827);
const Color _kSubText = Color(0xFF6B7280);
const Color _kAmber = Color(0xFFF59E0B);
const Color _kGreen = Color(0xFF10B981);
const Color _kRed = Color(0xFFEF4444);
const double _kRadius = 8;

// ── Travel mode enum ──────────────────────────────────────────────────────────

enum TravelMode { personalVehicle, acBus, acTrain }

extension TravelModeLabel on TravelMode {
  String get label => switch (this) {
        TravelMode.personalVehicle => 'Personal Vehicle',
        TravelMode.acBus => 'AC Bus',
        TravelMode.acTrain => '3-Tier AC Train',
      };
  IconData get icon => switch (this) {
        TravelMode.personalVehicle => Icons.directions_car_rounded,
        TravelMode.acBus => Icons.directions_bus_rounded,
        TravelMode.acTrain => Icons.train_rounded,
      };
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class ExHQExpenseFormScreen extends StatefulWidget {
  final DateTime claimDate;
  final EntitlementModel entitlement;

  const ExHQExpenseFormScreen({
    super.key,
    required this.claimDate,
    required this.entitlement,
  });

  @override
  State<ExHQExpenseFormScreen> createState() => _ExHQExpenseFormScreenState();
}

class _ExHQExpenseFormScreenState extends State<ExHQExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // ── Form state ────────────────────────────────────────────────────────────
  TravelMode _travelMode = TravelMode.personalVehicle;

  // Personal vehicle
  final _startCtrl = TextEditingController();
  final _endCtrl = TextEditingController();
  _Photo? _startPhoto;
  _Photo? _endPhoto;

  // Ticket (bus / train)
  _Photo? _ticket;

  // Overnight
  bool _overnightStay = false;
  bool _overnightApprovalPending = false;
  int? _overnightApprovalId;
  final _overnightReasonCtrl = TextEditingController();

  // Misc
  final _remarksCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;
  String? _kmWarning;

  // ── Computed ──────────────────────────────────────────────────────────────
  int get _computedKm {
    final s = int.tryParse(_startCtrl.text.trim()) ?? 0;
    final e = int.tryParse(_endCtrl.text.trim()) ?? 0;
    return (e > s) ? (e - s) : 0;
  }

  double get _fuelRate => widget.entitlement.fuelRate ?? 6.0;

  double get _computedFuel => _computedKm * _fuelRate;

  @override
  void dispose() {
    _startCtrl.dispose();
    _endCtrl.dispose();
    _overnightReasonCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  // ── Image picker ──────────────────────────────────────────────────────────
  Future<_Photo?> _pickImage({bool camera = true}) async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1200,
    );
    if (xFile == null) return null;
    final bytes = await xFile.readAsBytes();
    return _Photo(
      bytes: bytes,
      fileName: xFile.name,
    );
  }

  void _recomputeKmWarning() {
    final km = _computedKm;
    if (km <= 0) {
      setState(() => _kmWarning = null);
      return;
    }
    if (km < 50 || km > 500) {
      setState(() => _kmWarning = 'Distance seems unusual ($km km). Please verify.');
    } else {
      setState(() => _kmWarning = null);
    }
  }

  // ── Overnight flow ────────────────────────────────────────────────────────
  Future<void> _onOvernightToggle(bool value) async {
    if (!value) {
      setState(() {
        _overnightStay = false;
        _overnightApprovalPending = false;
        _overnightApprovalId = null;
      });
      return;
    }
    setState(() {
      _overnightStay = true;
      _overnightApprovalPending = false;
    });
  }

  Future<bool> _requestOvernightApproval() async {
    final reason = _overnightReasonCtrl.text.trim();
    setState(() {
      _overnightApprovalPending = true;
      _error = null;
    });
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(widget.claimDate);
      final res = await ApiService.requestOvernightApproval(dateStr, reason);
      if (!mounted) return false;
      if (res['success'] == true) {
        final id = (res['data']?['request_id'] as num?)?.toInt();
        setState(() {
          _overnightApprovalId = id;
          _overnightApprovalPending = false;
        });
        return true;
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Overnight request failed';
          _overnightApprovalPending = false;
        });
        return false;
      }
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _error = 'Network error. Please try again.';
        _overnightApprovalPending = false;
      });
      return false;
    }
  }

  // ── Validate ──────────────────────────────────────────────────────────────
  bool _validate() {
    if (!(_formKey.currentState?.validate() ?? false)) return false;

    if (_travelMode == TravelMode.personalVehicle) {
      if (_startPhoto == null || _endPhoto == null) {
        setState(() => _error = 'Both odometer photos are required for personal vehicle.');
        return false;
      }
      final s = int.tryParse(_startCtrl.text.trim());
      final e = int.tryParse(_endCtrl.text.trim());
      if (s == null || e == null || e <= s) {
        setState(() => _error = 'End reading must be greater than start reading.');
        return false;
      }
    } else if (_ticket == null) {
      setState(() => _error = 'Transport ticket photo is required.');
      return false;
    }

    if (_overnightStay && _overnightReasonCtrl.text.trim().length < 10) {
      setState(() => _error = 'Overnight reason must be at least 10 characters.');
      return false;
    }

    return true;
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_validate()) return;

    setState(() => _submitting = true);

    try {
      // 1. Upload odometer photos or ticket
      String? startPhotoUrl;
      String? endPhotoUrl;
      String? ticketUrl;

      if (_travelMode == TravelMode.personalVehicle) {
        final [s, e] = await Future.wait([
          ApiService.uploadTeFile(_startPhoto!.bytes, _startPhoto!.fileName),
          ApiService.uploadTeFile(_endPhoto!.bytes, _endPhoto!.fileName),
        ]);
        if (!mounted) return;
        if (s['success'] != true || e['success'] != true) {
          setState(() {
            _error = 'Photo upload failed. Please try again.';
            _submitting = false;
          });
          return;
        }
        startPhotoUrl = s['url']?.toString();
        endPhotoUrl = e['url']?.toString();
      } else if (_ticket != null) {
        final t = await ApiService.uploadTeFile(_ticket!.bytes, _ticket!.fileName);
        if (!mounted) return;
        if (t['success'] != true) {
          setState(() {
            _error = 'Ticket upload failed. Please try again.';
            _submitting = false;
          });
          return;
        }
        ticketUrl = t['url']?.toString();
      }

      // 2. Overnight approval (if needed and not already done)
      if (_overnightStay && _overnightApprovalId == null) {
        final ok = await _requestOvernightApproval();
        if (!mounted) return;
        if (!ok) {
          setState(() => _submitting = false);
          return;
        }
      }

      // 3. Submit expense
      final dateStr = DateFormat('yyyy-MM-dd').format(widget.claimDate);
      final body = {
        'date': dateStr,
        'zone': 'ex_hq',
        'daily_allowance': widget.entitlement.dailyAllowance,
        'allowance_amount':
            widget.entitlement.dailyAllowance + (_travelMode == TravelMode.personalVehicle ? _computedFuel : 0),
        'travel_mode': _travelMode.name,
        'odometer_start': int.tryParse(_startCtrl.text.trim()),
        'odometer_end': int.tryParse(_endCtrl.text.trim()),
        'fuel_km': _travelMode == TravelMode.personalVehicle ? _computedKm : null,
        'fuel_amount': _travelMode == TravelMode.personalVehicle ? _computedFuel : null,
        'odometer_start_photo_url': startPhotoUrl,
        'odometer_end_photo_url': endPhotoUrl,
        'transport_ticket_url': ticketUrl,
        'overnight_stay': _overnightStay,
        'overnight_reason': _overnightReasonCtrl.text.trim(),
        'overnight_approval_requested': _overnightStay,
        'overnight_approval_id': _overnightApprovalId,
        'remarks': _remarksCtrl.text.trim(),
      };

      final res = await ApiService.submitExpense(body);
      if (!mounted) return;

      if (res['success'] == true) {
        _showSuccessSheet();
      } else {
        final msg = res['error']?.toString() ?? 'Submission failed';
        setState(() {
          _error = msg;
          _submitting = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() {
        _error = msg.contains('409')
            ? 'You already have an expense for this date.'
            : msg.contains('423')
                ? 'Submission deadline has passed. Contact COO for override.'
                : 'Network error. Please try again.';
        _submitting = false;
      });
    }
  }

  void _showSuccessSheet() {
    showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => _SuccessSheet(
        onDone: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final fmt = NumberFormat('#,##0.##', 'en_IN');
    final dayFmt = DateFormat('d MMM yyyy');

    final bool isVehicle = _travelMode == TravelMode.personalVehicle;
    final bool isTicket = !isVehicle;

    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _kText,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Ex HQ Allowance — ${dayFmt.format(widget.claimDate)}',
          style: tt.titleMedium?.copyWith(color: _kText, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Entitlement banner ─────────────────────────────────
                    _EntitlementBanner(
                      zone: ClaimZone.exHq,
                      dailyAllowance: widget.entitlement.dailyAllowance,
                      fuelRate: _fuelRate,
                      fmt: fmt,
                    ),
                    const SizedBox(height: 20),

                    // ── SECTION 1: Travel mode ─────────────────────────────
                    _SectionLabel(label: 'TRAVEL MODE', tt: tt),
                    const SizedBox(height: 10),
                    _TravelModeSelector(
                      selected: _travelMode,
                      onChanged: (m) => setState(() {
                        _travelMode = m;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),

                    // ── SECTION 2A: Odometer (personal vehicle) ────────────
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SizeTransition(sizeFactor: anim, child: child),
                      ),
                      child: isVehicle
                          ? _OdometerSection(
                              key: const ValueKey('odo'),
                              startCtrl: _startCtrl,
                              endCtrl: _endCtrl,
                              startPhoto: _startPhoto,
                              endPhoto: _endPhoto,
                              computedKm: _computedKm,
                              computedFuel: _computedFuel,
                              fuelRate: _fuelRate,
                              kmWarning: _kmWarning,
                              fmt: fmt,
                              tt: tt,
                              onPickStart: () async {
                                final p = await _pickImage();
                                if (p != null) setState(() => _startPhoto = p);
                              },
                              onPickEnd: () async {
                                final p = await _pickImage();
                                if (p != null) setState(() => _endPhoto = p);
                              },
                              onOdometerChanged: (_) => setState(() {
                                _recomputeKmWarning();
                              }),
                            )
                          : const SizedBox.shrink(key: ValueKey('no-odo')),
                    ),

                    // ── SECTION 2B: Ticket (bus / train) ──────────────────
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SizeTransition(sizeFactor: anim, child: child),
                      ),
                      child: isTicket
                          ? _TicketSection(
                              key: const ValueKey('ticket'),
                              ticket: _ticket,
                              tt: tt,
                              onPick: () async {
                                final p = await _pickImage(camera: false);
                                if (p != null) setState(() => _ticket = p);
                              },
                              onRemove: () => setState(() => _ticket = null),
                            )
                          : const SizedBox.shrink(key: ValueKey('no-ticket')),
                    ),

                    // ── SECTION 3: Overnight stay ──────────────────────────
                    _SectionLabel(label: 'OVERNIGHT STAY', tt: tt),
                    const SizedBox(height: 8),
                    _OvernightSection(
                      value: _overnightStay,
                      onChanged: _onOvernightToggle,
                      reasonCtrl: _overnightReasonCtrl,
                      approvalPending: _overnightApprovalPending,
                      approvalId: _overnightApprovalId,
                      tt: tt,
                    ),
                    const SizedBox(height: 20),

                    // ── SECTION 4: Remarks ─────────────────────────────────
                    _SectionLabel(label: 'REMARKS', tt: tt),
                    const SizedBox(height: 10),
                    _RemarksField(ctrl: _remarksCtrl),
                    const SizedBox(height: 20),

                    // ── Error banner ───────────────────────────────────────
                    if (_error != null) ...[
                      _ErrorBanner(message: _error!),
                      const SizedBox(height: 8),
                    ],

                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ),

          // ── Sticky submit bar ──────────────────────────────────────────
          _SubmitBar(
            submitting: _submitting,
            overnightStay: _overnightStay,
            approvalPending: _overnightApprovalPending,
            onSubmit: _submit,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Entitlement banner (amber-tinted)
// ─────────────────────────────────────────────────────────────────────────────

class _EntitlementBanner extends StatelessWidget {
  final ClaimZone zone;
  final double dailyAllowance;
  final double fuelRate;
  final NumberFormat fmt;

  const _EntitlementBanner({
    required this.zone,
    required this.dailyAllowance,
    required this.fuelRate,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kAmber.withOpacity(0.08),
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kAmber.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZoneBadge(zone: zone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INR ${fmt.format(dailyAllowance)} daily'
                  ' + Rs. ${fmt.format(fuelRate)}/km fuel',
                  style: tt.titleSmall?.copyWith(
                    color: _kText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Fuel reimbursed on odometer reading or ticket',
                  style: tt.bodySmall?.copyWith(color: _kSubText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Travel mode selector
// ─────────────────────────────────────────────────────────────────────────────

class _TravelModeSelector extends StatelessWidget {
  final TravelMode selected;
  final ValueChanged<TravelMode> onChanged;

  const _TravelModeSelector({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => SegmentedButton<TravelMode>(
        segments: TravelMode.values
            .map((m) => ButtonSegment<TravelMode>(
                  value: m,
                  label: Text(m.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  icon: Icon(m.icon, size: 16),
                ))
            .toList(),
        selected: {selected},
        onSelectionChanged: (s) => onChanged(s.first),
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return _kPrimary.withOpacity(0.10);
            }
            return _kSurface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return _kPrimary;
            return _kSubText;
          }),
          side: const WidgetStatePropertyAll(BorderSide(color: _kBorder)),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Odometer section
// ─────────────────────────────────────────────────────────────────────────────

class _OdometerSection extends StatelessWidget {
  final TextEditingController startCtrl;
  final TextEditingController endCtrl;
  final _Photo? startPhoto;
  final _Photo? endPhoto;
  final int computedKm;
  final double computedFuel;
  final double fuelRate;
  final String? kmWarning;
  final NumberFormat fmt;
  final TextTheme tt;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final ValueChanged<String> onOdometerChanged;

  const _OdometerSection({
    super.key,
    required this.startCtrl,
    required this.endCtrl,
    required this.startPhoto,
    required this.endPhoto,
    required this.computedKm,
    required this.computedFuel,
    required this.fuelRate,
    required this.kmWarning,
    required this.fmt,
    required this.tt,
    required this.onPickStart,
    required this.onPickEnd,
    required this.onOdometerChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel(label: 'ODOMETER DETAILS', tt: tt),
          const SizedBox(height: 12),

          // Start reading + photo
          _OdometerRow(
            label: 'Trip start odometer',
            ctrl: startCtrl,
            photo: startPhoto,
            onPick: onPickStart,
            onChanged: onOdometerChanged,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Required';
              if (int.tryParse(v.trim()) == null) return 'Numbers only';
              return null;
            },
          ),
          const SizedBox(height: 12),

          // End reading + photo
          _OdometerRow(
            label: 'Trip end odometer',
            ctrl: endCtrl,
            photo: endPhoto,
            onPick: onPickEnd,
            onChanged: onOdometerChanged,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Required';
              final e = int.tryParse(v.trim());
              if (e == null) return 'Numbers only';
              final s = int.tryParse(startCtrl.text.trim()) ?? 0;
              if (e <= s) return 'Must be > start reading';
              return null;
            },
          ),
          const SizedBox(height: 12),

          // Computed row
          if (computedKm > 0) ...[
            _ComputedFuelChip(
              km: computedKm,
              fuel: computedFuel,
              fuelRate: fuelRate,
              fmt: fmt,
            ),
            const SizedBox(height: 4),
          ],

          // Plausibility warning
          if (kmWarning != null) ...[
            _WarningTile(message: kmWarning!),
            const SizedBox(height: 4),
          ],

          const SizedBox(height: 8),
        ],
      );
}

class _OdometerRow extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final _Photo? photo;
  final VoidCallback onPick;
  final ValueChanged<String> onChanged;
  final FormFieldValidator<String>? validator;

  const _OdometerRow({
    required this.label,
    required this.ctrl,
    required this.photo,
    required this.onPick,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: tt.bodySmall?.copyWith(color: _kSubText, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: ctrl,
                onChanged: onChanged,
                validator: validator,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: InputDecoration(
                  hintText: '000000',
                  suffixText: 'km',
                  suffixStyle: const TextStyle(color: _kSubText, fontSize: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(_kRadius),
                    borderSide: const BorderSide(color: _kBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(_kRadius),
                    borderSide: const BorderSide(color: _kBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(_kRadius),
                    borderSide: const BorderSide(color: _kPrimary, width: 1.5),
                  ),
                  filled: true,
                  fillColor: _kSurface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kText),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _ImagePickerTile(photo: photo, onPick: onPick),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Computed fuel chip
// ─────────────────────────────────────────────────────────────────────────────

class _ComputedFuelChip extends StatelessWidget {
  final int km;
  final double fuel;
  final double fuelRate;
  final NumberFormat fmt;

  const _ComputedFuelChip({
    required this.km,
    required this.fuel,
    required this.fuelRate,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: _kGreen.withOpacity(0.08),
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kGreen.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.speed_rounded, size: 16, color: _kGreen),
            const SizedBox(width: 8),
            Text(
              'Distance: $km km',
              style: const TextStyle(fontSize: 13, color: _kGreen, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            const Icon(Icons.local_gas_station_rounded, size: 16, color: _kGreen),
            const SizedBox(width: 6),
            Text(
              'Fuel: INR ${fmt.format(fuel)}',
              style: const TextStyle(fontSize: 13, color: _kGreen, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Ticket section
// ─────────────────────────────────────────────────────────────────────────────

class _TicketSection extends StatelessWidget {
  final _Photo? ticket;
  final TextTheme tt;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _TicketSection({
    super.key,
    required this.ticket,
    required this.tt,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionLabel(label: 'TRANSPORT TICKET', tt: tt),
          const SizedBox(height: 10),
          ticket == null
              ? _DashedPickerTile(
                  label: 'Upload ticket (image)',
                  icon: Icons.confirmation_number_rounded,
                  onTap: onPick,
                )
              : _TicketPreviewTile(
                  photo: ticket!,
                  onRemove: onRemove,
                  tt: tt,
                ),
          const SizedBox(height: 20),
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Overnight section
// ─────────────────────────────────────────────────────────────────────────────

class _OvernightSection extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final TextEditingController reasonCtrl;
  final bool approvalPending;
  final int? approvalId;
  final TextTheme tt;

  const _OvernightSection({
    required this.value,
    required this.onChanged,
    required this.reasonCtrl,
    required this.approvalPending,
    required this.approvalId,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: _kSurface,
              borderRadius: BorderRadius.circular(_kRadius),
              border: Border.all(color: _kBorder),
            ),
            child: SwitchListTile.adaptive(
              value: value,
              onChanged: onChanged,
              activeColor: _kPrimary,
              title: const Text(
                'Overnight stay required?',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kText),
              ),
              subtitle: Text(
                'Toggle if you stayed overnight',
                style: tt.bodySmall?.copyWith(color: _kSubText),
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SizeTransition(sizeFactor: anim, child: child),
            ),
            child: value
                ? _OvernightDetails(
                    key: const ValueKey('overnight-on'),
                    reasonCtrl: reasonCtrl,
                    approvalPending: approvalPending,
                    approvalId: approvalId,
                    tt: tt,
                  )
                : const SizedBox.shrink(key: ValueKey('overnight-off')),
          ),
        ],
      );
}

class _OvernightDetails extends StatelessWidget {
  final TextEditingController reasonCtrl;
  final bool approvalPending;
  final int? approvalId;
  final TextTheme tt;

  const _OvernightDetails({
    super.key,
    required this.reasonCtrl,
    required this.approvalPending,
    required this.approvalId,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amber info card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _kAmber.withOpacity(0.08),
                borderRadius: BorderRadius.circular(_kRadius),
                border: Border.all(color: _kAmber.withOpacity(0.30)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, size: 16, color: _kAmber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Overnight stay needs prior manager approval. '
                      'Rate shifts to outstation lodging.',
                      style: tt.bodySmall?.copyWith(
                        color: _kAmber,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Approval status chip
            if (approvalId != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _kGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _kGreen.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 14, color: _kGreen),
                    const SizedBox(width: 6),
                    Text(
                      'Overnight request sent (#$approvalId)',
                      style: const TextStyle(fontSize: 12, color: _kGreen, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),

            if (approvalPending)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: _kPrimary),
                    ),
                    SizedBox(width: 8),
                    Text('Sending overnight request…', style: TextStyle(fontSize: 13, color: _kSubText)),
                  ],
                ),
              ),

            const SizedBox(height: 10),

            // Reason field
            Text('Reason for overnight stay',
                style: tt.bodySmall?.copyWith(color: _kSubText, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextFormField(
              controller: reasonCtrl,
              maxLines: 3,
              maxLength: 500,
              validator: (v) {
                if ((v?.trim().length ?? 0) < 10) {
                  return 'Minimum 10 characters required';
                }
                return null;
              },
              decoration: InputDecoration(
                hintText: 'Explain why an overnight stay was required…',
                hintStyle: const TextStyle(color: _kSubText, fontSize: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(_kRadius),
                  borderSide: const BorderSide(color: _kBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(_kRadius),
                  borderSide: const BorderSide(color: _kBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(_kRadius),
                  borderSide: const BorderSide(color: _kPrimary, width: 1.5),
                ),
                filled: true,
                fillColor: _kSurface,
                contentPadding: const EdgeInsets.all(12),
                isDense: true,
                counterStyle: const TextStyle(fontSize: 11, color: _kSubText),
              ),
              style: const TextStyle(fontSize: 14, color: _kText),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Image picker tile (80×80 dashed border or preview thumbnail)
// ─────────────────────────────────────────────────────────────────────────────

class _ImagePickerTile extends StatelessWidget {
  final _Photo? photo;
  final VoidCallback onPick;

  const _ImagePickerTile({required this.photo, required this.onPick});

  @override
  Widget build(BuildContext context) {
    if (photo == null) {
      return _DashedPickerTile(
        label: 'Photo',
        icon: Icons.camera_alt_rounded,
        onTap: onPick,
        size: 80,
      );
    }
    return GestureDetector(
      onTap: onPick,
      child: SizedBox(
        width: 80,
        height: 80,
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(_kRadius),
              child: Image.memory(
                photo!.bytes,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: _kPrimary,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(6),
                    bottomRight: Radius.circular(_kRadius),
                  ),
                ),
                child: const Icon(Icons.edit_rounded, size: 12, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedPickerTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _DashedPickerTile({
    required this.label,
    required this.icon,
    required this.onTap,
    this.size = 80,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: _kPrimary.withOpacity(0.04),
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(
            color: _kPrimary.withOpacity(0.35),
            width: 1,
            // Dash effect approximated — solid 1dp is acceptable for dashed
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: size > 120 ? 28 : 22, color: _kPrimary),
            const SizedBox(height: 4),
            Text(
              label,
              style: tt.bodySmall?.copyWith(
                color: _kPrimary,
                fontSize: size > 120 ? 12 : 10,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketPreviewTile extends StatelessWidget {
  final _Photo photo;
  final VoidCallback onRemove;
  final TextTheme tt;

  const _TicketPreviewTile({
    required this.photo,
    required this.onRemove,
    required this.tt,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(
                photo.bytes,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(photo.fileName,
                      style: tt.bodySmall?.copyWith(color: _kText, fontWeight: FontWeight.w600),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                    '${(photo.bytes.lengthInBytes / 1024).toStringAsFixed(1)} KB',
                    style: tt.bodySmall?.copyWith(color: _kSubText),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              color: _kRed,
              onPressed: onRemove,
              tooltip: 'Remove',
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Remarks field
// ─────────────────────────────────────────────────────────────────────────────

class _RemarksField extends StatelessWidget {
  final TextEditingController ctrl;
  const _RemarksField({required this.ctrl});

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: ctrl,
        maxLines: 3,
        maxLength: 500,
        decoration: InputDecoration(
          hintText: 'Add any notes for your manager (optional)',
          hintStyle: const TextStyle(color: _kSubText, fontSize: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(_kRadius),
            borderSide: const BorderSide(color: _kBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(_kRadius),
            borderSide: const BorderSide(color: _kBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(_kRadius),
            borderSide: const BorderSide(color: _kPrimary, width: 1.5),
          ),
          filled: true,
          fillColor: _kSurface,
          contentPadding: const EdgeInsets.all(12),
          isDense: true,
          counterStyle: const TextStyle(fontSize: 11, color: _kSubText),
        ),
        style: const TextStyle(fontSize: 14, color: _kText),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Warnings / errors
// ─────────────────────────────────────────────────────────────────────────────

class _WarningTile extends StatelessWidget {
  final String message;
  const _WarningTile({required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _kAmber.withOpacity(0.08),
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kAmber.withOpacity(0.30)),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, size: 16, color: _kAmber),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 12, color: _kAmber, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _kRed.withOpacity(0.06),
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kRed.withOpacity(0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded, size: 18, color: _kRed),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message, style: const TextStyle(fontSize: 13, color: _kRed, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Submit sticky bar
// ─────────────────────────────────────────────────────────────────────────────

class _SubmitBar extends StatelessWidget {
  final bool submitting;
  final bool overnightStay;
  final bool approvalPending;
  final VoidCallback onSubmit;

  const _SubmitBar({
    required this.submitting,
    required this.overnightStay,
    required this.approvalPending,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final label = overnightStay ? 'Submit & Request Overnight Approval' : 'Submit for Approval';

    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: _kSurface,
        border: Border(top: BorderSide(color: _kBorder)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _kPrimary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _kBorder,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          onPressed: (submitting || approvalPending) ? null : onSubmit,
          child: submitting || approvalPending
              ? const SizedBox(
                  width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(label),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Success sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SuccessSheet extends StatelessWidget {
  final VoidCallback onDone;
  const _SuccessSheet({required this.onDone});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: _kBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 28),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _kGreen.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_rounded, size: 40, color: _kGreen),
          ),
          const SizedBox(height: 20),
          Text('Expense submitted!', style: tt.titleLarge?.copyWith(color: _kText, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            'Your manager will be notified.\nYou can track status in My Expenses.',
            style: tt.bodyMedium?.copyWith(color: _kSubText, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              onPressed: onDone,
              child: const Text('Back to Dashboard'),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section label
// ─────────────────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final TextTheme tt;
  const _SectionLabel({required this.label, required this.tt});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: _kSubText,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, thickness: 0.5, color: _kBorder),
          const SizedBox(height: 4),
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Internal photo model
// ─────────────────────────────────────────────────────────────────────────────

class _Photo {
  final Uint8List bytes;
  final String fileName;
  const _Photo({required this.bytes, required this.fileName});
}
