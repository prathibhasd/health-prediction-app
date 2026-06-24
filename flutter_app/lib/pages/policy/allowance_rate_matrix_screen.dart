// lib/pages/policy/allowance_rate_matrix_screen.dart
//
// AllowanceRateMatrixScreen — Step 5 of 12 in the T&E Policy wizard.
// Standalone admin screen for configuring daily allowance rates per designation.
//
// Columns: Designation | HQ Daily Rate | Ex-HQ Daily Rate |
//          Fuel Rate/km | Fuel Claimable Zones | Odometer Proof
//
// API:
//   GET  /policy/templates/plasmagen/allowance-rates  → defaults matched by level
//   PATCH /policy/config/:id/draft { step:5, allowance_rules: [...] }
//
// Validation:
//   • hq_daily_rate > 0 (required)
//   • ex_hq_daily_rate > 0 (required)
//   • if fuel_rate_per_km > 0 → fuel_claimable_zones must be non-empty
//   • Warning (non-blocking): ex_hq < hq is unusual — shows tooltip
//
// Passes PolicyWizardData as constructor arg so the wizard's shared state is
// mutated in-place and the caller can navigate forward/back.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';
import 'policy_config_wizard_page.dart'
    show PolicyWizardData, AllowanceRow, DesignationRow;

// ─────────────────────────────────────────────────────────────────────────────
// Extended row model — richer than wizard's AllowanceRow
// ─────────────────────────────────────────────────────────────────────────────

class AllowanceMatrixRow {
  final String designationId;
  final String designationName;
  final int    levelNumber;

  // Editable
  String hqDailyRate;
  String exHqDailyRate;
  String fuelRatePerKm;
  List<String> fuelClaimableZones; // ['EX_HQ', 'OUTSTATION']
  bool   odometerProofRequired;

  // Defaults from template (shown as hints)
  final String? defaultHqRate;
  final String? defaultExHqRate;
  final String? defaultFuelRate;

  AllowanceMatrixRow({
    required this.designationId,
    required this.designationName,
    required this.levelNumber,
    this.hqDailyRate          = '',
    this.exHqDailyRate        = '',
    this.fuelRatePerKm        = '',
    this.fuelClaimableZones   = const [],
    this.odometerProofRequired = true,
    this.defaultHqRate,
    this.defaultExHqRate,
    this.defaultFuelRate,
  });

  /// Build from existing AllowanceRow (wizard draft).
  factory AllowanceMatrixRow.fromAllowanceRow(
    AllowanceRow r, {
    String? designationId,
    int levelNumber = 1,
  }) {
    final zones = <String>[];
    if (r.fuelZones.contains('EX_HQ') || r.fuelZones == 'Ex HQ' || r.fuelZones == 'Ex-HQ') {
      zones.add('EX_HQ');
    }
    if (r.fuelZones.contains('OUTSTATION') || r.fuelZones == 'Outstation') {
      zones.add('OUTSTATION');
    }
    if (r.fuelZones == 'Both' || r.fuelZones == 'All') {
      zones
        ..add('EX_HQ')
        ..add('OUTSTATION');
    }
    return AllowanceMatrixRow(
      designationId:         designationId ?? r.designation,
      designationName:       r.designation,
      levelNumber:           levelNumber,
      hqDailyRate:           r.hqRate,
      exHqDailyRate:         r.exHqRate,
      fuelRatePerKm:         r.fuelRatePerKm,
      fuelClaimableZones:    zones.toSet().toList(),
      odometerProofRequired: (double.tryParse(r.fuelRatePerKm) ?? 0) > 0,
    );
  }

  /// Build from API template JSON matched by level.
  factory AllowanceMatrixRow.fromTemplate(
    DesignationRow d,
    Map<String, dynamic>? template,
  ) {
    final hq   = (template?['hq_daily_rate']   ?? 0).toString();
    final exHq = (template?['ex_hq_daily_rate'] ?? 0).toString();
    final fuel = (template?['fuel_rate_per_km'] ?? 0).toString();
    return AllowanceMatrixRow(
      designationId:      d.name,
      designationName:    d.name,
      levelNumber:        int.tryParse(d.level) ?? 1,
      defaultHqRate:      hq,
      defaultExHqRate:    exHq,
      defaultFuelRate:    fuel,
    );
  }

