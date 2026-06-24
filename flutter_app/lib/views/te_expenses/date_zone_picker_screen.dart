// DateZonePickerScreen — step 1 of new T&E claim.
// Inline CalendarDatePicker → auto zone detection via policy API
// → entitlement preview → Continue.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/network/api_service.dart';
import '../../core/services/policy_service.dart' show CityTypeParse;
import '../../models/entitlement_model.dart';
import '../../models/te_claim_model.dart';
import '../../services/policy_cache_service.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface = Colors.white;
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kText = Color(0xFF111827);
const Color _kSubText = Color(0xFF6B7280);
const Color _kAmber = Color(0xFFF59E0B);
const Color _kPurple = Color(0xFF8B5CF6);
const Color _kGreen = Color(0xFF10B981);
const Color _kRed = Color(0xFFEF4444);
const double _kRadius = 12;

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class DateZonePickerScreen extends StatefulWidget {
  const DateZonePickerScreen({super.key});

  @override
  State<DateZonePickerScreen> createState() => _DateZonePickerScreenState();
}

class _DateZonePickerScreenState extends State<DateZonePickerScreen> {
  // ── State ─────────────────────────────────────────────────────────────────

  DateTime? _selectedDate;
  bool _detecting = false;
  EntitlementModel? _entitlement;
  String? _detectionError;
  bool _sundayApproved = false;
  String? _selectedFieldAgent;
  String? _selectedCityType; // 'metro' or 'non-metro' (for Outstation only)
  List<String> _fieldAgents = [];
  bool _loadingAgents = false;

  bool get _isSunday => _selectedDate?.weekday == DateTime.sunday;

  @override
  void initState() {
    super.initState();
    _loadFieldAgents();
  }

  // ── Load field agents ─────────────────────────────────────────────────────

