// lib/pages/policy/policy_config_wizard_page.dart
//
// PolicyConfigWizardPage — 12-step T&E Policy creation/editing wizard.
// Web-first layout: 240 px sticky sidebar stepper + scrollable main content.
//
// Steps:
//  1  Company Profile        7  Transport Rules
//  2  Designations           8  Expense Types
//  3  Travel Zones           9  Approval Workflow
//  4  City Classification   10  Submission Rules
//  5  Allowance Matrix       11  Policy Summary
//  6  Lodging & Boarding     12  Activate
//
// State:  PolicyWizardData (single mutable model)
// Net:    PATCH /policy/config/:id/draft   (auto-save every 30 s)
//         GET   /policy/templates/plasmagen
//         POST  /policy/config/:id/activate
// Audit:  field-level log flushed on Save Draft / Activate

import 'dart:async';
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Row / domain models
// ─────────────────────────────────────────────────────────────────────────────

class DesignationRow {
  String name;
  String level;
  DesignationRow({this.name = '', this.level = ''});
  DesignationRow.fromJson(Map<String, dynamic> j)
      : name  = j['name']  as String? ?? '',
        level = (j['level_number'] ?? j['level'] ?? '').toString();
  Map<String, dynamic> toJson() =>
      {'name': name, 'level_number': int.tryParse(level) ?? 0};
}

class ZoneRow {
  String name;
  String dailyLimitKm;
  String description;
  ZoneRow({this.name = '', this.dailyLimitKm = '0', this.description = ''});
  ZoneRow.fromJson(Map<String, dynamic> j)
      : name         = j['zone_name']     as String? ?? '',
        dailyLimitKm = (j['daily_limit_km'] ?? '0').toString(),
        description  = j['description']   as String? ?? '';
  Map<String, dynamic> toJson() => {
        'zone_name':      name,
        'daily_limit_km': double.tryParse(dailyLimitKm) ?? 0,
        'description':    description,
      };
}

class CityClassRow {
  String cityName;
  String tier;
  CityClassRow({this.cityName = '', this.tier = 'Metro'});
  CityClassRow.fromJson(Map<String, dynamic> j)
      : cityName = j['city_name'] as String? ?? '',
        tier     = j['tier']      as String? ?? 'Metro';
  Map<String, dynamic> toJson() => {'city_name': cityName, 'tier': tier};
}

class AllowanceRow {
  String designation;
  String hqRate;
  String exHqRate;
  String fuelRatePerKm;
  String fuelZones;
  AllowanceRow({
    this.designation   = '',
    this.hqRate        = '',
    this.exHqRate      = '',
    this.fuelRatePerKm = '',
    this.fuelZones     = '',
  });
  AllowanceRow.fromJson(Map<String, dynamic> j)
      : designation   = j['designation']      as String? ?? '',
        hqRate        = (j['hq_rate']         ?? '').toString(),
        exHqRate      = (j['ex_hq_rate']      ?? '').toString(),
        fuelRatePerKm = (j['fuel_rate_per_km']  ?? '').toString(),
        fuelZones     = j['fuel_zones']        as String? ?? '';
  Map<String, dynamic> toJson() => {
        'designation':      designation,
        'hq_rate':          double.tryParse(hqRate)        ?? 0,
        'ex_hq_rate':       double.tryParse(exHqRate)      ?? 0,
        'fuel_rate_per_km': double.tryParse(fuelRatePerKm) ?? 0,
        'fuel_zones':       fuelZones,
      };
}

class LodgingRow {
  String designation;
  String metroLodging;
  String nonMetroLodging;
  String breakfast;
  String lunch;
  String dinner;
  LodgingRow({
    this.designation     = '',
    this.metroLodging    = '',
    this.nonMetroLodging = '',
    this.breakfast       = '',
    this.lunch           = '',
    this.dinner          = '',
  });
  LodgingRow.fromJson(Map<String, dynamic> j)
      : designation     = j['designation']      as String? ?? '',
        metroLodging    = (j['metro_lodging']   ?? '').toString(),
        nonMetroLodging = (j['non_metro_lodging'] ?? '').toString(),
        breakfast       = (j['breakfast']       ?? '').toString(),
        lunch           = (j['lunch']           ?? '').toString(),
        dinner          = (j['dinner']          ?? '').toString();
  Map<String, dynamic> toJson() => {
        'designation':       designation,
        'metro_lodging':     double.tryParse(metroLodging)    ?? 0,
        'non_metro_lodging': double.tryParse(nonMetroLodging) ?? 0,
        'breakfast':         double.tryParse(breakfast)       ?? 0,
        'lunch':             double.tryParse(lunch)           ?? 0,
        'dinner':            double.tryParse(dinner)          ?? 0,
      };
}

class TransportRow {
  String mode;
  String ratePerKm;
  String classEntitlement;
  bool   isActive;
  TransportRow({
    this.mode             = 'Own Car',
    this.ratePerKm        = '',
    this.classEntitlement = 'Economy',
    this.isActive         = true,
  });
  TransportRow.fromJson(Map<String, dynamic> j)
      : mode             = j['mode']              as String? ?? 'Own Car',
        ratePerKm        = (j['rate_per_km']      ?? '').toString(),
        classEntitlement = j['class_entitlement'] as String? ?? 'Economy',
        isActive         = j['is_active']         as bool?   ?? true;
  Map<String, dynamic> toJson() => {
        'mode':              mode,
        'rate_per_km':       double.tryParse(ratePerKm) ?? 0,
        'class_entitlement': classEntitlement,
        'is_active':         isActive,
      };
}

class ExpenseTypeRow {
  String code;
  String name;
  String maxAmount;
  bool   receiptRequired;
  bool   isActive;
  ExpenseTypeRow({
    this.code            = '',
    this.name            = '',
    this.maxAmount       = '',
    this.receiptRequired = true,
    this.isActive        = true,
  });
  ExpenseTypeRow.fromJson(Map<String, dynamic> j)
      : code            = j['code']             as String? ?? '',
        name            = j['name']             as String? ?? '',
        maxAmount       = (j['max_amount']      ?? '').toString(),
        receiptRequired = j['receipt_required'] as bool?   ?? true,
        isActive        = j['is_active']        as bool?   ?? true;
  Map<String, dynamic> toJson() => {
        'code':             code,
        'name':             name,
        'max_amount':       double.tryParse(maxAmount) ?? 0,
        'receipt_required': receiptRequired,
        'is_active':        isActive,
      };
}

class ApprovalWorkflowRow {
  String expenseTypeCode;
  String amountFrom;
  String amountTo;
  String level1Role;
  String level2Role;
  ApprovalWorkflowRow({
    this.expenseTypeCode = 'ALL',
    this.amountFrom      = '0',
    this.amountTo        = '10000',
    this.level1Role      = '',
    this.level2Role      = '',
  });
  ApprovalWorkflowRow.fromJson(Map<String, dynamic> j)
      : expenseTypeCode = j['expense_type_code'] as String? ?? 'ALL',
        amountFrom      = (j['amount_from']      ?? '0').toString(),
        amountTo        = (j['amount_to']        ?? '10000').toString(),
        level1Role      = j['level1_role']       as String? ?? '',
        level2Role      = j['level2_role']       as String? ?? '';
  Map<String, dynamic> toJson() => {
        'expense_type_code': expenseTypeCode,
        'amount_from':       double.tryParse(amountFrom) ?? 0,
        'amount_to':         double.tryParse(amountTo)   ?? 0,
        'level1_role':       level1Role,
        'level2_role':       level2Role,
      };
}

// ── Audit entry (local buffer, flushed on save/activate) ─────────────────────

class _AuditEntry {
  final String   field;
  final String   oldVal;
  final String   newVal;
  final String   changedBy;
  final DateTime timestamp;

  const _AuditEntry({
    required this.field,
    required this.oldVal,
    required this.newVal,
    required this.changedBy,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'field':      field,
        'old_val':    oldVal,
        'new_val':    newVal,
        'changed_by': changedBy,
        'timestamp':  timestamp.toIso8601String(),
      };
}

// ── Wizard state model ────────────────────────────────────────────────────────

class PolicyWizardData {
  // Step 1 — Company Profile
  String     companyName       = '';
  String     registeredAddress = '';
  String     industry          = 'Plasma Sourcing';
  String     currency          = 'INR';
  Uint8List? logoBytes;
  String?    logoFileName;
  String     brandColorHex     = '2F6F73';

  // Step 2 — Designations
  List<DesignationRow> designations = [];

  // Step 3 — Travel Zones
  String        hqMaxKm   = '';
  String        exHqMaxKm = '';
  List<ZoneRow> zones     = [];

  // Step 4 — City Classification
  List<CityClassRow> cityClasses = [];

  // Step 5 — Allowance Matrix
  List<AllowanceRow> allowanceRows = [];

  // Step 6 — Lodging & Boarding
  List<LodgingRow> lodgingRows = [];

  // Step 7 — Transport
  List<TransportRow> transportRows = [];

  // Step 8 — Expense Types
  List<ExpenseTypeRow> expenseTypes = [];

  // Step 9 — Approval Workflow
  List<ApprovalWorkflowRow> approvalWorkflows = [];

  // Step 10 — Submission Rules
  String submissionDeadlineDays = '30';
  String cutoffDate             = '25';

  // Step 12 — Activate
  DateTime? effectiveDate;
  String    versionNotes = '';
}

// ─────────────────────────────────────────────────────────────────────────────
// Page entry point
// ─────────────────────────────────────────────────────────────────────────────

class PolicyConfigWizardPage extends StatefulWidget {
  const PolicyConfigWizardPage({super.key});

  @override
  State<PolicyConfigWizardPage> createState() =>
      _PolicyConfigWizardPageState();
}

class _PolicyConfigWizardPageState extends State<PolicyConfigWizardPage> {
  // ── Wizard state ───────────────────────────────────────────────────────────
  int    _currentStep = 0; // 0-indexed
  bool   _loading     = true;
  bool   _saving      = false;
  bool   _activating  = false;
  String? _error;
  String? _successMsg;
  int?   _companyId;
  String _changedBy = 'admin';
  bool   _isDirty   = false;