  Map<String, dynamic> toJson() => {
    'designation_id':          designationId,
    'designation_name':        designationName,
    'level_number':            levelNumber,
    'hq_daily_rate':           double.tryParse(hqDailyRate)   ?? 0,
    'ex_hq_daily_rate':        double.tryParse(exHqDailyRate) ?? 0,
    'fuel_rate_per_km':        double.tryParse(fuelRatePerKm) ?? 0,
    'fuel_claimable_zones':    fuelClaimableZones,
    'odometer_proof_required': odometerProofRequired,
  };
}

// ─────────────────────────────────────────────────────────────────────────────
// Row-level validation result
// ─────────────────────────────────────────────────────────────────────────────

class _RowErrors {
  String? hqRate;
  String? exHqRate;
  String? fuelZones;
  bool    exHqWarning = false; // non-blocking

  bool get hasError => hqRate != null || exHqRate != null || fuelZones != null;
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class AllowanceRateMatrixScreen extends StatefulWidget {
  /// Shared wizard data — mutated in-place, nil-safe to drive standalone use.
  final PolicyWizardData? wizardData;

  const AllowanceRateMatrixScreen({super.key, this.wizardData});

  @override
  State<AllowanceRateMatrixScreen> createState() =>
      _AllowanceRateMatrixScreenState();
}

class _AllowanceRateMatrixScreenState
    extends State<AllowanceRateMatrixScreen> {
  // ── State ──────────────────────────────────────────────────────────────────
  bool _loading    = true;
  bool _saving     = false;
  bool _loadingDef = false;
  String? _error;
  String? _successMsg;
  int? _companyId;

  final List<AllowanceMatrixRow> _rows       = [];
  final Map<int, _RowErrors>     _rowErrors  = {};
  bool _submitted = false; // true after first "Save & Continue" attempt

  // Plasmagen defaults: level_number → template map
  final Map<int, Map<String, dynamic>> _defaults = {};

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs    = await SharedPreferences.getInstance();
    final userJson = prefs.getString('pg_user');
    if (userJson != null) {
      final user = jsonDecode(userJson) as Map<String, dynamic>;
      _companyId = (user['companyId'] ?? user['company_id']) as int?;
    }
    _buildRowsFromWizard();
    setState(() => _loading = false);
  }

  // ── Seed rows from wizard data or draft ───────────────────────────────────
  void _buildRowsFromWizard() {
    final wd = widget.wizardData;
    if (wd == null) return;

    if (wd.allowanceRows.isNotEmpty) {
      // Existing draft rows
      for (var i = 0; i < wd.allowanceRows.length; i++) {
        final ar = wd.allowanceRows[i];
        final level = i < wd.designations.length
            ? (int.tryParse(wd.designations[i].level) ?? i + 1)
            : i + 1;
        _rows.add(AllowanceMatrixRow.fromAllowanceRow(
          ar,
          designationId: ar.designation,
          levelNumber:   level,
        ));
      }
    } else if (wd.designations.isNotEmpty) {
      // No draft yet — seed from designations
      for (final d in wd.designations) {
        _rows.add(AllowanceMatrixRow(
          designationId:   d.name,
          designationName: d.name,
          levelNumber:     int.tryParse(d.level) ?? 1,
        ));
      }
    }
  }

  // ── Load Plasmagen defaults ───────────────────────────────────────────────
  Future<void> _loadDefaults() async {
    setState(() { _loadingDef = true; _error = null; });
    final res = await ApiService.get(UrlApi.policyAllowanceDefaults);
    if (!mounted) return;

    if (res['success'] == true) {
      final list = (res['data'] as List?) ?? [];
      _defaults.clear();
      for (final item in list) {
        final m     = item as Map<String, dynamic>;
        final level = (m['level_number'] ?? m['level'] ?? 0) as int;
        _defaults[level] = m;
      }
      _applyDefaults();
      setState(() { _loadingDef = false; _successMsg = 'Plasmagen defaults loaded — review and adjust.'; });
    } else {
      // Fallback: built-in defaults keyed by level
      _applyBuiltInDefaults();
      setState(() { _loadingDef = false; _successMsg = 'Using built-in Plasmagen defaults (server unavailable).'; });
    }
  }