  Future<void> _loadFieldAgents() async {
    // TODO: Replace with actual API call to fetch field agents
    // For now, using mock data
    setState(() => _loadingAgents = true);
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() {
      _fieldAgents = [
        'Agent 1',
        'Agent 2',
        'Agent 3',
        'Agent 4',
        'Agent 5',
      ];
      _loadingAgents = false;
    });
  }

  bool get _canContinue =>
      _selectedDate != null &&
      _entitlement != null &&
      _selectedFieldAgent != null &&
      !_detecting &&
      (!_isSunday || _sundayApproved) &&
      (_entitlement!.zone != ClaimZone.outstation || _selectedCityType != null);

  // ── Date selection ────────────────────────────────────────────────────────

  void _onDateChanged(DateTime date) {
    setState(() {
      _selectedDate = date;
      _entitlement = null;
      _detectionError = null;
      _sundayApproved = false;
      _selectedFieldAgent = null;
      _selectedCityType = null;
    });
    _detectZone(date);
  }

  // ── Zone detection ────────────────────────────────────────────────────────

  Future<void> _detectZone(DateTime date) async {
    setState(() {
      _detecting = true;
      _detectionError = null;
    });
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final res = await ApiService.getDateEntitlement(dateStr);
      if (!mounted) return;
      if (res['success'] == true) {
        final model = EntitlementModel.fromJson(res['data'] as Map<String, dynamic>);
        setState(() {
          _entitlement = model;
          _detecting = false;
        });
        if (model.isSundayWarning && !_sundayApproved) {
          _showSundaySheet();
        }
        return;
      }
    } catch (_) {
      // fall through to offline path
    }

    // ── Offline fallback: derive entitlement from Hive-cached policy ────────
    if (!mounted) return;
    final cache = PolicyCacheService();
    if (cache.getActivePolicy() != null) {
      // Use HQ zone as default when no GPS is available for zone resolution.
      final cityType = CityTypeParse.parse(null); // defaults to tier2
      final model = cache.getEntitlement(
        ClaimZone.hq,
        '', // designation resolved from cached policy fallback
        cityType: cityType,
      );
      setState(() {
        _entitlement = model;
        _detectionError = 'Offline — showing cached entitlement';
        _detecting = false;
      });
    } else {
      setState(() {
        _detectionError = 'Network error — tap to retry';
        _detecting = false;
      });
    }
  }

  // ── Sunday bottom sheet ───────────────────────────────────────────────────

  void _showSundaySheet() {
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SundayApprovalSheet(
        date: _selectedDate!,
        onApproved: () {
          setState(() => _sundayApproved = true);
          Navigator.of(context).pop();
        },
        onCancel: () {
          setState(() {
            _selectedDate = null;
            _entitlement = null;
            _sundayApproved = false;
          });
          Navigator.of(context).pop();
        },
      ),
    );
  }

  // ── Continue ──────────────────────────────────────────────────────────────

  void _onContinue() {
    if (!_canContinue) return;
    final ent = _entitlement!;
    final date = _selectedDate!;
    final agent = _selectedFieldAgent!;
    final cityType = _selectedCityType;

    final extra = {
      'entitlement': ent,
      'claimDate': date,
      'fieldAgent': agent,
      if (cityType != null) 'cityType': cityType,
    };

    if (ent.zone == ClaimZone.hq) {
      context.goNamed('expenseHq', extra: extra);
    } else if (ent.zone == ClaimZone.exHq) {
      context.goNamed('expenseExhq', extra: extra);
    } else {
      context.goNamed('expenseOutstation', extra: extra);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final now = DateTime.now();
    final firstDate = DateTime(now.year - 1, now.month, 1);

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
          'New Expense',
          style: tt.titleMedium?.copyWith(color: _kText, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),

                  // ── Calendar ────────────────────────────────────────────
                  _SectionLabel(label: 'Select travel date', tt: tt),
                  const SizedBox(height: 10),
                  _CalendarCard(
                    selectedDate: _selectedDate,
                    firstDate: firstDate,
                    lastDate: now,
                    onChanged: _onDateChanged,
                  ),
                  const SizedBox(height: 16),

                  // ── Zone detection card ─────────────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SizeTransition(sizeFactor: anim, child: child),
                    ),
                    child: _selectedDate == null
                        ? const SizedBox.shrink(key: ValueKey('none'))
                        : _detecting
                            ? const _ZoneDetectingShimmer(key: ValueKey('shimmer'))
                            : _detectionError != null
                                ? _ZoneErrorCard(
                                    key: const ValueKey('error'),
                                    message: _detectionError!,
                                    onRetry: () => _detectZone(_selectedDate!),
                                  )
                                : _entitlement != null
                                    ? _ZoneRevealCard(
                                        key: const ValueKey('zone'),
                                        entitlement: _entitlement!,
                                        isSunday: _isSunday,
                                      )
                                    : const SizedBox.shrink(key: ValueKey('none2')),
                  ),

                  // ── Entitlement card ────────────────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SizeTransition(sizeFactor: anim, child: child),
                    ),
                    child: _entitlement != null && !_detecting
                        ? _EntitlementCard(
                            key: const ValueKey('entitlement'),
                            entitlement: _entitlement!,
                            onViewFull: () => _openPolicyPage(context),
                          )
                        : const SizedBox.shrink(key: ValueKey('no-ent')),
                  ),

                  // ── No tour plan warning ────────────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SizeTransition(sizeFactor: anim, child: child),
                    ),
                    child: (_entitlement != null && !_entitlement!.hasTourPlan && !_detecting)
                        ? const _NoTourPlanBanner(key: ValueKey('no-tp'))
                        : const SizedBox.shrink(key: ValueKey('tp-ok')),
                  ),

                  // ── Field Agent Selection ───────────────────────────────
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SizeTransition(sizeFactor: anim, child: child),
                    ),
                    child: _entitlement != null && !_detecting
                        ? Column(
                            key: const ValueKey('agent-selection'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 16),
                              _SectionLabel(label: 'Field Agent', tt: Theme.of(context).textTheme),
                              const SizedBox(height: 10),
                              DropdownButtonFormField<String>(
                                value: _selectedFieldAgent,
                                decoration: InputDecoration(
                                  hintText: 'Select field agent',
                                  filled: true,
                                  fillColor: _kSurface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(_kRadius),
                                    borderSide: const BorderSide(color: _kBorder),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(_kRadius),
                                    borderSide: const BorderSide(color: _kBorder),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                ),
                                isExpanded: true,
                                items: _fieldAgents
                                    .map((agent) => DropdownMenuItem(
                                          value: agent,
                                          child: Text(agent),
                                        ))
                                    .toList(),
                                onChanged: (value) {
                                  setState(() => _selectedFieldAgent = value);
                                },
                              ),

                              // ── Metro/Non-Metro Selection (Outstation only) ──
                              if (_entitlement!.zone == ClaimZone.outstation)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 16),
                                    _SectionLabel(label: 'City Type', tt: Theme.of(context).textTheme),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: RadioListTile<String>(
                                            title: const Text('Metro'),
                                            value: 'metro',
                                            groupValue: _selectedCityType,
                                            onChanged: (value) {
                                              setState(() => _selectedCityType = value);
                                            },
                                            contentPadding: EdgeInsets.zero,
                                            dense: true,
                                          ),
                                        ),
                                        Expanded(
                                          child: RadioListTile<String>(
                                            title: const Text('Non-Metro'),
                                            value: 'non_metro',
                                            groupValue: _selectedCityType,
                                            onChanged: (value) {
                                              setState(() => _selectedCityType = value);
                                            },
                                            contentPadding: EdgeInsets.zero,
                                            dense: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                            ],
                          )
                        : const SizedBox.shrink(key: ValueKey('no-agent')),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),

          // ── Continue button (pinned) ─────────────────────────────────────
          _ContinueBar(enabled: _canContinue, onTap: _onContinue),
        ],
      ),
    );
  }
}