  final PolicyWizardData    _data        = PolicyWizardData();
  final List<_AuditEntry>   _auditBuffer = [];
  final Map<int, String?>   _stepErrors  = {};
  final Set<int>            _completedSteps = {};

  Timer? _autoSaveTimer;

  static const _stepTitles = [
    'Company Profile',
    'Designations',
    'Travel Zones',
    'City Classification',
    'Allowance Matrix',
    'Lodging & Boarding',
    'Transport Rules',
    'Expense Types',
    'Approval Workflow',
    'Submission Rules',
    'Policy Summary',
    'Activate',
  ];

  static const _stepIcons = <IconData>[
    CupertinoIcons.building_2_fill,
    CupertinoIcons.person_2,
    CupertinoIcons.location_solid,
    CupertinoIcons.flag_fill,
    CupertinoIcons.chart_bar_fill,
    CupertinoIcons.house,
    CupertinoIcons.car,
    CupertinoIcons.doc_text,
    CupertinoIcons.checkmark_shield,
    CupertinoIcons.calendar,
    CupertinoIcons.list_bullet,
    CupertinoIcons.checkmark_seal_fill,
  ];

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    super.dispose();
  }

  // ── Init ───────────────────────────────────────────────────────────────────
  Future<void> _init() async {
    final prefs   = await SharedPreferences.getInstance();
    final userJson = prefs.getString('pg_user');
    if (userJson != null) {
      final user = jsonDecode(userJson) as Map<String, dynamic>;
      _companyId = (user['companyId'] ?? user['company_id']) as int?;
      _changedBy = (user['name'] ?? user['email'] ?? 'admin').toString();
    }
    await _loadDraft();
    _autoSaveTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) { if (_isDirty) _saveDraft(silent: true); },
    );
  }

  // ── Load draft ─────────────────────────────────────────────────────────────
  Future<void> _loadDraft() async {
    if (_companyId == null) { setState(() => _loading = false); return; }
    final res = await ApiService.get(UrlApi.policyConfig(_companyId!));
    if (!mounted) return;
    if (res['success'] == true) {
      _applyJson(res['data'] as Map<String, dynamic>? ?? {});
    }
    setState(() => _loading = false);
  }

  void _applyJson(Map<String, dynamic> d) {
    final cp = d['companyProfile'] as Map<String, dynamic>? ?? {};
    _data.companyName       = cp['company_name']       as String? ?? '';
    _data.registeredAddress = cp['registered_address'] as String? ?? '';
    _data.industry          = cp['industry']           as String? ?? 'Plasma Sourcing';
    _data.currency          = cp['currency']           as String? ?? 'INR';
    _data.brandColorHex     = (cp['brand_color']       as String? ?? '2F6F73').replaceFirst('#', '');

    _data.designations     = _mapList(d['designations'],     DesignationRow.fromJson);
    _data.allowanceRows    = _mapList(d['allowanceRules'],   AllowanceRow.fromJson);
    _data.lodgingRows      = _mapList(d['lodgingRules'],     LodgingRow.fromJson);
    _data.transportRows    = _mapList(d['transportRules'],   TransportRow.fromJson);
    _data.expenseTypes     = _mapList(d['expenseTypes'],     ExpenseTypeRow.fromJson);
    _data.approvalWorkflows = _mapList(d['approvalWorkflows'], ApprovalWorkflowRow.fromJson);
    _data.zones            = _mapList(d['travelZones'],      ZoneRow.fromJson);
    _data.cityClasses      = _mapList(d['cityClassifications'], CityClassRow.fromJson);

    final srList = d['submissionRules'] as List?;
    if (srList != null && srList.isNotEmpty) {
      final sr = srList.first as Map<String, dynamic>;
      _data.submissionDeadlineDays = (sr['deadline_days'] ?? '30').toString();
      _data.cutoffDate             = (sr['cutoff_date']   ?? '25').toString();
    }
    if (_data.hqMaxKm.isEmpty)   _data.hqMaxKm   = (d['hq_max_km']  ?? '').toString();
    if (_data.exHqMaxKm.isEmpty) _data.exHqMaxKm = (d['ex_hq_max_km'] ?? '').toString();
  }

  static List<T> _mapList<T>(dynamic raw, T Function(Map<String, dynamic>) fn) =>
      ((raw as List?) ?? []).map((e) => fn(e as Map<String, dynamic>)).toList();

  // ── Load Plasmagen template ────────────────────────────────────────────────
  Future<void> _loadTemplate() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.get(UrlApi.policyTemplate);
    if (!mounted) return;
    if (res['success'] == true) {
      _applyJson(res['data'] as Map<String, dynamic>? ?? {});
    } else {
      _applyDefaults();
    }
    _isDirty = true;
    setState(() { _loading = false; _successMsg = 'Plasmagen template loaded — review and adjust.'; });
  }

  void _applyDefaults() {
    _data.industry      = 'Plasma Sourcing';
    _data.currency      = 'INR';
    _data.brandColorHex = '2F6F73';

    _data.designations = [
      DesignationRow(name: 'Field Executive',  level: '1'),
      DesignationRow(name: 'Senior Executive', level: '2'),
      DesignationRow(name: 'Team Lead',        level: '3'),
      DesignationRow(name: 'Manager',          level: '4'),
    ];

    _data.hqMaxKm  = '50';
    _data.exHqMaxKm = '200';
    _data.zones = [
      ZoneRow(name: 'Local',      dailyLimitKm: '50',  description: 'Within city limits'),
      ZoneRow(name: 'Outstation', dailyLimitKm: '200', description: 'Overnight travel'),
      ZoneRow(name: 'Mofussil',   dailyLimitKm: '100', description: 'Semi-urban'),
    ];

    _data.cityClasses = [
      CityClassRow(cityName: 'Mumbai',     tier: 'Metro'),
      CityClassRow(cityName: 'Delhi',      tier: 'Metro'),
      CityClassRow(cityName: 'Bengaluru',  tier: 'Metro'),
      CityClassRow(cityName: 'Pune',       tier: 'Tier-1'),
      CityClassRow(cityName: 'Hyderabad',  tier: 'Tier-1'),
    ];

    _data.allowanceRows = _data.designations.map((d) => AllowanceRow(
      designation: d.name, hqRate: '300', exHqRate: '500',
      fuelRatePerKm: '5', fuelZones: 'All',
    )).toList();

    _data.lodgingRows = _data.designations.map((d) => LodgingRow(
      designation: d.name, metroLodging: '2000', nonMetroLodging: '1200',
      breakfast: '150', lunch: '250', dinner: '300',
    )).toList();

    _data.transportRows = [
      TransportRow(mode: 'Own Car',    ratePerKm: '5',  classEntitlement: 'Economy'),
      TransportRow(mode: 'Public',     ratePerKm: '0',  classEntitlement: 'Any'),
      TransportRow(mode: 'Taxi/Cab',   ratePerKm: '12', classEntitlement: 'Economy'),
      TransportRow(mode: 'Company Car',ratePerKm: '0',  classEntitlement: 'Any'),
    ];

    _data.expenseTypes = [
      ExpenseTypeRow(code: 'DA',       name: 'Daily Allowance',  maxAmount: '500',  receiptRequired: false),
      ExpenseTypeRow(code: 'FUEL',     name: 'Fuel',             maxAmount: '2000', receiptRequired: true),
      ExpenseTypeRow(code: 'LODGING',  name: 'Lodging',          maxAmount: '3000', receiptRequired: true),
      ExpenseTypeRow(code: 'BOARDING', name: 'Boarding',         maxAmount: '700',  receiptRequired: false),
      ExpenseTypeRow(code: 'MISC',     name: 'Miscellaneous',    maxAmount: '500',  receiptRequired: true),
    ];

    _data.approvalWorkflows = [
      ApprovalWorkflowRow(expenseTypeCode: 'ALL', amountFrom: '0',     amountTo: '5000',  level1Role: 'Manager',  level2Role: ''),
      ApprovalWorkflowRow(expenseTypeCode: 'ALL', amountFrom: '5001',  amountTo: '20000', level1Role: 'Manager',  level2Role: 'CA Admin'),
      ApprovalWorkflowRow(expenseTypeCode: 'ALL', amountFrom: '20001', amountTo: '99999', level1Role: 'CA Admin', level2Role: 'COO'),
    ];

    _data.submissionDeadlineDays = '30';
    _data.cutoffDate             = '25';
  }

  // ── Save draft ─────────────────────────────────────────────────────────────
  Future<void> _saveDraft({bool silent = false}) async {
    if (_companyId == null) return;
    if (!silent) setState(() { _saving = true; _error = null; });

    final body = _buildPayload();
    body['audit_entries'] = _auditBuffer.map((e) => e.toJson()).toList();

    final res = await ApiService.patch(UrlApi.policyDraft(_companyId!), body);
    if (!mounted) return;

    if (res['success'] == true) {
      _auditBuffer.clear();
      _isDirty = false;
      if (!silent) {
        setState(() { _saving = false; _successMsg = 'Draft saved.'; });
      } else {
        setState(() {});
      }
    } else {
      if (!silent) setState(() { _saving = false; _error = res['error']?.toString() ?? 'Save failed'; });
    }
  }

  Map<String, dynamic> _buildPayload() => {
    'companyProfile': {
      'company_name':       _data.companyName,
      'registered_address': _data.registeredAddress,
      'industry':           _data.industry,
      'currency':           _data.currency,
      'brand_color':        '#${_data.brandColorHex}',
    },
    'designations':        _data.designations.map((e) => e.toJson()).toList(),
    'hq_max_km':           double.tryParse(_data.hqMaxKm) ?? 0,
    'ex_hq_max_km':        double.tryParse(_data.exHqMaxKm) ?? 0,
    'travelZones':         _data.zones.map((e) => e.toJson()).toList(),
    'cityClassifications': _data.cityClasses.map((e) => e.toJson()).toList(),
    'allowanceRules':      _data.allowanceRows.map((e) => e.toJson()).toList(),
    'lodgingRules':        _data.lodgingRows.map((e) => e.toJson()).toList(),
    'transportRules':      _data.transportRows.map((e) => e.toJson()).toList(),
    'expenseTypes':        _data.expenseTypes.map((e) => e.toJson()).toList(),
    'approvalWorkflows':   _data.approvalWorkflows.map((e) => e.toJson()).toList(),
    'submissionRules':     {
      'deadline_days': int.tryParse(_data.submissionDeadlineDays) ?? 30,
      'cutoff_date':   int.tryParse(_data.cutoffDate) ?? 25,
    },
  };

  // ── Activate ───────────────────────────────────────────────────────────────
  Future<void> _activate() async {
    final err = _validate(11);
    if (err != null) { setState(() { _error = err; }); return; }
    if (_companyId == null) return;

    final confirmed = await _showConfirmDialog(
      title:   'Activate Policy',
      message: 'This will make the policy live for all users. '
               'The current active version (if any) will be archived. '
               'Activated versions are immutable.',
      action:  'Activate',
    );
    if (confirmed != true) return;

    setState(() { _activating = true; _error = null; });
    if (_isDirty) await _saveDraft(silent: true);

    final res = await ApiService.post(
      UrlApi.policyActivate(_companyId!),
      {
        'effective_date': DateFormat('yyyy-MM-dd').format(_data.effectiveDate!),
        'version_notes':  _data.versionNotes,
      },
      auth: true,
    );
    if (!mounted) return;

    if (res['success'] == true) {
      final version = ((res['data'] as Map<String, dynamic>?)?['version_number'] ?? '1').toString();
      setState(() => _activating = false);
      context.goNamed('policyActive', extra: {
        'version':        version,
        'effective_date': DateFormat('yyyy-MM-dd').format(_data.effectiveDate!),
      });
    } else {
      setState(() { _activating = false; _error = res['error']?.toString() ?? 'Activation failed'; });
    }
  }

  // ── Per-step validation ────────────────────────────────────────────────────
  String? _validate(int step) {
    switch (step) {
      case 0:
        if (_data.companyName.trim().isEmpty) return 'Company name is required.';
        if (_data.industry.isEmpty)           return 'Industry is required.';
        return null;

      case 1:
        if (_data.designations.isEmpty) return 'Add at least one designation.';
        for (final d in _data.designations) {
          if (d.name.trim().isEmpty)                      return 'All designations must have a name.';
          if (int.tryParse(d.level) == null)              return 'All designations need a numeric level.';
        }
        final levels = _data.designations.map((d) => d.level).toList();
        if (levels.toSet().length != levels.length)       return 'Designation level numbers must be unique.';
        return null;

      case 2:
        final hq = double.tryParse(_data.hqMaxKm) ?? 0;
        final ex = double.tryParse(_data.exHqMaxKm) ?? 0;
        if (hq <= 0)  return 'HQ max km must be > 0.';
        if (ex <= 0)  return 'Ex-HQ max km must be > 0.';
        if (hq >= ex) return 'HQ max km must be less than Ex-HQ max km.';
        for (final z in _data.zones) {
          if (z.name.trim().isEmpty)                      return 'All zones must have a name.';
          if ((double.tryParse(z.dailyLimitKm) ?? 0) <= 0) return 'All zone daily limits must be positive.';
        }
        return null;

      case 4:
        for (final r in _data.allowanceRows) {
          if ((double.tryParse(r.hqRate)   ?? 0) <= 0) return 'All HQ rates must be > 0.';
          if ((double.tryParse(r.exHqRate) ?? 0) <= 0) return 'All Ex-HQ rates must be > 0.';
        }
        return null;

      case 5:
        bool warn = false;
        for (final r in _data.lodgingRows) {
          final m  = double.tryParse(r.metroLodging)    ?? 0;
          final nm = double.tryParse(r.nonMetroLodging) ?? 0;
          if (m <= 0 || nm <= 0)       return 'All lodging rates must be > 0.';
          if (m < nm) warn = true;
          if ((double.tryParse(r.breakfast) ?? 0) <= 0 ||
              (double.tryParse(r.lunch)     ?? 0) <= 0 ||
              (double.tryParse(r.dinner)    ?? 0) <= 0) return 'All meal rates must be > 0.';
        }
        if (warn) setState(() => _successMsg = '⚠ Warning: Metro lodging is less than non-metro for some designations.');
        return null;

      case 8:
        for (final wf in _data.approvalWorkflows) {
          if (wf.level1Role.trim().isEmpty) return 'Each approval band must have a Level 1 approver role.';
        }
        return null;

      case 11:
        if (_data.effectiveDate == null) return 'Effective date is required.';
        final today = DateTime.now();
        final todayDate = DateTime(today.year, today.month, today.day);
        if (_data.effectiveDate!.isBefore(todayDate)) return 'Effective date must be today or a future date.';
        return null;

      default:
        return null;
    }
  }

  // ── Navigation ─────────────────────────────────────────────────────────────
  void _goNext() {
    final err = _validate(_currentStep);
    if (err != null) {
      setState(() { _stepErrors[_currentStep] = err; _error = err; });
      return;
    }
    setState(() {
      _stepErrors.remove(_currentStep);
      _error = null;
      _completedSteps.add(_currentStep);
      if (_currentStep < 11) _currentStep++;
    });
  }

  void _goBack() {
    if (_currentStep > 0) setState(() { _currentStep--; _error = null; });
  }

  void _goToStep(int step) => setState(() { _currentStep = step; _error = null; });

  // ── Audit ──────────────────────────────────────────────────────────────────
  void _audit(String field, String oldVal, String newVal) {
    if (oldVal == newVal) return;
    _auditBuffer.add(_AuditEntry(
      field:     field,
      oldVal:    oldVal,
      newVal:    newVal,
      changedBy: _changedBy,
      timestamp: DateTime.now(),
    ));
    _isDirty = true;
  }

  // ── Confirm dialog ─────────────────────────────────────────────────────────
  Future<bool?> _showConfirmDialog({
    required String title,
    required String message,
    required String action,
  }) =>
      showCupertinoDialog<bool>(
        context: context,
        builder: (ctx) => CupertinoAlertDialog(
          title:   Text(title),
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(action),
            ),
          ],
        ),
      );

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.systemBackground,
        body: Center(child: CupertinoActivityIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Sticky sidebar stepper ─────────────────────────────────────────
          _WizardStepper(
            currentStep:    _currentStep,
            completedSteps: _completedSteps,
            stepErrors:     _stepErrors,
            stepTitles:     _stepTitles,
            stepIcons:      _stepIcons,
            onStepTap:      _goToStep,
          ),

          // ── Main content ───────────────────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                _TopBar(
                  currentStep:    _currentStep,
                  totalSteps:     _stepTitles.length,
                  title:          _stepTitles[_currentStep],
                  onLoadTemplate: _currentStep == 0 ? _loadTemplate : null,
                  saving:         _saving,
                  onSaveDraft:    () => _saveDraft(),
                ),
                if (_error != null)
                  _Banner(message: _error!,      isError: true,  onDismiss: () => setState(() => _error = null)),
                if (_successMsg != null)
                  _Banner(message: _successMsg!, isError: false, onDismiss: () => setState(() => _successMsg = null)),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStepContent(),
                        const SizedBox(height: 24),
                        _NavBar(
                          currentStep: _currentStep,
                          totalSteps:  _stepTitles.length,
                          onBack:      _goBack,
                          onNext:      _currentStep < 11 ? _goNext : null,
                          onActivate:  _currentStep == 11 ? _activate : null,
                          activating:  _activating,
                          saving:      _saving,
                          onSaveDraft: () => _saveDraft(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent() {
    final oc = () => setState(() {});
    switch (_currentStep) {
      case 0:  return _Step1CompanyProfile(   data: _data, onAudit: _audit, onChanged: oc);
      case 1:  return _Step2Designations(     data: _data, onAudit: _audit, onChanged: oc);
      case 2:  return _Step3TravelZones(      data: _data, onAudit: _audit, onChanged: oc);
      case 3:  return _Step4CityClassification(data: _data, onAudit: _audit, onChanged: oc);
      case 4:  return _Step5AllowanceMatrix(  data: _data, onAudit: _audit, onChanged: oc, onLoadTemplate: _loadTemplate);
      case 5:  return _Step6LodgingBoarding(  data: _data, onAudit: _audit, onChanged: oc);
      case 6:  return _Step7Transport(        data: _data, onAudit: _audit, onChanged: oc);
      case 7:  return _Step8ExpenseTypes(     data: _data, onAudit: _audit, onChanged: oc);
      case 8:  return _Step9ApprovalWorkflow( data: _data, onAudit: _audit, onChanged: oc);
      case 9:  return _Step10SubmissionRules( data: _data, onAudit: _audit, onChanged: oc);
      case 10: return _Step11Summary(         data: _data);
      case 11: return _Step12Activate(        data: _data, onAudit: _audit, onChanged: oc);
      default: return const SizedBox();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sidebar stepper
// ─────────────────────────────────────────────────────────────────────────────

class _WizardStepper extends StatelessWidget {
  final int               currentStep;
  final Set<int>          completedSteps;
  final Map<int, String?> stepErrors;
  final List<String>      stepTitles;
  final List<IconData>    stepIcons;
  final ValueChanged<int> onStepTap;

  const _WizardStepper({
    required this.currentStep,
    required this.completedSteps,
    required this.stepErrors,
    required this.stepTitles,
    required this.stepIcons,
    required this.onStepTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      color: AppColors.sidebarBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Policy Wizard', style: AppTypography.headline.copyWith(color: Colors.white)),
                const SizedBox(height: 2),
                Text('T&E Configuration', style: AppTypography.caption.copyWith(color: Colors.white38)),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: stepTitles.length,
              itemBuilder: (_, i) => _StepTile(
                index:    i,
                title:    stepTitles[i],
                icon:     stepIcons[i],
                isCurrent: i == currentStep,
                isDone:   completedSteps.contains(i),
                hasError: (stepErrors[i] ?? '').isNotEmpty,
                onTap:    () => onStepTap(i),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final int        index;
  final String     title;
  final IconData   icon;
  final bool       isCurrent;
  final bool       isDone;
  final bool       hasError;
  final VoidCallback onTap;

  const _StepTile({
    required this.index,
    required this.title,
    required this.icon,
    required this.isCurrent,
    required this.isDone,
    required this.hasError,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color  textColor;
    final Color  circleColor;
    final Widget circleChild;

    if (hasError) {
      textColor   = AppColors.danger.withOpacity(0.9);
      circleColor = AppColors.danger;
      circleChild = const Icon(CupertinoIcons.exclamationmark, size: 10, color: Colors.white);
    } else if (isDone) {
      textColor   = AppColors.success;
      circleColor = AppColors.success;
      circleChild = const Icon(CupertinoIcons.checkmark, size: 10, color: Colors.white);
    } else if (isCurrent) {
      textColor   = Colors.white;
      circleColor = AppColors.primary;
      circleChild = Text('${index + 1}', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600));
    } else {
      textColor   = Colors.white38;
      circleColor = Colors.white12;
      circleChild = Text('${index + 1}', style: const TextStyle(fontSize: 10, color: Colors.white38));
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          color: isCurrent ? Colors.white12 : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 22, height: 22,
                decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: circleChild,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                    color: textColor,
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

// ─────────────────────────────────────────────────────────────────────────────
// Top bar
// ─────────────────────────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final int          currentStep;
  final int          totalSteps;
  final String       title;
  final VoidCallback? onLoadTemplate;
  final bool         saving;
  final VoidCallback onSaveDraft;

  const _TopBar({
    required this.currentStep,
    required this.totalSteps,
    required this.title,
    this.onLoadTemplate,
    required this.saving,
    required this.onSaveDraft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      color: AppColors.cardBackground,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.separator)),
      ),
      child: Row(
        children: [
          Text(title, style: AppTypography.headline.copyWith(color: AppColors.textPrimary)),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Step ${currentStep + 1} of $totalSteps',
              style: AppTypography.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          ),
          const Spacer(),
          if (onLoadTemplate != null)
            TextButton.icon(
              onPressed: onLoadTemplate,
              icon: const Icon(CupertinoIcons.arrow_down_doc, size: 14, color: AppColors.primary),
              label: const Text('Load Template', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          const SizedBox(width: 4),
          saving
              ? const SizedBox(width: 20, height: 20, child: CupertinoActivityIndicator())
              : TextButton(
                  onPressed: onSaveDraft,
                  child: Text('Save Draft', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Banner (error / success)
// ─────────────────────────────────────────────────────────────────────────────

class _Banner extends StatelessWidget {
  final String       message;
  final bool         isError;
  final VoidCallback onDismiss;

  const _Banner({required this.message, required this.isError, required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      color: isError ? AppColors.danger.withOpacity(0.07) : AppColors.success.withOpacity(0.07),
      child: Row(
        children: [
          Icon(
            isError ? CupertinoIcons.exclamationmark_circle : CupertinoIcons.checkmark_circle,
            size: 16,
            color: isError ? AppColors.danger : AppColors.success,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: AppTypography.footnote.copyWith(color: isError ? AppColors.danger : AppColors.success)),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: Icon(CupertinoIcons.xmark, size: 14, color: isError ? AppColors.danger : AppColors.success),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom nav bar
// ─────────────────────────────────────────────────────────────────────────────

class _NavBar extends StatelessWidget {
  final int          currentStep;
  final int          totalSteps;
  final VoidCallback  onBack;
  final VoidCallback? onNext;
  final VoidCallback? onActivate;
  final bool          activating;
  final bool          saving;
  final VoidCallback  onSaveDraft;

  const _NavBar({
    required this.currentStep,
    required this.totalSteps,
    required this.onBack,
    this.onNext,
    this.onActivate,
    required this.activating,
    required this.saving,
    required this.onSaveDraft,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          if (currentStep > 0)
            OutlinedButton.icon(
              onPressed: onBack,
              icon: const Icon(CupertinoIcons.chevron_left, size: 14),
              label: const Text('Back'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                side: const BorderSide(color: AppColors.separator),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
            ),
          const Spacer(),
          TextButton(
            onPressed: saving ? null : onSaveDraft,
            child: Text('Save Draft', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          if (onNext != null)
            ElevatedButton.icon(
              onPressed: onNext,
              icon: const Icon(CupertinoIcons.chevron_right, size: 14),
              label: const Text('Next'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          if (onActivate != null)
            ElevatedButton.icon(
              onPressed: activating ? null : onActivate,
              icon: activating
                  ? const SizedBox(width: 14, height: 14, child: CupertinoActivityIndicator(color: Colors.white))
                  : const Icon(CupertinoIcons.checkmark_seal_fill, size: 14),
              label: const Text('Activate Policy'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 1 — Company Profile
// ─────────────────────────────────────────────────────────────────────────────

class _Step1CompanyProfile extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step1CompanyProfile({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step1CompanyProfile> createState() => _Step1CompanyProfileState();
}

class _Step1CompanyProfileState extends State<_Step1CompanyProfile> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addrCtrl;
  late final TextEditingController _colorCtrl;
  Color _brandColor = const Color(0xFF2F6F73);

  static Color _hexToColor(String hex) {
    try {
      final h = hex.replaceFirst('#', '').padLeft(6, '0');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl  = TextEditingController(text: widget.data.companyName);
    _addrCtrl  = TextEditingController(text: widget.data.registeredAddress);
    _colorCtrl = TextEditingController(text: widget.data.brandColorHex);
    _brandColor = _hexToColor(widget.data.brandColorHex);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addrCtrl.dispose();
    _colorCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final xFile = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512);
    if (xFile == null) return;
    final bytes = await xFile.readAsBytes();
    widget.onAudit('logo', widget.data.logoFileName ?? '', xFile.name);
    widget.data.logoBytes    = bytes;
    widget.data.logoFileName = xFile.name;
    widget.onChanged();
  }

  void _showColorPalette() {
    const presets = [
      '2F6F73','1F4E5F','0A84FF','34C759',
      'FF9500','FF3B30','AF52DE','FF2D55',
      '5AC8FA','FFCC00','8E8E93','1C1C1E',
    ];
    showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => Container(
        color: AppColors.cardBackground,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose Brand Colour', style: AppTypography.headline),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12, runSpacing: 12,
              children: presets.map((hex) {
                final c = _hexToColor(hex);
                return GestureDetector(
                  onTap: () {
                    _colorCtrl.text = hex;
                    widget.onAudit('brand_color', widget.data.brandColorHex, hex);
                    widget.data.brandColorHex = hex;
                    setState(() => _brandColor = c);
                    widget.onChanged();
                    Navigator.of(ctx).pop();
                  },
                  child: Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.data.brandColorHex == hex ? AppColors.textPrimary : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Company Profile',
      description: 'Basic company information used across all T&E policy documents.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WizField(
            label: 'Company Legal Name *',
            child: TextFormField(
              controller: _nameCtrl,
              decoration: _inputDeco('e.g. PlasmaGen Biomedical Ltd.'),
              onChanged: (v) {
                widget.onAudit('company_name', widget.data.companyName, v);
                widget.data.companyName = v;
                widget.onChanged();
              },
            ),
          ),
          const SizedBox(height: 16),
          _WizField(
            label: 'Registered Address',
            child: TextFormField(
              controller: _addrCtrl,
              maxLines: 3,
              decoration: _inputDeco('Street, City, State, PIN'),
              onChanged: (v) {
                widget.onAudit('registered_address', widget.data.registeredAddress, v);
                widget.data.registeredAddress = v;
                widget.onChanged();
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _WizField(
                  label: 'Industry *',
                  child: DropdownButtonFormField<String>(
                    value: widget.data.industry,
                    decoration: _inputDeco(null),
                    items: const ['Plasma Sourcing', 'Blood Bank', 'Pharma', 'Other']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      widget.onAudit('industry', widget.data.industry, v);
                      widget.data.industry = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _WizField(
                  label: 'Primary Currency',
                  child: DropdownButtonFormField<String>(
                    value: widget.data.currency,
                    decoration: _inputDeco(null),
                    items: const ['INR', 'USD', 'EUR', 'GBP']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) {
                      if (v == null) return;
                      widget.onAudit('currency', widget.data.currency, v);
                      widget.data.currency = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo picker
              Expanded(
                child: _WizField(
                  label: 'Company Logo',
                  child: GestureDetector(
                    onTap: _pickLogo,
                    child: Container(
                      height: 100,
                      decoration: BoxDecoration(
                        color: AppColors.systemBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.inputBorder),
                      ),
                      child: widget.data.logoBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: Image.memory(widget.data.logoBytes!, fit: BoxFit.contain),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(CupertinoIcons.photo, size: 28, color: AppColors.textTertiary),
                                const SizedBox(height: 6),
                                Text('Click to upload', style: AppTypography.caption),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Colour picker
              Expanded(
                child: _WizField(
                  label: 'Primary Brand Colour',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _colorCtrl,
                              decoration: _inputDeco('e.g. 2F6F73').copyWith(prefixText: '#'),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[0-9a-fA-F]')),
                                LengthLimitingTextInputFormatter(6),
                              ],
                              onChanged: (v) {
                                final c = _hexToColor(v);
                                widget.onAudit('brand_color', widget.data.brandColorHex, v);
                                widget.data.brandColorHex = v;
                                setState(() => _brandColor = c);
                                widget.onChanged();
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: _showColorPalette,
                            child: Container(
                              width: 44, height: 44,
                              decoration: BoxDecoration(
                                color: _brandColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.inputBorder, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Tap circle to pick from presets', style: AppTypography.caption),
                    ],
                  ),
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
// Step 2 — Designations
// ─────────────────────────────────────────────────────────────────────────────

class _Step2Designations extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step2Designations({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step2Designations> createState() => _Step2DesignationsState();
}

class _Step2DesignationsState extends State<_Step2Designations> {
  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Designations',
      description: 'Define job grades used for entitlement mapping. Each designation must have a unique numeric level.',
      child: Column(
        children: [
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('Designation Name', style: _headerStyle)),
                Expanded(         child: Text('Level #',          style: _headerStyle)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          ...widget.data.designations.asMap().entries.map((e) =>
            _DesignationRowWidget(
              key:      ValueKey(e.key),
              row:      e.value,
              index:    e.key,
              onAudit:  widget.onAudit,
              onChange: () { widget.onChanged(); setState(() {}); },
              onRemove: () {
                widget.data.designations.removeAt(e.key);
                widget.onChanged();
                setState(() {});
              },
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                widget.data.designations.add(DesignationRow());
                widget.onAudit('designations', '', 'added row');
                widget.onChanged();
                setState(() {});
              },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add Designation', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesignationRowWidget extends StatefulWidget {
  final DesignationRow row;
  final int            index;
  final void Function(String, String, String) onAudit;
  final VoidCallback   onChange;
  final VoidCallback   onRemove;

  const _DesignationRowWidget({super.key, required this.row, required this.index, required this.onAudit, required this.onChange, required this.onRemove});

  @override
  State<_DesignationRowWidget> createState() => _DesignationRowWidgetState();
}

class _DesignationRowWidgetState extends State<_DesignationRowWidget> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _levelCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl  = TextEditingController(text: widget.row.name);
    _levelCtrl = TextEditingController(text: widget.row.level);
  }

  @override
  void dispose() { _nameCtrl.dispose(); _levelCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: widget.index % 2 == 0 ? AppColors.tableHeader.withOpacity(0.5) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: _inlineField(_nameCtrl, 'Designation name', (v) {
              widget.onAudit('designation[${widget.index}].name', widget.row.name, v);
              widget.row.name = v;
              widget.onChange();
            }),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _inlineField(_levelCtrl, '1', (v) {
              widget.onAudit('designation[${widget.index}].level', widget.row.level, v);
              widget.row.level = v;
              widget.onChange();
            }, numeric: true),
          ),
          const SizedBox(width: 8),
          GestureDetector(onTap: widget.onRemove, child: const Icon(CupertinoIcons.minus_circled, size: 20, color: AppColors.danger)),
        ],
      ),
    );
  }

  Widget _inlineField(TextEditingController ctrl, String hint, void Function(String) onChanged, {bool numeric = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: numeric ? TextInputType.number : TextInputType.text,
      inputFormatters: numeric ? [FilteringTextInputFormatter.digitsOnly] : null,
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        border: const OutlineInputBorder(),
        hintText: hint,
        hintStyle: AppTypography.caption,
      ),
      onChanged: onChanged,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 3 — Travel Zones
// ─────────────────────────────────────────────────────────────────────────────

class _Step3TravelZones extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step3TravelZones({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step3TravelZones> createState() => _Step3TravelZonesState();
}

class _Step3TravelZonesState extends State<_Step3TravelZones> {
  late final TextEditingController _hqCtrl;
  late final TextEditingController _exHqCtrl;

  @override
  void initState() {
    super.initState();
    _hqCtrl   = TextEditingController(text: widget.data.hqMaxKm);
    _exHqCtrl = TextEditingController(text: widget.data.exHqMaxKm);
  }

  @override
  void dispose() { _hqCtrl.dispose(); _exHqCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Travel Zones',
      description: 'Define HQ and Ex-HQ radius limits, and named zones with daily km caps.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _WizField(
                  label: 'HQ Max Km *',
                  child: TextField(
                    controller: _hqCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _inputDeco('e.g. 50'),
                    onChanged: (v) {
                      widget.onAudit('hq_max_km', widget.data.hqMaxKm, v);
                      widget.data.hqMaxKm = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _WizField(
                  label: 'Ex-HQ Max Km *',
                  child: TextField(
                    controller: _exHqCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _inputDeco('e.g. 200'),
                    onChanged: (v) {
                      widget.onAudit('ex_hq_max_km', widget.data.exHqMaxKm, v);
                      widget.data.exHqMaxKm = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Zone Definitions', style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('Zone Name',       style: _headerStyle)),
                Expanded(         child: Text('Daily Limit (km)',style: _headerStyle)),
                Expanded(flex: 2, child: Text('Description',     style: _headerStyle)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          ...widget.data.zones.asMap().entries.map((e) =>
            _ZoneRowWidget(
              key:      ValueKey(e.key),
              row:      e.value,
              index:    e.key,
              onAudit:  widget.onAudit,
              onChange: () { widget.onChanged(); setState(() {}); },
              onRemove: () {
                widget.data.zones.removeAt(e.key);
                widget.onChanged();
                setState(() {});
              },
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                widget.data.zones.add(ZoneRow());
                widget.onChanged();
                setState(() {});
              },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add Zone', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneRowWidget extends StatefulWidget {
  final ZoneRow  row;
  final int      index;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  const _ZoneRowWidget({super.key, required this.row, required this.index, required this.onAudit, required this.onChange, required this.onRemove});

  @override
  State<_ZoneRowWidget> createState() => _ZoneRowWidgetState();
}

class _ZoneRowWidgetState extends State<_ZoneRowWidget> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _kmCtrl;
  late final TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.row.name);
    _kmCtrl   = TextEditingController(text: widget.row.dailyLimitKm);
    _descCtrl = TextEditingController(text: widget.row.description);
  }

  @override
  void dispose() { _nameCtrl.dispose(); _kmCtrl.dispose(); _descCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: widget.index % 2 == 0 ? AppColors.tableHeader.withOpacity(0.5) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 2, child: _f(_nameCtrl, 'Local',  (v) { widget.row.name = v;         widget.onChange(); })),
          const SizedBox(width: 8),
          Expanded(         child: _f(_kmCtrl,   '50',     (v) { widget.row.dailyLimitKm = v; widget.onChange(); }, numeric: true)),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: _f(_descCtrl, 'Optional', (v) { widget.row.description = v; widget.onChange(); })),
          const SizedBox(width: 8),
          GestureDetector(onTap: widget.onRemove, child: const Icon(CupertinoIcons.minus_circled, size: 20, color: AppColors.danger)),
        ],
      ),
    );
  }

  Widget _f(TextEditingController ctrl, String hint, void Function(String) onChanged, {bool numeric = false}) =>
    TextField(
      controller: ctrl,
      keyboardType: numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        border: const OutlineInputBorder(),
        hintText: hint,
        hintStyle: AppTypography.caption,
      ),
      onChanged: onChanged,
    );
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 4 — City Classification
// ─────────────────────────────────────────────────────────────────────────────

class _Step4CityClassification extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step4CityClassification({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step4CityClassification> createState() => _Step4CityClassificationState();
}

class _Step4CityClassificationState extends State<_Step4CityClassification> {
  static const _tiers = ['Metro', 'Tier-1', 'Tier-2', 'Tier-3', 'Special'];

  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'City Classification',
      description: 'Classify cities into tiers — Metro / Tier-1 / Tier-2 / Tier-3 / Special.',
      child: Column(
        children: [
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(flex: 3, child: Text('City Name', style: _headerStyle)),
                Expanded(flex: 2, child: Text('Tier',      style: _headerStyle)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          ...widget.data.cityClasses.asMap().entries.map((e) {
            final i   = e.key;
            final row = e.value;
            return Container(
              color: i % 2 == 0 ? AppColors.tableHeader.withOpacity(0.5) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _InlineTextField(
                      key:       ValueKey('city_$i'),
                      initial:   row.cityName,
                      hint:      'City name',
                      onChanged: (v) {
                        widget.onAudit('cityClass[$i].name', row.cityName, v);
                        row.cityName = v;
                        widget.onChanged();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      value: row.tier,
                      isDense: true,
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        border: OutlineInputBorder(),
                      ),
                      items: _tiers.map((t) => DropdownMenuItem(value: t, child: Text(t, style: AppTypography.footnote))).toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        widget.onAudit('cityClass[$i].tier', row.tier, v);
                        row.tier = v;
                        widget.onChanged();
                        setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      widget.data.cityClasses.removeAt(i);
                      widget.onChanged();
                      setState(() {});
                    },
                    child: const Icon(CupertinoIcons.minus_circled, size: 20, color: AppColors.danger),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                widget.data.cityClasses.add(CityClassRow());
                widget.onChanged();
                setState(() {});
              },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add City', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 5 — Allowance Rate Matrix  (tap-to-edit inline DataTable)
// ─────────────────────────────────────────────────────────────────────────────

class _Step5AllowanceMatrix extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;
  final VoidCallback onLoadTemplate;

  const _Step5AllowanceMatrix({
    required this.data,
    required this.onAudit,
    required this.onChanged,
    required this.onLoadTemplate,
  });

  @override
  State<_Step5AllowanceMatrix> createState() => _Step5AllowanceMatrixState();
}

class _Step5AllowanceMatrixState extends State<_Step5AllowanceMatrix> {
  ({int row, String col})? _editingCell;

  static const _cols       = ['designation', 'hqRate', 'exHqRate', 'fuelRatePerKm', 'fuelZones'];
  static const _colLabels  = ['Designation', 'HQ Rate (₹)', 'Ex-HQ Rate (₹)', 'Fuel ₹/km', 'Fuel Zones'];
  static const _colFlexes  = [3, 2, 2, 2, 2];

  String _get(AllowanceRow r, String col) {
    switch (col) {
      case 'designation':   return r.designation;
      case 'hqRate':        return r.hqRate;
      case 'exHqRate':      return r.exHqRate;
      case 'fuelRatePerKm': return r.fuelRatePerKm;
      case 'fuelZones':     return r.fuelZones;
      default:              return '';
    }
  }

  void _set(AllowanceRow r, String col, String v) {
    switch (col) {
      case 'designation':   r.designation   = v; break;
      case 'hqRate':        r.hqRate        = v; break;
      case 'exHqRate':      r.exHqRate      = v; break;
      case 'fuelRatePerKm': r.fuelRatePerKm = v; break;
      case 'fuelZones':     r.fuelZones     = v; break;
    }
  }

  bool _isNumeric(String col) =>
      col == 'hqRate' || col == 'exHqRate' || col == 'fuelRatePerKm';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.data.allowanceRows.isEmpty && widget.data.designations.isNotEmpty) {
        widget.data.allowanceRows = widget.data.designations
            .map((d) => AllowanceRow(designation: d.name))
            .toList();
        widget.onChanged();
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.data.allowanceRows;
    return _StepCard(
      title:       'Allowance Rate Matrix',
      description: 'Daily allowance rates per designation. Tap any cell to edit in-place.',
      action: TextButton.icon(
        onPressed: () {
          widget.onLoadTemplate();
          WidgetsBinding.instance.addPostFrameCallback((_) => setState(() {}));
        },
        icon: const Icon(CupertinoIcons.arrow_down_doc, size: 14, color: AppColors.primary),
        label: const Text('Load from Plasmagen template', style: TextStyle(color: AppColors.primary, fontSize: 13)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            color: AppColors.tableHeader,
            child: Row(
              children: List.generate(_cols.length, (ci) => Expanded(
                flex: _colFlexes[ci],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Text(_colLabels[ci], style: _headerStyle),
                ),
              )),
            ),
          ),
          const Divider(height: 1, color: AppColors.separator),

          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No rows yet. Add designations in Step 2 or tap "Load from Plasmagen template".',
                style: AppTypography.footnote,
                textAlign: TextAlign.center,
              ),
            )
          else
            ...rows.asMap().entries.map((rowEntry) {
              final ri = rowEntry.key;
              final r  = rowEntry.value;
              return Container(
                color: ri % 2 == 0 ? AppColors.tableRowHover.withOpacity(0.4) : Colors.white,
                child: Row(
                  children: List.generate(_cols.length, (ci) {
                    final col       = _cols[ci];
                    final isEditing = _editingCell?.row == ri && _editingCell?.col == col;
                    final val       = _get(r, col);

                    return Expanded(
                      flex: _colFlexes[ci],
                      child: GestureDetector(
                        onTap: () => setState(() => _editingCell = (row: ri, col: col)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: isEditing
                              ? BoxDecoration(
                                  border: Border.all(color: AppColors.primary, width: 2),
                                  borderRadius: BorderRadius.circular(4),
                                )
                              : null,
                          child: isEditing
                              ? _InlineCellField(
                                  initial: val,
                                  numeric: _isNumeric(col),
                                  onSubmit: (v) {
                                    widget.onAudit('allowance[$ri].$col', val, v);
                                    _set(r, col, v);
                                    widget.onChanged();
                                    setState(() => _editingCell = null);
                                  },
                                  onCancel: () => setState(() => _editingCell = null),
                                )
                              : Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Text(
                                    val.isEmpty ? '—' : val,
                                    style: AppTypography.footnote.copyWith(
                                      color: val.isEmpty ? AppColors.textTertiary : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            }),

          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                widget.data.allowanceRows.add(AllowanceRow());
                widget.onChanged();
                setState(() {});
              },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add Row', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 6 — Lodging & Boarding
// ─────────────────────────────────────────────────────────────────────────────

class _Step6LodgingBoarding extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step6LodgingBoarding({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step6LodgingBoarding> createState() => _Step6LodgingBoardingState();
}

class _Step6LodgingBoardingState extends State<_Step6LodgingBoarding> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.data.lodgingRows.isEmpty && widget.data.designations.isNotEmpty) {
        widget.data.lodgingRows = widget.data.designations
            .map((d) => LodgingRow(designation: d.name))
            .toList();
        widget.onChanged();
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Lodging & Boarding',
      description: 'Hotel limits and meal allowances per designation. Metro lodging should be ≥ non-metro (warning if not).',
      child: Column(
        children: [
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('Designation',     style: _headerStyle)),
                Expanded(         child: Text('Metro (₹)',       style: _headerStyle)),
                Expanded(         child: Text('Non-Metro (₹)',   style: _headerStyle)),
                Expanded(         child: Text('Breakfast (₹)',   style: _headerStyle)),
                Expanded(         child: Text('Lunch (₹)',       style: _headerStyle)),
                Expanded(         child: Text('Dinner (₹)',      style: _headerStyle)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          ...widget.data.lodgingRows.asMap().entries.map((e) =>
            _LodgingRowWidget(
              key:      ValueKey(e.key),
              row:      e.value,
              index:    e.key,
              onAudit:  widget.onAudit,
              onChange: () { widget.onChanged(); setState(() {}); },
              onRemove: () {
                widget.data.lodgingRows.removeAt(e.key);
                widget.onChanged();
                setState(() {});
              },
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                widget.data.lodgingRows.add(LodgingRow());
                widget.onChanged();
                setState(() {});
              },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add Row', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LodgingRowWidget extends StatefulWidget {
  final LodgingRow row;
  final int        index;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  const _LodgingRowWidget({super.key, required this.row, required this.index, required this.onAudit, required this.onChange, required this.onRemove});

  @override
  State<_LodgingRowWidget> createState() => _LodgingRowWidgetState();
}

class _LodgingRowWidgetState extends State<_LodgingRowWidget> {
  late final TextEditingController _desigCtrl;
  late final TextEditingController _metroCtrl;
  late final TextEditingController _nmCtrl;
  late final TextEditingController _bfCtrl;
  late final TextEditingController _lunchCtrl;
  late final TextEditingController _dinnerCtrl;

  @override
  void initState() {
    super.initState();
    _desigCtrl  = TextEditingController(text: widget.row.designation);
    _metroCtrl  = TextEditingController(text: widget.row.metroLodging);
    _nmCtrl     = TextEditingController(text: widget.row.nonMetroLodging);
    _bfCtrl     = TextEditingController(text: widget.row.breakfast);
    _lunchCtrl  = TextEditingController(text: widget.row.lunch);
    _dinnerCtrl = TextEditingController(text: widget.row.dinner);
  }

  @override
  void dispose() {
    _desigCtrl.dispose(); _metroCtrl.dispose(); _nmCtrl.dispose();
    _bfCtrl.dispose(); _lunchCtrl.dispose(); _dinnerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: widget.index % 2 == 0 ? AppColors.tableHeader.withOpacity(0.5) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 2, child: _nf(_desigCtrl,  'Designation',  (v) { widget.row.designation     = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(         child: _nf(_metroCtrl,  '2000',         (v) { widget.row.metroLodging    = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(         child: _nf(_nmCtrl,     '1200',         (v) { widget.row.nonMetroLodging = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(         child: _nf(_bfCtrl,     '150',          (v) { widget.row.breakfast       = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(         child: _nf(_lunchCtrl,  '250',          (v) { widget.row.lunch           = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(         child: _nf(_dinnerCtrl, '300',          (v) { widget.row.dinner          = v; widget.onChange(); })),
          const SizedBox(width: 8),
          GestureDetector(onTap: widget.onRemove, child: const Icon(CupertinoIcons.minus_circled, size: 20, color: AppColors.danger)),
        ],
      ),
    );
  }

  Widget _nf(TextEditingController ctrl, String hint, void Function(String) cb) =>
    TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: AppTypography.caption.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        border: const OutlineInputBorder(),
        hintText: hint, hintStyle: AppTypography.caption,
      ),
      onChanged: cb,
    );
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 7 — Transport Rules
// ─────────────────────────────────────────────────────────────────────────────

class _Step7Transport extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step7Transport({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step7Transport> createState() => _Step7TransportState();
}

class _Step7TransportState extends State<_Step7Transport> {
  static const _modes   = ['Own Car', 'Company Car', 'Public', 'Taxi/Cab', 'Bike', 'Auto'];
  static const _classes = ['Economy', 'Business', 'Any'];

  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Transport Rules',
      description: 'Define transport modes, reimbursement rates per km, and class entitlements.',
      child: Column(
        children: [
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('Mode',             style: _headerStyle)),
                Expanded(         child: Text('Rate/km (₹)',      style: _headerStyle)),
                Expanded(flex: 2, child: Text('Class Entitlement',style: _headerStyle)),
                SizedBox(width: 60, child: Text('Active',         style: _headerStyle)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          ...widget.data.transportRows.asMap().entries.map((e) {
            final i   = e.key;
            final row = e.value;
            return _TransportRowWidget(
              key:      ValueKey(i),
              row:      row,
              index:    i,
              modes:    _modes,
              classes:  _classes,
              onAudit:  widget.onAudit,
              onChange: () { widget.onChanged(); setState(() {}); },
              onRemove: () {
                widget.data.transportRows.removeAt(i);
                widget.onChanged();
                setState(() {});
              },
            );
          }),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                widget.data.transportRows.add(TransportRow());
                widget.onChanged();
                setState(() {});
              },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add Mode', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransportRowWidget extends StatefulWidget {
  final TransportRow row;
  final int          index;
  final List<String> modes;
  final List<String> classes;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  const _TransportRowWidget({super.key, required this.row, required this.index, required this.modes, required this.classes, required this.onAudit, required this.onChange, required this.onRemove});

  @override
  State<_TransportRowWidget> createState() => _TransportRowWidgetState();
}

class _TransportRowWidgetState extends State<_TransportRowWidget> {
  late final TextEditingController _rateCtrl;

  @override
  void initState() { super.initState(); _rateCtrl = TextEditingController(text: widget.row.ratePerKm); }

  @override
  void dispose() { _rateCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final i   = widget.index;
    return Container(
      color: i % 2 == 0 ? AppColors.tableHeader.withOpacity(0.5) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String>(
              value: widget.modes.contains(row.mode) ? row.mode : widget.modes.first,
              isDense: true,
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6), border: OutlineInputBorder()),
              items: widget.modes.map((m) => DropdownMenuItem(value: m, child: Text(m, style: AppTypography.footnote))).toList(),
              onChanged: (v) { if (v != null) { row.mode = v; widget.onChange(); setState(() {}); } },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _rateCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6), border: OutlineInputBorder(), hintText: '5'),
              onChanged: (v) { row.ratePerKm = v; widget.onChange(); },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<String>(
              value: widget.classes.contains(row.classEntitlement) ? row.classEntitlement : widget.classes.first,
              isDense: true,
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6), border: OutlineInputBorder()),
              items: widget.classes.map((c) => DropdownMenuItem(value: c, child: Text(c, style: AppTypography.footnote))).toList(),
              onChanged: (v) { if (v != null) { row.classEntitlement = v; widget.onChange(); setState(() {}); } },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: Switch(
              value: row.isActive,
              activeColor: AppColors.success,
              onChanged: (v) { row.isActive = v; widget.onChange(); setState(() {}); },
            ),
          ),
          GestureDetector(onTap: widget.onRemove, child: const Icon(CupertinoIcons.minus_circled, size: 20, color: AppColors.danger)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 8 — Expense Types
// ─────────────────────────────────────────────────────────────────────────────

class _Step8ExpenseTypes extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step8ExpenseTypes({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step8ExpenseTypes> createState() => _Step8ExpenseTypesState();
}

class _Step8ExpenseTypesState extends State<_Step8ExpenseTypes> {
  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Expense Types',
      description: 'Define custom T&E expense categories with limits and receipt rules.',
      child: Column(
        children: [
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(         child: Text('Code',     style: _headerStyle)),
                Expanded(flex: 2, child: Text('Name',     style: _headerStyle)),
                Expanded(         child: Text('Max (₹)',  style: _headerStyle)),
                SizedBox(width: 80,  child: Text('Receipt', style: _headerStyle)),
                SizedBox(width: 60,  child: Text('Active',  style: _headerStyle)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          ...widget.data.expenseTypes.asMap().entries.map((e) =>
            _ExpenseTypeRowWidget(
              key:      ValueKey(e.key),
              row:      e.value,
              index:    e.key,
              onAudit:  widget.onAudit,
              onChange: () { widget.onChanged(); setState(() {}); },
              onRemove: () { widget.data.expenseTypes.removeAt(e.key); widget.onChanged(); setState(() {}); },
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () { widget.data.expenseTypes.add(ExpenseTypeRow()); widget.onChanged(); setState(() {}); },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add Expense Type', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseTypeRowWidget extends StatefulWidget {
  final ExpenseTypeRow row;
  final int            index;
  final void Function(String, String, String) onAudit;
  final VoidCallback   onChange;
  final VoidCallback   onRemove;

  const _ExpenseTypeRowWidget({super.key, required this.row, required this.index, required this.onAudit, required this.onChange, required this.onRemove});

  @override
  State<_ExpenseTypeRowWidget> createState() => _ExpenseTypeRowWidgetState();
}

class _ExpenseTypeRowWidgetState extends State<_ExpenseTypeRowWidget> {
  late final TextEditingController _codeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _maxCtrl;

  @override
  void initState() {
    super.initState();
    _codeCtrl = TextEditingController(text: widget.row.code);
    _nameCtrl = TextEditingController(text: widget.row.name);
    _maxCtrl  = TextEditingController(text: widget.row.maxAmount);
  }

  @override
  void dispose() { _codeCtrl.dispose(); _nameCtrl.dispose(); _maxCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final i   = widget.index;
    return Container(
      color: i % 2 == 0 ? AppColors.tableHeader.withOpacity(0.5) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(         child: _f(_codeCtrl, 'DA',  (v) { row.code = v; widget.onChange(); })),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: _f(_nameCtrl, 'Daily Allowance', (v) { row.name = v; widget.onChange(); })),
          const SizedBox(width: 8),
          Expanded(         child: _f(_maxCtrl,  '500', (v) { row.maxAmount = v; widget.onChange(); })),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Switch(
              value: row.receiptRequired,
              activeColor: AppColors.primary,
              onChanged: (v) { row.receiptRequired = v; widget.onChange(); setState(() {}); },
            ),
          ),
          SizedBox(
            width: 60,
            child: Switch(
              value: row.isActive,
              activeColor: AppColors.success,
              onChanged: (v) { row.isActive = v; widget.onChange(); setState(() {}); },
            ),
          ),
          GestureDetector(onTap: widget.onRemove, child: const Icon(CupertinoIcons.minus_circled, size: 20, color: AppColors.danger)),
        ],
      ),
    );
  }

  Widget _f(TextEditingController ctrl, String hint, void Function(String) cb) =>
    TextField(
      controller: ctrl,
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), border: const OutlineInputBorder(), hintText: hint, hintStyle: AppTypography.caption),
      onChanged: cb,
    );
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 9 — Approval Workflow
// ─────────────────────────────────────────────────────────────────────────────

class _Step9ApprovalWorkflow extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step9ApprovalWorkflow({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step9ApprovalWorkflow> createState() => _Step9ApprovalWorkflowState();
}

class _Step9ApprovalWorkflowState extends State<_Step9ApprovalWorkflow> {
  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Approval Workflow',
      description: 'Multi-level approval chain by amount band. Each band must have at least a Level 1 approver role.',
      child: Column(
        children: [
          Container(
            color: AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(flex: 2, child: Text('Expense Type',  style: _headerStyle)),
                Expanded(         child: Text('From (₹)',      style: _headerStyle)),
                Expanded(         child: Text('To (₹)',        style: _headerStyle)),
                Expanded(flex: 2, child: Text('Level 1 Role *',style: _headerStyle)),
                Expanded(flex: 2, child: Text('Level 2 Role',  style: _headerStyle)),
                const SizedBox(width: 32),
              ],
            ),
          ),
          ...widget.data.approvalWorkflows.asMap().entries.map((e) =>
            _ApprovalRowWidget(
              key:      ValueKey(e.key),
              row:      e.value,
              index:    e.key,
              onAudit:  widget.onAudit,
              onChange: () { widget.onChanged(); setState(() {}); },
              onRemove: () { widget.data.approvalWorkflows.removeAt(e.key); widget.onChanged(); setState(() {}); },
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () { widget.data.approvalWorkflows.add(ApprovalWorkflowRow()); widget.onChanged(); setState(() {}); },
              icon: const Icon(CupertinoIcons.add_circled, size: 16, color: AppColors.primary),
              label: const Text('Add Band', style: TextStyle(color: AppColors.primary, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovalRowWidget extends StatefulWidget {
  final ApprovalWorkflowRow row;
  final int                 index;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  const _ApprovalRowWidget({super.key, required this.row, required this.index, required this.onAudit, required this.onChange, required this.onRemove});

  @override
  State<_ApprovalRowWidget> createState() => _ApprovalRowWidgetState();
}

class _ApprovalRowWidgetState extends State<_ApprovalRowWidget> {
  late final TextEditingController _typeCtrl;
  late final TextEditingController _fromCtrl;
  late final TextEditingController _toCtrl;
  late final TextEditingController _l1Ctrl;
  late final TextEditingController _l2Ctrl;

  @override
  void initState() {
    super.initState();
    final row = widget.row;
    _typeCtrl = TextEditingController(text: row.expenseTypeCode);
    _fromCtrl = TextEditingController(text: row.amountFrom);
    _toCtrl   = TextEditingController(text: row.amountTo);
    _l1Ctrl   = TextEditingController(text: row.level1Role);
    _l2Ctrl   = TextEditingController(text: row.level2Role);
  }

  @override
  void dispose() { _typeCtrl.dispose(); _fromCtrl.dispose(); _toCtrl.dispose(); _l1Ctrl.dispose(); _l2Ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final i   = widget.index;
    return Container(
      color: i % 2 == 0 ? AppColors.tableHeader.withOpacity(0.5) : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 2, child: _f(_typeCtrl, 'ALL', (v) { row.expenseTypeCode = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(         child: _f(_fromCtrl, '0',   (v) { row.amountFrom = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(         child: _f(_toCtrl,   '10000', (v) { row.amountTo = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(flex: 2, child: _f(_l1Ctrl,   'Manager', (v) { row.level1Role = v; widget.onChange(); })),
          const SizedBox(width: 4),
          Expanded(flex: 2, child: _f(_l2Ctrl,   'Optional', (v) { row.level2Role = v; widget.onChange(); })),
          const SizedBox(width: 8),
          GestureDetector(onTap: widget.onRemove, child: const Icon(CupertinoIcons.minus_circled, size: 20, color: AppColors.danger)),
        ],
      ),
    );
  }

  Widget _f(TextEditingController ctrl, String hint, void Function(String) cb) =>
    TextField(
      controller: ctrl,
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), border: const OutlineInputBorder(), hintText: hint, hintStyle: AppTypography.caption),
      onChanged: cb,
    );
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 10 — Submission Rules
// ─────────────────────────────────────────────────────────────────────────────

class _Step10SubmissionRules extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step10SubmissionRules({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step10SubmissionRules> createState() => _Step10SubmissionRulesState();
}

class _Step10SubmissionRulesState extends State<_Step10SubmissionRules> {
  late final TextEditingController _deadlineCtrl;
  late final TextEditingController _cutoffCtrl;

  @override
  void initState() {
    super.initState();
    _deadlineCtrl = TextEditingController(text: widget.data.submissionDeadlineDays);
    _cutoffCtrl   = TextEditingController(text: widget.data.cutoffDate);
  }

  @override
  void dispose() { _deadlineCtrl.dispose(); _cutoffCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Submission Rules',
      description: 'Define claim submission deadlines and payroll cut-off windows.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _WizField(
                  label: 'Submission Deadline (days after trip end)',
                  child: TextField(
                    controller: _deadlineCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: _inputDeco('e.g. 30'),
                    onChanged: (v) {
                      widget.onAudit('submission_deadline_days', widget.data.submissionDeadlineDays, v);
                      widget.data.submissionDeadlineDays = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: _WizField(
                  label: 'Payroll Cut-off Date (day of month, 1–28)',
                  child: TextField(
                    controller: _cutoffCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                    decoration: _inputDeco('e.g. 25'),
                    onChanged: (v) {
                      widget.onAudit('cutoff_date', widget.data.cutoffDate, v);
                      widget.data.cutoffDate = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                const Icon(CupertinoIcons.info_circle, size: 16, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Employees must submit claims within ${widget.data.submissionDeadlineDays.isEmpty ? "N" : widget.data.submissionDeadlineDays} days '
                    'of trip end. Payroll runs on day ${widget.data.cutoffDate.isEmpty ? "N" : widget.data.cutoffDate} of each month.',
                    style: AppTypography.footnote.copyWith(color: AppColors.primary),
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
// Step 11 — Policy Summary (read-only)
// ─────────────────────────────────────────────────────────────────────────────

class _Step11Summary extends StatelessWidget {
  final PolicyWizardData data;

  const _Step11Summary({required this.data});

  @override
  Widget build(BuildContext context) {
    return _StepCard(
      title:       'Policy Summary',
      description: 'Review all configuration before activating. Go back to any step to make changes.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummarySection(
            title: '1. Company Profile',
            rows: [
              _SummaryRow('Company Name',  data.companyName.isEmpty  ? '—' : data.companyName),
              _SummaryRow('Industry',      data.industry),
              _SummaryRow('Currency',      data.currency),
              _SummaryRow('Brand Colour',  '#${data.brandColorHex}'),
            ],
          ),
          _SummarySection(
            title: '2. Designations (${data.designations.length})',
            rows: data.designations.map((d) => _SummaryRow(d.name, 'Level ${d.level}')).toList(),
          ),
          _SummarySection(
            title: '3. Travel Zones',
            rows: [
              _SummaryRow('HQ Max',    '${data.hqMaxKm} km'),
              _SummaryRow('Ex-HQ Max', '${data.exHqMaxKm} km'),
              ...data.zones.map((z) => _SummaryRow(z.name, '${z.dailyLimitKm} km/day')),
            ],
          ),
          _SummarySection(
            title: '4. City Classifications (${data.cityClasses.length})',
            rows: data.cityClasses.map((c) => _SummaryRow(c.cityName, c.tier)).toList(),
          ),
          _SummarySection(
            title: '5. Allowance Matrix (${data.allowanceRows.length} rows)',
            rows: data.allowanceRows.map((r) =>
              _SummaryRow(r.designation, 'HQ ₹${r.hqRate} / Ex-HQ ₹${r.exHqRate} / Fuel ₹${r.fuelRatePerKm}/km'),
            ).toList(),
          ),
          _SummarySection(
            title: '6. Lodging & Boarding (${data.lodgingRows.length} rows)',
            rows: data.lodgingRows.map((r) =>
              _SummaryRow(r.designation, 'Metro ₹${r.metroLodging} / Non-Metro ₹${r.nonMetroLodging}'),
            ).toList(),
          ),
          _SummarySection(
            title: '7. Transport (${data.transportRows.length} modes)',
            rows: data.transportRows.map((r) => _SummaryRow(r.mode, '₹${r.ratePerKm}/km — ${r.classEntitlement}')).toList(),
          ),
          _SummarySection(
            title: '8. Expense Types (${data.expenseTypes.length})',
            rows: data.expenseTypes.map((e) => _SummaryRow('${e.code} — ${e.name}', 'Max ₹${e.maxAmount}')).toList(),
          ),
          _SummarySection(
            title: '9. Approval Workflow (${data.approvalWorkflows.length} bands)',
            rows: data.approvalWorkflows.map((w) =>
              _SummaryRow('₹${w.amountFrom}–₹${w.amountTo}', 'L1: ${w.level1Role}${w.level2Role.isNotEmpty ? " / L2: ${w.level2Role}" : ""}'),
            ).toList(),
          ),
          _SummarySection(
            title: '10. Submission Rules',
            rows: [
              _SummaryRow('Deadline',       '${data.submissionDeadlineDays} days after trip'),
              _SummaryRow('Payroll Cut-off', 'Day ${data.cutoffDate} of month'),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummarySection extends StatelessWidget {
  final String        title;
  final List<_SummaryRow> rows;

  const _SummarySection({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          ...rows.map((r) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                const SizedBox(width: 12),
                Expanded(flex: 2, child: Text(r.label, style: AppTypography.footnote)),
                Expanded(flex: 3, child: Text(r.value, style: AppTypography.footnote.copyWith(color: AppColors.textPrimary))),
              ],
            ),
          )),
        ],
      ),
    );
  }
}

class _SummaryRow {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);
}

// ─────────────────────────────────────────────────────────────────────────────
// Step 12 — Activate
// ─────────────────────────────────────────────────────────────────────────────

class _Step12Activate extends StatefulWidget {
  final PolicyWizardData data;
  final void Function(String, String, String) onAudit;
  final VoidCallback onChanged;

  const _Step12Activate({required this.data, required this.onAudit, required this.onChanged});

  @override
  State<_Step12Activate> createState() => _Step12ActivateState();
}

class _Step12ActivateState extends State<_Step12Activate> {
  late final TextEditingController _notesCtrl;

  @override
  void initState() { super.initState(); _notesCtrl = TextEditingController(text: widget.data.versionNotes); }

  @override
  void dispose() { _notesCtrl.dispose(); super.dispose(); }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.data.effectiveDate ?? today,
      firstDate:   today,
      lastDate:    DateTime(today.year + 5),
    );
    if (picked == null) return;
    final old = widget.data.effectiveDate?.toIso8601String() ?? '';
    widget.onAudit('effective_date', old, picked.toIso8601String());
    widget.data.effectiveDate = picked;
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = widget.data.effectiveDate != null
        ? DateFormat('dd MMM yyyy').format(widget.data.effectiveDate!)
        : 'Select date';

    return _StepCard(
      title:       'Activate Policy',
      description: 'Set the effective date and optional version notes. Once activated, this version is immutable.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WizField(
            label: 'Effective Date *',
            child: GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: widget.data.effectiveDate == null ? AppColors.inputBorder : AppColors.primary),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.calendar,
                      size: 16,
                      color: widget.data.effectiveDate != null ? AppColors.primary : AppColors.textTertiary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      dateStr,
                      style: AppTypography.body.copyWith(
                        color: widget.data.effectiveDate != null ? AppColors.textPrimary : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          _WizField(
            label: 'Version Notes (optional)',
            child: TextFormField(
              controller: _notesCtrl,
              maxLines: 4,
              decoration: _inputDeco('e.g. Initial policy rollout for FY 2026–27'),
              onChanged: (v) {
                widget.onAudit('version_notes', widget.data.versionNotes, v);
                widget.data.versionNotes = v;
                widget.onChanged();
              },
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.warning.withOpacity(0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(CupertinoIcons.exclamationmark_triangle, size: 18, color: AppColors.warning),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Activating this policy will make it immediately live for all users under this company. '
                    'The current active version (if any) will be archived. '
                    'You will not be able to edit this version after activation — future changes will create a new draft.',
                    style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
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
// Policy Active Screen  (navigate here after successful activation)
// ─────────────────────────────────────────────────────────────────────────────

class PolicyActiveScreen extends StatelessWidget {
  final String version;
  final String effectiveDate;

  const PolicyActiveScreen({
    super.key,
    required this.version,
    required this.effectiveDate,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Center(
        child: Container(
          width: 480,
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.separator),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(CupertinoIcons.checkmark_seal_fill, size: 36, color: AppColors.success),
              ),
              const SizedBox(height: 24),
              Text('Policy Activated', style: AppTypography.title2),
              const SizedBox(height: 8),
              Text(
                'Version $version is now live for all users in this company.',
                style: AppTypography.subheadline,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.systemBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text('Version', style: AppTypography.caption),
                        Text('v$version', style: AppTypography.title3.copyWith(color: AppColors.primary)),
                      ],
                    ),
                    Container(width: 1, height: 36, color: AppColors.separator),
                    Column(
                      children: [
                        Text('Effective From', style: AppTypography.caption),
                        Text(effectiveDate, style: AppTypography.title3.copyWith(color: AppColors.primary)),
                      ],
                    ),
                    Container(width: 1, height: 36, color: AppColors.separator),
                    Column(
                      children: [
                        Text('Status', style: AppTypography.caption),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.success.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('ACTIVE', style: AppTypography.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.goNamed('tePolicy'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('View Policy Configuration'),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.goNamed('dashboard'),
                child: Text('Back to Dashboard', style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared helper widgets
// ─────────────────────────────────────────────────────────────────────────────

/// White card container for each step.
class _StepCard extends StatelessWidget {
  final String   title;
  final String   description;
  final Widget   child;
  final Widget?  action;

  const _StepCard({
    required this.title,
    required this.description,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.separator),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.title3),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(description, style: AppTypography.footnote),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[const SizedBox(width: 16), action!],
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: AppColors.separator),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// Label + field pair.
class _WizField extends StatelessWidget {
  final String label;
  final Widget child;

  const _WizField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      const SizedBox(height: 6),
      child,
    ],
  );
}

/// Stateful TextField for inline table rows (manages its own controller).
class _InlineTextField extends StatefulWidget {
  final String   initial;
  final String   hint;
  final bool     numeric;
  final void Function(String) onChanged;

  const _InlineTextField({
    super.key,
    required this.initial,
    required this.hint,
    this.numeric = false,
    required this.onChanged,
  });

  @override
  State<_InlineTextField> createState() => _InlineTextFieldState();
}

class _InlineTextFieldState extends State<_InlineTextField> {
  late final TextEditingController _ctrl;

  @override
  void initState() { super.initState(); _ctrl = TextEditingController(text: widget.initial); }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _ctrl,
    keyboardType: widget.numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
    style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
    decoration: InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      border: const OutlineInputBorder(),
      hintText: widget.hint,
      hintStyle: AppTypography.caption,
    ),
    onChanged: widget.onChanged,
  );
}

/// Auto-focused cell field for DataTable tap-to-edit (Step 5).
/// Submits on Enter or focus loss.
class _InlineCellField extends StatefulWidget {
  final String   initial;
  final bool     numeric;
  final void Function(String) onSubmit;
  final VoidCallback           onCancel;

  const _InlineCellField({
    required this.initial,
    required this.numeric,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  State<_InlineCellField> createState() => _InlineCellFieldState();
}

class _InlineCellFieldState extends State<_InlineCellField> {
  late final TextEditingController _ctrl;
  late final FocusNode             _focus;

  @override
  void initState() {
    super.initState();
    _ctrl  = TextEditingController(text: widget.initial);
    _focus = FocusNode();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
    _focus.addListener(() { if (!_focus.hasFocus) widget.onSubmit(_ctrl.text); });
  }

  @override
  void dispose() { _ctrl.dispose(); _focus.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _ctrl,
    focusNode:  _focus,
    autofocus:  true,
    keyboardType: widget.numeric ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
    style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
    decoration: const InputDecoration(
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      border: InputBorder.none,
    ),
    onSubmitted: widget.onSubmit,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

InputDecoration _inputDeco(String? hint) => InputDecoration(
  hintText: hint,
  hintStyle: AppTypography.caption,
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  border:         OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
  enabledBorder:  OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide:   const BorderSide(color: AppColors.inputBorder),
  ),
  focusedBorder:  OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide:   const BorderSide(color: AppColors.primary, width: 2),
  ),
  filled:    true,
  fillColor: Colors.white,
);

const TextStyle _headerStyle = TextStyle(
  fontSize:   12,
  fontWeight: FontWeight.w700,
  color:      AppColors.textPrimary,
);