  static const Map<int, Map<String, String>> _builtIn = {
    1: {'hq': '300',  'ex': '500',  'fuel': '5'},
    2: {'hq': '400',  'ex': '650',  'fuel': '5'},
    3: {'hq': '500',  'ex': '800',  'fuel': '6'},
    4: {'hq': '700',  'ex': '1100', 'fuel': '8'},
    5: {'hq': '1000', 'ex': '1500', 'fuel': '10'},
  };

  void _applyBuiltInDefaults() {
    for (final row in _rows) {
      final tpl = _builtIn[row.levelNumber] ?? _builtIn[1]!;
      if (row.hqDailyRate.isEmpty)  row.hqDailyRate  = tpl['hq']!;
      if (row.exHqDailyRate.isEmpty) row.exHqDailyRate = tpl['ex']!;
      if (row.fuelRatePerKm.isEmpty) {
        row.fuelRatePerKm         = tpl['fuel']!;
        row.fuelClaimableZones    = ['EX_HQ', 'OUTSTATION'];
        row.odometerProofRequired = true;
      }
    }
  }

  void _applyDefaults() {
    for (final row in _rows) {
      final tpl = _defaults[row.levelNumber];
      if (tpl == null) continue;
      if (row.hqDailyRate.isEmpty)   row.hqDailyRate   = (tpl['hq_daily_rate']   ?? '').toString();
      if (row.exHqDailyRate.isEmpty) row.exHqDailyRate  = (tpl['ex_hq_daily_rate'] ?? '').toString();
      if (row.fuelRatePerKm.isEmpty) {
        row.fuelRatePerKm = (tpl['fuel_rate_per_km'] ?? '').toString();
        final zones = (tpl['fuel_claimable_zones'] as List?)?.cast<String>() ?? [];
        if (zones.isNotEmpty) {
          row.fuelClaimableZones    = zones;
          row.odometerProofRequired = (double.tryParse(row.fuelRatePerKm) ?? 0) > 0;
        }
      }
    }
  }

  // ── Validation ─────────────────────────────────────────────────────────────
  bool _validateAll() {
    _rowErrors.clear();
    var ok = true;
    for (var i = 0; i < _rows.length; i++) {
      final r   = _rows[i];
      final err = _RowErrors();
      final hq   = double.tryParse(r.hqDailyRate)   ?? 0;
      final exHq = double.tryParse(r.exHqDailyRate) ?? 0;
      final fuel = double.tryParse(r.fuelRatePerKm) ?? 0;

      if (hq <= 0)               err.hqRate  = 'Required, must be > 0';
      if (hq > 10000)            err.hqRate  = 'Max ₹10,000';
      if (exHq <= 0)             err.exHqRate = 'Required, must be > 0';
      if (exHq > 10000)          err.exHqRate = 'Max ₹10,000';
      if (fuel > 50)             err.fuelZones = 'Fuel rate max ₹50/km';
      if (fuel > 0 && r.fuelClaimableZones.isEmpty) {
        err.fuelZones = 'Select at least one claimable zone';
      }
      if (exHq > 0 && hq > 0 && exHq < hq) err.exHqWarning = true;

      if (err.hasError) ok = false;
      _rowErrors[i] = err;
    }
    return ok;
  }

  // ── Save draft ─────────────────────────────────────────────────────────────
  Future<void> _saveAndContinue() async {
    setState(() => _submitted = true);
    if (!_validateAll()) {
      setState(() { _error = 'Please fix the errors highlighted below.'; });
      return;
    }
    if (_companyId == null) {
      setState(() { _error = 'Company not found — please reload.'; });
      return;
    }

    setState(() { _saving = true; _error = null; });

    // Write back into shared wizard data
    _syncBackToWizard();

    final res = await ApiService.patch(
      UrlApi.policyDraft(_companyId!),
      {
        'step':            5,
        'allowance_rules': _rows.map((r) => r.toJson()).toList(),
      },
    );
    if (!mounted) return;

    if (res['success'] == true) {
      setState(() { _saving = false; _successMsg = 'Step 5 saved.'; });
      // Navigate forward — wizard shell controls step 6
      context.goNamed('policyWizard');
    } else {
      // Highlight failing rows if server returns indices
      final failing = (res['failing_indices'] as List?)?.cast<int>() ?? [];
      for (final idx in failing) {
        _rowErrors[idx] ??= _RowErrors();
        _rowErrors[idx]!.hqRate = res['error']?.toString() ?? 'Server error';
      }
      setState(() { _saving = false; _error = res['error']?.toString() ?? 'Save failed'; });
    }
  }