// No-op helper — "View full entitlements" opens policy page via Navigator pop chain.
void _openPolicyPage(BuildContext context) {
  Navigator.of(context).popUntil((route) => route.isFirst);
}

// ─────────────────────────────────────────────────────────────────────────────
// Calendar card with Sunday highlighting
// ─────────────────────────────────────────────────────────────────────────────

class _CalendarCard extends StatelessWidget {
  final DateTime? selectedDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onChanged;

  const _CalendarCard({
    required this.selectedDate,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: _kPrimary,
                onPrimary: Colors.white,
                surface: _kSurface,
              ),
        ),
        child: CalendarDatePicker(
          initialDate: selectedDate ?? DateTime.now(),
          firstDate: firstDate,
          lastDate: lastDate,
          onDateChanged: onChanged,
          // Sunday cell decoration via dayBuilder is only available in
          // custom pickers; use a decorator overlay approach instead.
          selectableDayPredicate: (_) => true,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Zone detecting shimmer
// ─────────────────────────────────────────────────────────────────────────────

class _ZoneDetectingShimmer extends StatelessWidget {
  const _ZoneDetectingShimmer({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Shimmer.fromColors(
          baseColor: Colors.grey.shade200,
          highlightColor: Colors.grey.shade100,
          child: Container(
            height: 90,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_kRadius),
            ),
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Zone error card
// ─────────────────────────────────────────────────────────────────────────────

class _ZoneErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ZoneErrorCard({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _kRed.withOpacity(0.06),
            borderRadius: BorderRadius.circular(_kRadius),
            border: Border.all(color: _kRed.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline_rounded, size: 18, color: _kRed),
              const SizedBox(width: 10),
              Expanded(
                child: Text(message, style: const TextStyle(fontSize: 13, color: _kRed)),
              ),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(foregroundColor: _kRed, padding: EdgeInsets.zero),
                child: const Text('Retry', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Zone reveal card — large pill + distance + sunday warning
// ─────────────────────────────────────────────────────────────────────────────

class _ZoneRevealCard extends StatelessWidget {
  final EntitlementModel entitlement;
  final bool isSunday;

  const _ZoneRevealCard({
    super.key,
    required this.entitlement,
    required this.isSunday,
  });

  (Color accent, Color bg, IconData icon, String title) get _zoneStyle => switch (entitlement.zone) {
        ClaimZone.hq => (
            _kPrimary,
            _kPrimary.withOpacity(0.08),
            Icons.business_center_rounded,
            'HQ Zone',
          ),
        ClaimZone.exHq => (
            _kAmber,
            _kAmber.withOpacity(0.10),
            Icons.directions_car_rounded,
            'Ex HQ Zone1',
          ),
        ClaimZone.outstation => (
            _kPurple,
            _kPurple.withOpacity(0.08),
            Icons.flight_takeoff_rounded,
            'Outstation',
          ),
      };

  @override
  Widget build(BuildContext context) {
    final (accent, bg, icon, title) = _zoneStyle;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            decoration: BoxDecoration(
              color: _kSurface,
              borderRadius: BorderRadius.circular(_kRadius),
              border: Border.all(color: _kBorder),
            ),
            child: Column(
              children: [
                // ── Zone pill ──────────────────────────────────────────────
                Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: accent.withOpacity(0.30)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20, color: accent),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // ── Distance string ────────────────────────────────────────
                Text(
                  entitlement.distanceLabel,
                  style: tt.bodySmall?.copyWith(color: _kSubText),
                ),

                // ── Tour plan name ─────────────────────────────────────────
                if (entitlement.tourPlanName != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.map_outlined, size: 13, color: _kGreen),
                      const SizedBox(width: 4),
                      Text(
                        entitlement.tourPlanName!,
                        style: tt.bodySmall?.copyWith(
                          color: _kGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // ── Sunday warning ─────────────────────────────────────────────
          if (isSunday) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _kAmber.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _kAmber.withOpacity(0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 18, color: _kAmber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sunday travel requires prior approval '
                      '(Head PS + COO)',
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
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Entitlement preview card
// ─────────────────────────────────────────────────────────────────────────────

class _EntitlementCard extends StatelessWidget {
  final EntitlementModel entitlement;
  final VoidCallback onViewFull;

  const _EntitlementCard({
    super.key,
    required this.entitlement,
    required this.onViewFull,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final fmt = NumberFormat('#,##0.##', 'en_IN');
    final isOutstation = entitlement.zone == ClaimZone.outstation;
    final isExHq = entitlement.zone == ClaimZone.exHq;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
          // Left accent border
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Left accent strip
              Container(
                width: 3,
                decoration: const BoxDecoration(
                  color: _kPrimary,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(_kRadius),
                    bottomLeft: Radius.circular(_kRadius),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entitlement.designationName != null
                            ? 'Entitlements · ${entitlement.designationName}'
                            : 'Your Entitlements',
                        style: tt.titleSmall?.copyWith(
                          color: _kText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _EntRow(
                        label: 'Daily allowance',
                        value: 'INR ${fmt.format(entitlement.dailyAllowance)}',
                      ),
                      if (entitlement.boardingLimit > 0)
                        _EntRow(
                          label: 'Boarding (meals)',
                          value: 'INR ${fmt.format(entitlement.boardingLimit)}/day',
                        ),
                      if ((isExHq || isOutstation) && (entitlement.fuelRate ?? 0) > 0)
                        _EntRow(
                          label: 'Fuel rate',
                          value: 'Rs. ${fmt.format(entitlement.fuelRate!)}/km',
                        ),
                      if (isOutstation && (entitlement.lodgingLimitMetro ?? 0) > 0)
                        _EntRow(
                          label: 'Lodging — metro',
                          value: 'INR ${fmt.format(entitlement.lodgingLimitMetro!)}/night',
                        ),
                      if (isOutstation && (entitlement.lodgingLimitNonMetro ?? 0) > 0)
                        _EntRow(
                          label: 'Lodging — non-metro',
                          value: 'INR ${fmt.format(entitlement.lodgingLimitNonMetro!)}/night',
                        ),
                      if ((entitlement.flatRateAmount ?? 0) > 0)
                        _EntRow(
                          label: 'Trip cap',
                          value: 'INR ${fmt.format(entitlement.flatRateAmount!)}',
                        ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: onViewFull,
                        child: const Text(
                          'View full entitlements →',
                          style: TextStyle(
                            fontSize: 12,
                            color: _kPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntRow extends StatelessWidget {
  final String label;
  final String value;

  const _EntRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 13, color: _kSubText, fontWeight: FontWeight.w500)),
            ),
            Text(value, style: const TextStyle(fontSize: 13, color: _kText, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// No tour plan warning banner
// ─────────────────────────────────────────────────────────────────────────────

class _NoTourPlanBanner extends StatelessWidget {
  const _NoTourPlanBanner({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: _kAmber.withOpacity(0.07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _kAmber.withOpacity(0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, size: 16, color: _kAmber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No tour plan found for this date. '
                  'Expense may be rejected.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _kAmber,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                ),
              ),
            ],
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Continue pinned bar
// ─────────────────────────────────────────────────────────────────────────────

class _ContinueBar extends StatelessWidget {
  final bool enabled;
  final VoidCallback onTap;

  const _ContinueBar({required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
        decoration: const BoxDecoration(
          color: _kSurface,
          border: Border(top: BorderSide(color: _kBorder)),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: enabled ? _kPrimary : _kBorder,
              disabledBackgroundColor: _kBorder,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            onPressed: enabled ? onTap : null,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Continue'),
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Sunday Approval Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SundayApprovalSheet extends StatefulWidget {
  final DateTime date;
  final VoidCallback onApproved;
  final VoidCallback onCancel;

  const _SundayApprovalSheet({
    required this.date,
    required this.onApproved,
    required this.onCancel,
  });

  @override
  State<_SundayApprovalSheet> createState() => _SundayApprovalSheetState();
}

class _SundayApprovalSheetState extends State<_SundayApprovalSheet> {
  final _reasonCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _requestApproval() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(widget.date);
      final res = await ApiService.requestSundayTravel(dateStr, _reasonCtrl.text.trim());
      if (!mounted) return;
      if (res['success'] == true) {
        widget.onApproved();
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Request failed';
          _submitting = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Network error. Try again.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _kBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Header
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _kAmber.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.warning_amber_rounded, size: 20, color: _kAmber),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Sunday Travel Approval',
                  style: tt.titleMedium?.copyWith(color: _kText, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            'Sunday travel on '
            '${DateFormat('d MMMM yyyy').format(widget.date)} '
            'needs Head PS + COO approval before travel. '
            'A request will be sent to your approvers.',
            style: tt.bodySmall?.copyWith(color: _kSubText, height: 1.5),
          ),
          const SizedBox(height: 16),

          // Reason field
          TextField(
            controller: _reasonCtrl,
            maxLines: 3,
            maxLength: 300,
            decoration: InputDecoration(
              hintText: 'Reason for Sunday travel (optional)',
              hintStyle: const TextStyle(color: _kSubText, fontSize: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _kBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _kBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _kPrimary, width: 1.5),
              ),
              contentPadding: const EdgeInsets.all(12),
              isDense: true,
              counterStyle: const TextStyle(fontSize: 11, color: _kSubText),
            ),
            style: const TextStyle(fontSize: 13, color: _kText),
          ),

          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: const TextStyle(fontSize: 12, color: _kRed, fontWeight: FontWeight.w600)),
          ],

          const SizedBox(height: 20),

          // Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _submitting ? null : widget.onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kSubText,
                    side: const BorderSide(color: _kBorder),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _submitting ? null : _requestApproval,
                  style: FilledButton.styleFrom(
                    backgroundColor: _kPrimary,
                    disabledBackgroundColor: _kBorder,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ))
                      : const Text('Request Approval', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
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
  Widget build(BuildContext context) => Text(
        label,
        style: tt.titleSmall?.copyWith(color: _kText, fontWeight: FontWeight.w700),
      );
}