  void _syncBackToWizard() {
    final wd = widget.wizardData;
    if (wd == null) return;
    wd.allowanceRows = _rows.map((r) => AllowanceRow(
      designation:   r.designationName,
      hqRate:        r.hqDailyRate,
      exHqRate:      r.exHqDailyRate,
      fuelRatePerKm: r.fuelRatePerKm,
      fuelZones:     r.fuelClaimableZones.join(','),
    )).toList();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.systemBackground,
        body: Center(child: CupertinoActivityIndicator()),
      );
    }

    // How many rows have errors
    final errCount = _submitted
        ? _rowErrors.values.where((e) => e.hasError).length
        : 0;
    final warnCount = _rowErrors.values.where((e) => e.exHqWarning).length;

    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Page header ─────────────────────────────────────────────────
            _PageHeader(
              onLoadDefaults:  _loadDefaults,
              loadingDefaults: _loadingDef,
            ),
            const SizedBox(height: 16),

            // ── Banners ─────────────────────────────────────────────────────
            if (_error != null)
              _StatusBanner(
                message:  _error!,
                isError:  true,
                onClose:  () => setState(() => _error = null),
              ),
            if (_successMsg != null)
              _StatusBanner(
                message:  _successMsg!,
                isError:  false,
                onClose:  () => setState(() => _successMsg = null),
              ),

            const SizedBox(height: 8),

            // ── Main table card ─────────────────────────────────────────────
            _TableCard(
              rows:       _rows,
              rowErrors:  _rowErrors,
              submitted:  _submitted,
              onRowChanged: (i) {
                if (_submitted) _validateAll();
                setState(() {});
              },
            ),

            const SizedBox(height: 16),

            // ── Validation summary card ─────────────────────────────────────
            if (_submitted && (errCount > 0 || warnCount > 0))
              _ValidationSummaryCard(
                rows:      _rows,
                rowErrors: _rowErrors,
              ),

            const SizedBox(height: 24),

            // ── Bottom navigation ───────────────────────────────────────────
            _BottomNav(
              saving:          _saving,
              onBack:          () => context.pop(),
              onSaveAndContinue: _saveAndContinue,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page header  (title chip + description + load-defaults button)
// ─────────────────────────────────────────────────────────────────────────────

class _PageHeader extends StatelessWidget {
  final VoidCallback onLoadDefaults;
  final bool         loadingDefaults;

  const _PageHeader({required this.onLoadDefaults, required this.loadingDefaults});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Allowance Rate Matrix',
                    style: AppTypography.title2.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 12),
                  const _StepChip(label: 'Step 5 of 12'),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Set daily flat allowance rates for each designation. Amounts are in INR.',
                style: AppTypography.subheadline,
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        OutlinedButton.icon(
          onPressed: loadingDefaults ? null : onLoadDefaults,
          icon: loadingDefaults
              ? const SizedBox(
                  width: 14, height: 14,
                  child: CupertinoActivityIndicator(),
                )
              : const Icon(CupertinoIcons.arrow_down_doc, size: 14),
          label: const Text('Load Plasmagen defaults'),
          style: OutlinedButton.styleFrom(
            foregroundColor:  AppColors.primary,
            side:             const BorderSide(color: AppColors.primary),
            padding:          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape:            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle:        const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  final String label;
  const _StepChip({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.primary.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.primary.withOpacity(0.25)),
    ),
    child: Text(
      label,
      style: AppTypography.caption.copyWith(
        color:      AppColors.primary,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Status banner (error / success)
// ─────────────────────────────────────────────────────────────────────────────

class _StatusBanner extends StatelessWidget {
  final String       message;
  final bool         isError;
  final VoidCallback onClose;

  const _StatusBanner({
    required this.message,
    required this.isError,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.danger : AppColors.success;
    return Container(
      margin:     const EdgeInsets.only(bottom: 12),
      padding:    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(8),
        border:       Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? CupertinoIcons.exclamationmark_circle : CupertinoIcons.checkmark_circle,
            size: 16, color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: AppTypography.footnote.copyWith(color: color)),
          ),
          GestureDetector(
            onTap: onClose,
            child: Icon(CupertinoIcons.xmark, size: 14, color: color),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main table card
// ─────────────────────────────────────────────────────────────────────────────

class _TableCard extends StatelessWidget {
  final List<AllowanceMatrixRow> rows;
  final Map<int, _RowErrors>     rowErrors;
  final bool                     submitted;
  final void Function(int)       onRowChanged;

  const _TableCard({
    required this.rows,
    required this.rowErrors,
    required this.submitted,
    required this.onRowChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: AppColors.separator),
        boxShadow: [
          BoxShadow(
            color:  Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Table header ─────────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              color: AppColors.tableHeader,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12), topRight: Radius.circular(12),
              ),
            ),
            child: const Row(
              children: [
                _HeaderCell(label: 'DESIGNATION',           flex: 3),
                _HeaderCell(label: 'HQ DAILY RATE',         flex: 2),
                _HeaderCell(label: 'EX-HQ DAILY RATE',      flex: 2),
                _HeaderCell(label: 'FUEL RATE / KM',        flex: 2),
                _HeaderCell(label: 'FUEL CLAIMABLE ZONES',  flex: 3),
                _HeaderCell(label: 'ODOMETER PROOF',        flex: 2, last: true),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.separator),

          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40, horizontal: 24),
              child: Center(
                child: Column(
                  children: [
                    Icon(CupertinoIcons.table, size: 36, color: AppColors.textTertiary),
                    SizedBox(height: 12),
                    Text(
                      'No designations found.\nAdd designations in Step 2 or load Plasmagen defaults.',
                      style: AppTypography.subheadline,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...rows.asMap().entries.map((entry) {
              final i   = entry.key;
              final row = entry.value;
              final err = rowErrors[i];
              return _AllowanceTableRow(
                key:         ValueKey('row_$i'),
                row:         row,
                index:       i,
                errors:      err,
                submitted:   submitted,
                isEven:      i % 2 == 0,
                onChanged:   () => onRowChanged(i),
              );
            }),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String label;
  final int    flex;
  final bool   last;

  const _HeaderCell({required this.label, required this.flex, this.last = false});

  @override
  Widget build(BuildContext context) => Expanded(
    flex: flex,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: last
          ? null
          : const BoxDecoration(
              border: Border(right: BorderSide(color: AppColors.separator, width: 0.5)),
            ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize:      11,
          fontWeight:    FontWeight.w700,
          color:         AppColors.textSecondary,
          letterSpacing: 0.6,
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Individual data row
// ─────────────────────────────────────────────────────────────────────────────

class _AllowanceTableRow extends StatefulWidget {
  final AllowanceMatrixRow row;
  final int                index;
  final _RowErrors?        errors;
  final bool               submitted;
  final bool               isEven;
  final VoidCallback       onChanged;

  const _AllowanceTableRow({
    super.key,
    required this.row,
    required this.index,
    required this.errors,
    required this.submitted,
    required this.isEven,
    required this.onChanged,
  });

  @override
  State<_AllowanceTableRow> createState() => _AllowanceTableRowState();
}

class _AllowanceTableRowState extends State<_AllowanceTableRow> {
  late final TextEditingController _hqCtrl;
  late final TextEditingController _exHqCtrl;
  late final TextEditingController _fuelCtrl;

  @override
  void initState() {
    super.initState();
    _hqCtrl   = TextEditingController(text: widget.row.hqDailyRate);
    _exHqCtrl = TextEditingController(text: widget.row.exHqDailyRate);
    _fuelCtrl = TextEditingController(text: widget.row.fuelRatePerKm);
  }

  @override
  void dispose() {
    _hqCtrl.dispose();
    _exHqCtrl.dispose();
    _fuelCtrl.dispose();
    super.dispose();
  }

  // ── Zone chip toggle ───────────────────────────────────────────────────────
  void _toggleZone(String zone) {
    final zones = List<String>.from(widget.row.fuelClaimableZones);
    if (zones.contains(zone)) {
      zones.remove(zone);
    } else {
      zones.add(zone);
    }
    widget.row.fuelClaimableZones = zones;
    widget.onChanged();
    setState(() {});
  }

  bool _hasZone(String zone) => widget.row.fuelClaimableZones.contains(zone);

  // ── Determine if this row has any display error ────────────────────────────
  bool get _hasError => widget.submitted && (widget.errors?.hasError ?? false);

  @override
  Widget build(BuildContext context) {
    final err = widget.errors;

    return Container(
      decoration: BoxDecoration(
        color: _hasError
            ? AppColors.danger.withOpacity(0.03)
            : (widget.isEven ? AppColors.tableHeader.withOpacity(0.45) : Colors.white),
        border: _hasError
            ? const Border(left: BorderSide(color: AppColors.danger, width: 3))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Designation (read-only) ──────────────────────────────────
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: AppColors.separator, width: 0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.row.designationName,
                          style: AppTypography.footnote.copyWith(
                            color:      AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Level ${widget.row.levelNumber}',
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                ),

                // ── HQ Daily Rate ─────────────────────────────────────────────
                Expanded(
                  flex: 2,
                  child: _RateCell(
                    controller:   _hqCtrl,
                    hint:         widget.row.defaultHqRate != null
                        ? '₹${widget.row.defaultHqRate} (default)'
                        : '0.00',
                    error:        widget.submitted ? err?.hqRate : null,
                    warning:      null,
                    onChanged: (v) {
                      widget.row.hqDailyRate = v;
                      widget.onChanged();
                    },
                  ),
                ),

                // ── Ex-HQ Daily Rate ──────────────────────────────────────────
                Expanded(
                  flex: 2,
                  child: _RateCell(
                    controller: _exHqCtrl,
                    hint:       widget.row.defaultExHqRate != null
                        ? '₹${widget.row.defaultExHqRate} (default)'
                        : '0.00',
                    error:   widget.submitted ? err?.exHqRate : null,
                    warning: (widget.submitted && (err?.exHqWarning ?? false))
                        ? 'Ex-HQ < HQ is unusual'
                        : null,
                    suffix: (widget.submitted && (err?.exHqWarning ?? false))
                        ? const Tooltip(
                            message: 'Ex-HQ daily rate is lower than HQ rate.\n'
                                     'Typically Ex-HQ should be higher to cover\n'
                                     'additional outstation expenses.',
                            child: Icon(
                              CupertinoIcons.info_circle,
                              size: 14,
                              color: AppColors.warning,
                            ),
                          )
                        : null,
                    onChanged: (v) {
                      widget.row.exHqDailyRate = v;
                      widget.onChanged();
                    },
                  ),
                ),

                // ── Fuel Rate/km ──────────────────────────────────────────────
                Expanded(
                  flex: 2,
                  child: _RateCell(
                    controller: _fuelCtrl,
                    hint:       widget.row.defaultFuelRate != null
                        ? '₹${widget.row.defaultFuelRate} (default)'
                        : '0 = not claimable',
                    error:      null, // fuel errors shown in zones cell
                    warning:    null,
                    onChanged: (v) {
                      widget.row.fuelRatePerKm = v;
                      // Auto-enable odometer proof when fuel rate set
                      if ((double.tryParse(v) ?? 0) > 0) {
                        widget.row.odometerProofRequired = true;
                      }
                      widget.onChanged();
                      setState(() {});
                    },
                  ),
                ),

                // ── Fuel Claimable Zones ──────────────────────────────────────
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: AppColors.separator, width: 0.5)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            _ZoneChip(
                              label:      'Ex HQ',
                              value:      'EX_HQ',
                              selected:   _hasZone('EX_HQ'),
                              onTap:      () => _toggleZone('EX_HQ'),
                            ),
                            const SizedBox(width: 6),
                            _ZoneChip(
                              label:    'Outstation',
                              value:    'OUTSTATION',
                              selected: _hasZone('OUTSTATION'),
                              onTap:    () => _toggleZone('OUTSTATION'),
                            ),
                            const SizedBox(width: 6),
                            // "Both" shortcut
                            _ZoneChip(
                              label:    'Both',
                              value:    'BOTH',
                              selected: _hasZone('EX_HQ') && _hasZone('OUTSTATION'),
                              onTap: () {
                                if (_hasZone('EX_HQ') && _hasZone('OUTSTATION')) {
                                  widget.row.fuelClaimableZones = [];
                                } else {
                                  widget.row.fuelClaimableZones = ['EX_HQ', 'OUTSTATION'];
                                }
                                widget.onChanged();
                                setState(() {});
                              },
                            ),
                          ],
                        ),
                        if (widget.submitted && (err?.fuelZones != null))
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              err!.fuelZones!,
                              style: AppTypography.caption.copyWith(color: AppColors.danger),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                // ── Odometer Proof ────────────────────────────────────────────
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    alignment: Alignment.centerLeft,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Switch(
                              value:        widget.row.odometerProofRequired,
                              activeColor:  AppColors.primary,
                              onChanged: (v) {
                                widget.row.odometerProofRequired = v;
                                widget.onChanged();
                                setState(() {});
                              },
                            ),
                            const SizedBox(width: 4),
                            Text(
                              widget.row.odometerProofRequired ? 'Required' : 'Optional',
                              style: AppTypography.caption.copyWith(
                                color: widget.row.odometerProofRequired
                                    ? AppColors.primary
                                    : AppColors.textTertiary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if ((double.tryParse(widget.row.fuelRatePerKm) ?? 0) == 0)
                          const Text(
                            'N/A — fuel not\nclaimable',
                            style: AppTypography.caption,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.separator),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Rate input cell (INR prefix, grey hint, focus ring, error/warning text)
// ─────────────────────────────────────────────────────────────────────────────

class _RateCell extends StatefulWidget {
  final TextEditingController controller;
  final String                hint;
  final String?               error;
  final String?               warning;
  final Widget?               suffix;
  final void Function(String) onChanged;

  const _RateCell({
    required this.controller,
    required this.hint,
    this.error,
    this.warning,
    this.suffix,
    required this.onChanged,
  });

  @override
  State<_RateCell> createState() => _RateCellState();
}

class _RateCellState extends State<_RateCell> {
  final FocusNode _focus = FocusNode();
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _hasFocus = _focus.hasFocus));
  }

  @override
  void dispose() { _focus.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final hasError   = widget.error   != null;
    final hasWarning = widget.warning != null;

    final borderColor = hasError
        ? AppColors.danger
        : (hasWarning ? AppColors.warning : (_hasFocus ? AppColors.primary : AppColors.inputBorder));

    final borderWidth = _hasFocus || hasError ? 2.0 : 1.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: AppColors.separator, width: 0.5)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color:        Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor, width: borderWidth),
              boxShadow: _hasFocus
                  ? [BoxShadow(color: AppColors.primary.withOpacity(0.12), blurRadius: 4)]
                  : [],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.systemBackground,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(7), bottomLeft: Radius.circular(7),
                    ),
                    border: Border(right: BorderSide(color: borderColor, width: borderWidth)),
                  ),
                  child: Text('₹', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                ),
                Expanded(
                  child: TextField(
                    controller:   widget.controller,
                    focusNode:    _focus,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText:       widget.hint,
                      hintStyle:      AppTypography.caption,
                      isDense:        true,
                      border:         InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      suffixIcon:     widget.suffix,
                    ),
                    onChanged: widget.onChanged,
                  ),
                ),
              ],
            ),
          ),
          if (hasError)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                widget.error!,
                style: AppTypography.caption.copyWith(color: AppColors.danger),
              ),
            )
          else if (hasWarning)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.exclamationmark_triangle, size: 11, color: AppColors.warning),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      widget.warning!,
                      style: AppTypography.caption.copyWith(color: AppColors.warning),
                      overflow: TextOverflow.ellipsis,
                    ),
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
// Multi-select zone chip
// ─────────────────────────────────────────────────────────────────────────────

class _ZoneChip extends StatelessWidget {
  final String       label;
  final String       value;
  final bool         selected;
  final VoidCallback onTap;

  const _ZoneChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color:        selected ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.inputBorder,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize:   11,
          fontWeight: FontWeight.w600,
          color:      selected ? Colors.white : AppColors.textSecondary,
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Validation summary card (shown after submit attempt when errors exist)
// ─────────────────────────────────────────────────────────────────────────────

class _ValidationSummaryCard extends StatelessWidget {
  final List<AllowanceMatrixRow> rows;
  final Map<int, _RowErrors>     rowErrors;

  const _ValidationSummaryCard({required this.rows, required this.rowErrors});

  @override
  Widget build(BuildContext context) {
    final errorItems   = <String>[];
    final warningItems = <String>[];

    for (final e in rowErrors.entries) {
      final i    = e.key;
      final err  = e.value;
      final name = i < rows.length ? rows[i].designationName : 'Row ${i + 1}';

      if (err.hqRate  != null) errorItems.add('$name → HQ Rate: ${err.hqRate}');
      if (err.exHqRate != null) errorItems.add('$name → Ex-HQ Rate: ${err.exHqRate}');
      if (err.fuelZones != null) errorItems.add('$name → Fuel Zones: ${err.fuelZones}');
      if (err.exHqWarning) warningItems.add('$name → Ex-HQ rate is lower than HQ rate');
    }

    if (errorItems.isEmpty && warningItems.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color:        AppColors.danger.withOpacity(0.03),
        borderRadius: BorderRadius.circular(10),
        border:       Border.all(color: AppColors.danger.withOpacity(0.2)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.exclamationmark_circle_fill, size: 16, color: AppColors.danger),
              const SizedBox(width: 8),
              Text(
                'Validation errors — ${errorItems.length} row(s) need attention',
                style: AppTypography.footnote.copyWith(
                  color:      AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (errorItems.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...errorItems.map((msg) => Padding(
              padding: const EdgeInsets.only(left: 24, bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: AppColors.danger, fontSize: 12)),
                  Expanded(
                    child: Text(msg, style: AppTypography.caption.copyWith(color: AppColors.danger)),
                  ),
                ],
              ),
            )),
          ],
          if (warningItems.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(CupertinoIcons.exclamationmark_triangle, size: 14, color: AppColors.warning),
                const SizedBox(width: 6),
                Text(
                  'Warnings (will not block save)',
                  style: AppTypography.footnote.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...warningItems.map((msg) => Padding(
              padding: const EdgeInsets.only(left: 20, bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(color: AppColors.warning, fontSize: 12)),
                  Expanded(
                    child: Text(msg, style: AppTypography.caption.copyWith(color: AppColors.warning)),
                  ),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom navigation bar
// ─────────────────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final bool         saving;
  final VoidCallback onBack;
  final VoidCallback onSaveAndContinue;

  const _BottomNav({
    required this.saving,
    required this.onBack,
    required this.onSaveAndContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        OutlinedButton.icon(
          onPressed: onBack,
          icon: const Icon(CupertinoIcons.chevron_left, size: 14),
          label: const Text('Back'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            side:            const BorderSide(color: AppColors.separator),
            padding:         const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle:       const TextStyle(fontSize: 14),
          ),
        ),
        const Spacer(),
        ElevatedButton.icon(
          onPressed: saving ? null : onSaveAndContinue,
          icon: saving
              ? const SizedBox(
                  width: 14, height: 14,
                  child: CupertinoActivityIndicator(color: Colors.white),
                )
              : const Icon(CupertinoIcons.checkmark_circle, size: 15),
          label: Text(saving ? 'Saving…' : 'Save & Continue'),
          style: ElevatedButton.styleFrom(
            backgroundColor:  AppColors.primary,
            foregroundColor:  Colors.white,
            disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
            padding:          const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
            shape:            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle:        const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
