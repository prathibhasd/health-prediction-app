import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Column widths ──────────────────────────────────────────────────────────────
const double _kSlNo    = 52;
const double _kEmp     = 160;
const double _kRole    = 130;
const double _kCities  = 210;
const double _kState   = 130;
const double _kCountry = 110;
const double _kAct     = 60;
const double _kTableW  =
    _kSlNo + _kEmp + _kRole + _kCities + _kState + _kCountry + _kAct + 32;

/// Company Admin (role_id = 2) — Work Location Mapping screen.
class WorkLocationMappingPage extends StatefulWidget {
  const WorkLocationMappingPage({super.key});

  @override
  State<WorkLocationMappingPage> createState() =>
      _WorkLocationMappingPageState();
}

class _WorkLocationMappingPageState extends State<WorkLocationMappingPage> {
  List<_WlmRow> _rows    = [];
  bool          _loading = true;
  String?       _error;
  String?       _successMsg;

  final int _pageSize = 10;
  int       _page     = 1;

  @override
  void initState() {
    super.initState();
    _loadMappings();
  }

  Future<void> _loadMappings() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.get(UrlApi.workLocationMappings);
    if (!mounted) return;
    if (res['success'] == true) {
      final raw = res['data'];
      setState(() {
        _rows    = (raw is List ? raw : <dynamic>[])
            .map((e) => _WlmRow.fromJson(e as Map<String, dynamic>))
            .toList();
        _page    = 1;
        _loading = false;
      });
    } else {
      setState(() {
        _error   = res['error']?.toString() ?? 'Failed to load mappings';
        _loading = false;
      });
    }
  }

  Future<void> _openAddDialog() async {
    final added = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _AddWlmDialog(),
    );
    if (added == true && mounted) {
      setState(() => _successMsg = 'Work location mapping added successfully.');
      _loadMappings();
    }
  }

  List<_WlmRow> get _paginated {
    final start = (_page - 1) * _pageSize;
    final end   = (start + _pageSize).clamp(0, _rows.length);
    if (start >= _rows.length) return [];
    return _rows.sublist(start, end);
  }

  int get _totalPages => (_rows.length / _pageSize).ceil().clamp(1, 999);

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 700;
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 12),
              if (_successMsg != null) ...[
                _buildBanner(
                  msg:     _successMsg!,
                  bg:      const Color(0xFFDCFCE7),
                  border:  const Color(0xFF86EFAC),
                  icon:    CupertinoIcons.checkmark_circle_fill,
                  color:   const Color(0xFF166534),
                  onClose: () => setState(() => _successMsg = null),
                ),
                const SizedBox(height: 12),
              ],
              if (_error != null) ...[
                _buildBanner(
                  msg:     _error!,
                  bg:      const Color(0xFFFFE4E4),
                  border:  const Color(0xFFFCA5A5),
                  icon:    CupertinoIcons.exclamationmark_circle_fill,
                  color:   AppColors.danger,
                  onClose: () => setState(() => _error = null),
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: _loading
                    ? const Center(
                        child: CupertinoActivityIndicator(radius: 14))
                    : isWide
                        ? _buildTableCard()
                        : _buildCardList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Work Location Mapping',
                  style: AppTypography.title1.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  'Manage Employee Work Location Assignments',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          _AddBtn(onTap: _openAddDialog),
        ],
      );

  // ── Banner ────────────────────────────────────────────────────────────────

  Widget _buildBanner({
    required String      msg,
    required Color       bg,
    required Color       border,
    required IconData    icon,
    required Color       color,
    required VoidCallback onClose,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color:        bg,
          borderRadius: BorderRadius.circular(10),
          border:       Border.all(color: border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(msg,
                  style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      color:      color,
                      fontWeight: FontWeight.w500)),
            ),
            GestureDetector(
              onTap: onClose,
              child: Icon(CupertinoIcons.xmark, size: 14, color: color),
            ),
          ],
        ),
      );

  // ── Table ─────────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    final rows       = _paginated;
    final totalPages = _totalPages;

    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Text(
                  '${_rows.length} record${_rows.length == 1 ? '' : 's'}',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5),
          Expanded(
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: _kTableW,
                  child: Column(
                    children: [
                      _buildTableHeader(),
                      if (rows.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 36),
                          child: Center(
                            child: Text(
                              'No data available in table',
                              style: AppTypography.subheadline
                                  .copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...rows.asMap().entries
                            .map((e) => _buildTableRow(e.key, e.value)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_rows.length > _pageSize) _buildPagination(totalPages),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    const hStyle = TextStyle(
      fontFamily: '.SF Pro Text',
      fontSize:   12,
      fontWeight: FontWeight.w700,
      color:      AppColors.textSecondary,
    );
    return Container(
      color: const Color(0xFFF8F9FA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: const Row(
        children: [
          SizedBox(width: _kSlNo,    child: Text('Sl No',   style: hStyle)),
          SizedBox(width: _kEmp,     child: Text('Employee', style: hStyle)),
          SizedBox(width: _kRole,    child: Text('Role',     style: hStyle)),
          SizedBox(width: _kCities,  child: Text('Cities',   style: hStyle)),
          SizedBox(width: _kState,   child: Text('State',    style: hStyle)),
          SizedBox(width: _kCountry, child: Text('Country',  style: hStyle)),
          SizedBox(width: _kAct,     child: Text('Actions',  style: hStyle)),
        ],
      ),
    );
  }

  Widget _buildTableRow(int idx, _WlmRow row) {
    final slNo   = (_page - 1) * _pageSize + idx + 1;
    final isEven = idx.isEven;
    return Container(
      color: isEven ? Colors.white : const Color(0xFFFAFAFA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: _kSlNo,
              child: _cell('$slNo', bold: true)),
          SizedBox(width: _kEmp,
              child: _cell(row.employeeName ?? '—', bold: true)),
          SizedBox(width: _kRole,
              child: _cell(row.employeeRole ?? '—')),
          SizedBox(
            width: _kCities,
            child: row.cities.isEmpty
                ? _cell('—')
                : Wrap(
                    spacing:    4,
                    runSpacing: 4,
                    children: [
                      ...row.cities.take(3).map((c) => _CityPill(name: c)),
                      if (row.cities.length > 3)
                        _CityPill(
                          name:  '+${row.cities.length - 3}',
                          muted: true,
                        ),
                    ],
                  ),
          ),
          SizedBox(width: _kState,
              child: _cell(row.stateName ?? '—')),
          SizedBox(width: _kCountry,
              child: _cell(row.countryName ?? '—')),
          const SizedBox(width: _kAct, child: _GearBtn()),
        ],
      ),
    );
  }

  Widget _buildPagination(int totalPages) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        border:
            Border(top: BorderSide(color: AppColors.separator, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Page $_page of $totalPages  ·  ${_rows.length} total',
            style: AppTypography.caption
                .copyWith(color: AppColors.textTertiary),
          ),
          Row(
            children: [
              _PagBtn(
                label:   'Previous',
                icon:    CupertinoIcons.chevron_left,
                enabled: _page > 1,
                onTap:   () => setState(() => _page--),
              ),
              const SizedBox(width: 6),
              _PagBtn(
                label:   'Next',
                icon:    CupertinoIcons.chevron_right,
                enabled: _page < totalPages,
                onTap:   () => setState(() => _page++),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Card list (mobile) ────────────────────────────────────────────────────

  Widget _buildCardList() {
    if (_rows.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.map_pin_ellipse,
                size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              'No work location mappings found',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: _rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _MobileCard(row: _rows[i]),
    );
  }

  Widget _cell(String v, {bool bold = false}) => Text(
        v,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize:   13,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color:      AppColors.textPrimary,
        ),
      );
}

// ── Data model ────────────────────────────────────────────────────────────────

class _WlmRow {
  final int          id;
  final String?      employeeName;
  final String?      employeeRole;
  final List<String> cities;
  final String?      stateName;
  final String?      countryName;
  final DateTime     createdAt;

  const _WlmRow({
    required this.id,
    this.employeeName,
    this.employeeRole,
    required this.cities,
    this.stateName,
    this.countryName,
    required this.createdAt,
  });

  factory _WlmRow.fromJson(Map<String, dynamic> j) {
    List<String> parsedCities = [];
    final raw = j['cities'];
    if (raw is List) {
      parsedCities = raw
          .map((c) => (c as Map<String, dynamic>)['name']?.toString() ?? '')
          .where((n) => n.isNotEmpty)
          .toList();
    } else if (raw is String && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List;
        parsedCities = list
            .map((c) =>
                (c as Map<String, dynamic>)['name']?.toString() ?? '')
            .where((n) => n.isNotEmpty)
            .toList();
      } catch (_) {}
    }
    return _WlmRow(
      id:           (j['id'] as num).toInt(),
      employeeName: j['employee_name']?.toString(),
      employeeRole: j['employee_role_name']?.toString(),
      cities:       parsedCities,
      stateName:    j['state_name']?.toString(),
      countryName:  j['country_name']?.toString(),
      createdAt:    DateTime.tryParse(j['created_at']?.toString() ?? '') ??
                    DateTime.now(),
    );
  }

  String get formattedDate => DateFormat('dd MMM yyyy').format(createdAt);
}

// ── Dropdown options ──────────────────────────────────────────────────────────

class _RoleOpt {
  final int    id;
  final String name;
  const _RoleOpt({required this.id, required this.name});
  factory _RoleOpt.fromJson(Map<String, dynamic> j) => _RoleOpt(
        id:   (j['id'] as num).toInt(),
        name: j['name']?.toString() ?? '',
      );
  @override
  bool operator ==(Object o) => o is _RoleOpt && o.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _UserOpt {
  final int    id;
  final String name;
  final String roleName;
  const _UserOpt({required this.id, required this.name, required this.roleName});
  factory _UserOpt.fromJson(Map<String, dynamic> j) => _UserOpt(
        id:       j['id'] is int
            ? j['id']
            : int.tryParse(j['id'].toString()) ?? 0,
        name:     (j['name'] ?? j['full_name'] ?? '').toString(),
        roleName: (j['role_name'] ?? '').toString(),
      );
  @override
  bool operator ==(Object o) => o is _UserOpt && o.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _CountryOpt {
  final int    id;
  final String name;
  const _CountryOpt({required this.id, required this.name});
  factory _CountryOpt.fromJson(Map<String, dynamic> j) => _CountryOpt(
        id:   (j['id'] as num).toInt(),
        name: j['name']?.toString() ?? '',
      );
  @override
  bool operator ==(Object o) => o is _CountryOpt && o.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _StateOpt {
  final int    id;
  final String name; // from state_name column
  const _StateOpt({required this.id, required this.name});
  factory _StateOpt.fromJson(Map<String, dynamic> j) => _StateOpt(
        id:   (j['id'] as num).toInt(),
        name: (j['state_name'] ?? j['name'] ?? '').toString(),
      );
  @override
  bool operator ==(Object o) => o is _StateOpt && o.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _CityOpt {
  final int    id;
  final String name;
  const _CityOpt({required this.id, required this.name});
  factory _CityOpt.fromJson(Map<String, dynamic> j) => _CityOpt(
        id:   (j['id'] as num).toInt(),
        name: (j['name'] ?? '').toString(),
      );
  @override
  bool operator ==(Object o) => o is _CityOpt && o.id == id;
  @override
  int get hashCode => id.hashCode;
}

// ── Add Work Location Dialog ──────────────────────────────────────────────────

class _AddWlmDialog extends StatefulWidget {
  const _AddWlmDialog();
  @override
  State<_AddWlmDialog> createState() => _AddWlmDialogState();
}

class _AddWlmDialogState extends State<_AddWlmDialog> {
  // Roles
  List<_RoleOpt> _roles        = [];
  bool           _loadingRoles = true;

  // Employee
  _RoleOpt?      _empRole;
  List<_UserOpt> _employees    = [];
  bool           _loadingEmps  = false;
  _UserOpt?      _selEmp;

  // Country
  List<_CountryOpt> _countries        = [];
  bool              _loadingCountries = true;
  _CountryOpt?      _selCountry;

  // State
  List<_StateOpt> _states        = [];
  bool            _loadingStates = false;
  _StateOpt?      _selState;

  // Cities (multi-select)
  List<_CityOpt>  _cities        = [];
  bool            _loadingCities = false;
  final Set<int>  _selCityIds    = {};

  bool    _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final results = await Future.wait([
      ApiService.get(UrlApi.roles),
      ApiService.get(UrlApi.countries),
    ]);
    if (!mounted) return;
    final rawRoles     = results[0]['data'];
    final rawCountries = results[1]['data'];
    setState(() {
      _roles = (rawRoles is List ? rawRoles : <dynamic>[])
          .map((e) => _RoleOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingRoles = false;
      _countries = (rawCountries is List ? rawCountries : <dynamic>[])
          .map((e) => _CountryOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingCountries = false;
    });
  }

  Future<void> _loadEmployees(int roleId) async {
    setState(() { _loadingEmps = true; _employees = []; _selEmp = null; });
    final res = await ApiService.get(
      UrlApi.executivesList,
      queryParams: {'role_id': '$roleId'},
    );
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _employees    = (raw is List ? raw : <dynamic>[])
          .map((e) => _UserOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingEmps  = false;
    });
  }

  Future<void> _loadStates(int countryId) async {
    setState(() {
      _loadingStates = true;
      _states        = [];
      _selState      = null;
      _cities        = [];
      _selCityIds.clear();
    });
    final res = await ApiService.get(
      UrlApi.states,
      queryParams: {'country_id': '$countryId'},
    );
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _states        = (raw is List ? raw : <dynamic>[])
          .map((e) => _StateOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingStates = false;
    });
  }

  Future<void> _loadCities(int stateId) async {
    setState(() {
      _loadingCities = true;
      _cities        = [];
      _selCityIds.clear();
    });
    final res = await ApiService.get(UrlApi.stateCities(stateId));
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _cities        = (raw is List ? raw : <dynamic>[])
          .map((e) => _CityOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingCities = false;
    });
  }

  String? _validate() {
    if (_empRole    == null) return 'Employee Role is required';
    if (_selEmp     == null) return 'Employee is required';
    if (_selCountry == null) return 'Country is required';
    if (_selState   == null) return 'State is required';
    if (_selCityIds.isEmpty) return 'At least one city must be selected';
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) { setState(() => _error = err); return; }
    setState(() { _saving = true; _error = null; });
    final res = await ApiService.post(
      UrlApi.workLocationMappings,
      {
        'employee_role_id': _empRole!.id,
        'employee_id':      _selEmp!.id,
        'country_id':       _selCountry!.id,
        'state_id':         _selState!.id,
        'city_ids':         _selCityIds.toList(),
      },
      auth: true,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error  = res['error']?.toString() ?? 'Failed to save mapping';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Add Work Location',
                    style: TextStyle(
                        fontFamily: '.SF Pro Display',
                        fontSize:   18,
                        fontWeight: FontWeight.w700,
                        color:      AppColors.textPrimary),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context, false),
                    child: const Icon(CupertinoIcons.xmark_circle_fill,
                        size: 22, color: AppColors.textTertiary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, thickness: 0.5),
              const SizedBox(height: 16),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Employee Role ──────────────────────────────────
                      _fLabel('Employee Role *'),
                      const SizedBox(height: 8),
                      _loadingRoles
                          ? const _LoadingField()
                          : _buildRoleDropdown(
                              value: _empRole,
                              hint:  'Select Employee Role',
                              onChanged: (v) {
                                setState(() { _empRole = v; });
                                if (v != null) _loadEmployees(v.id);
                              },
                            ),
                      const SizedBox(height: 14),

                      // ── Employee Name ──────────────────────────────────
                      _fLabel('Employee Name *'),
                      const SizedBox(height: 8),
                      _loadingEmps
                          ? const _LoadingField()
                          : _buildUserDropdown(
                              value:   _selEmp,
                              hint:    _empRole == null
                                  ? 'Select Employee Role first'
                                  : _employees.isEmpty
                                      ? 'No employees for this role'
                                      : 'Select Employee',
                              items:   _employees,
                              enabled: _empRole != null && _employees.isNotEmpty,
                              onChanged: (v) => setState(() => _selEmp = v),
                            ),
                      const SizedBox(height: 14),

                      // ── Country ────────────────────────────────────────
                      _fLabel('Country *'),
                      const SizedBox(height: 8),
                      _loadingCountries
                          ? const _LoadingField()
                          : _buildCountryDropdown(),
                      const SizedBox(height: 14),

                      // ── State ──────────────────────────────────────────
                      _fLabel('State *'),
                      const SizedBox(height: 8),
                      _loadingStates
                          ? const _LoadingField()
                          : _buildStateDropdown(),
                      const SizedBox(height: 14),

                      // ── Cities (multi-select chips) ────────────────────
                      _fLabel('Cities *'),
                      const SizedBox(height: 8),
                      _buildCityPicker(),
                      const SizedBox(height: 4),
                    ],
                  ),
                ),
              ),

              // Error
              if (_error != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color:        const Color(0xFFFFE4E4),
                    borderRadius: BorderRadius.circular(8),
                    border:       Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                          CupertinoIcons.exclamationmark_circle_fill,
                          size: 14, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_error!,
                            style: const TextStyle(
                                fontFamily: '.SF Pro Text',
                                fontSize:   12,
                                color:      AppColors.danger)),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _saving ? null : _submit,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 46,
                        decoration: BoxDecoration(
                          color: _saving
                              ? AppColors.primary.withOpacity(0.6)
                              : AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _saving
                              ? []
                              : [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.28),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  )
                                ],
                        ),
                        child: Center(
                          child: _saving
                              ? const SizedBox(
                                  width: 20, height: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : const Text('Submit',
                                  style: TextStyle(
                                      fontFamily: '.SF Pro Text',
                                      fontSize:   15,
                                      fontWeight: FontWeight.w600,
                                      color:      Colors.white)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: _saving
                          ? null
                          : () => Navigator.pop(context, false),
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color:        AppColors.systemBackground,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.inputBorder),
                        ),
                        child: const Center(
                          child: Text('Cancel',
                              style: TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize:   15,
                                  fontWeight: FontWeight.w600,
                                  color:      AppColors.textSecondary)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Dropdown builders ─────────────────────────────────────────────────────

  Widget _buildRoleDropdown({
    required _RoleOpt?              value,
    required String                 hint,
    required ValueChanged<_RoleOpt?> onChanged,
  }) =>
      _dropBox(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<_RoleOpt>(
            value:      value,
            isExpanded: true,
            hint: Text(hint,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textTertiary)),
            icon: const Icon(Icons.arrow_drop_down,
                color: AppColors.textSecondary),
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
            items: _roles
                .map((r) => DropdownMenuItem(
                      value: r, child: Text(r.name)))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      );

  Widget _buildUserDropdown({
    required _UserOpt?              value,
    required String                 hint,
    required List<_UserOpt>         items,
    required bool                   enabled,
    required ValueChanged<_UserOpt?> onChanged,
  }) =>
      _dropBox(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<_UserOpt>(
            value:      value,
            isExpanded: true,
            hint: Text(hint,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textTertiary)),
            icon: const Icon(Icons.arrow_drop_down,
                color: AppColors.textSecondary),
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
            items: enabled
                ? items
                    .map((u) => DropdownMenuItem(
                          value: u,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(u.name,
                                  style: AppTypography.footnote.copyWith(
                                      color:      AppColors.textPrimary,
                                      fontWeight: FontWeight.w600)),
                              Text(u.roleName,
                                  style: AppTypography.caption
                                      .copyWith(color: AppColors.textTertiary)),
                            ],
                          ),
                        ))
                    .toList()
                : [],
            onChanged: enabled ? onChanged : null,
          ),
        ),
      );

  Widget _buildCountryDropdown() => _dropBox(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<_CountryOpt>(
            value:      _selCountry,
            isExpanded: true,
            hint: Text('Select Country',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textTertiary)),
            icon: const Icon(Icons.arrow_drop_down,
                color: AppColors.textSecondary),
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
            items: _countries
                .map((c) => DropdownMenuItem(
                      value: c, child: Text(c.name)))
                .toList(),
            onChanged: (v) {
              setState(() { _selCountry = v; });
              if (v != null) _loadStates(v.id);
            },
          ),
        ),
      );

  Widget _buildStateDropdown() => _dropBox(
        child: DropdownButtonHideUnderline(
          child: DropdownButton<_StateOpt>(
            value:      _selState,
            isExpanded: true,
            hint: Text(
              _selCountry == null
                  ? 'Select Country first'
                  : _states.isEmpty
                      ? 'No states for this country'
                      : 'Select State',
              style: AppTypography.footnote
                  .copyWith(color: AppColors.textTertiary),
            ),
            icon: const Icon(Icons.arrow_drop_down,
                color: AppColors.textSecondary),
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
            items: _selCountry != null && _states.isNotEmpty
                ? _states
                    .map((s) => DropdownMenuItem(
                          value: s, child: Text(s.name)))
                    .toList()
                : [],
            onChanged: _selCountry != null && _states.isNotEmpty
                ? (v) {
                    setState(() { _selState = v; });
                    if (v != null) _loadCities(v.id);
                  }
                : null,
          ),
        ),
      );

  Widget _buildCityPicker() {
    if (_selState == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: Text(
          'Select State first',
          style: AppTypography.footnote
              .copyWith(color: AppColors.textTertiary),
        ),
      );
    }
    if (_loadingCities) {
      return Container(
        height: 50,
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: const Center(child: CupertinoActivityIndicator(radius: 10)),
      );
    }
    if (_cities.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: Text(
          'No cities for this state',
          style: AppTypography.footnote
              .copyWith(color: AppColors.textTertiary),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border:       Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(10),
        color:        AppColors.systemBackground,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_selCityIds.length} selected — tap to toggle',
            style: AppTypography.caption
                .copyWith(color: AppColors.textTertiary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing:    6,
            runSpacing: 6,
            children: _cities.map((city) {
              final selected = _selCityIds.contains(city.id);
              return GestureDetector(
                onTap: () => setState(() {
                  if (selected) {
                    _selCityIds.remove(city.id);
                  } else {
                    _selCityIds.add(city.id);
                  }
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.inputBorder,
                    ),
                  ),
                  child: Text(
                    city.name,
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   12,
                      fontWeight: FontWeight.w500,
                      color:      selected
                          ? Colors.white
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _dropBox({required Widget child}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: child,
      );

  Widget _fLabel(String label) => Text(
        label,
        style: AppTypography.footnote.copyWith(
            color:      AppColors.textSecondary,
            fontWeight: FontWeight.w600),
      );
}

// ── City pill (table display) ─────────────────────────────────────────────────

class _CityPill extends StatelessWidget {
  final String name;
  final bool   muted;
  const _CityPill({required this.name, this.muted = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color:        muted
              ? const Color(0xFFE5E7EB)
              : AppColors.primary.withOpacity(0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: muted
                ? const Color(0xFFD1D5DB)
                : AppColors.primary.withOpacity(0.25),
          ),
        ),
        child: Text(
          name,
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize:   11,
            fontWeight: FontWeight.w500,
            color:      muted
                ? AppColors.textSecondary
                : AppColors.primary,
          ),
        ),
      );
}

// ── Loading field placeholder ─────────────────────────────────────────────────

class _LoadingField extends StatelessWidget {
  const _LoadingField();
  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: const Center(child: CupertinoActivityIndicator(radius: 10)),
      );
}

// ── Add button ────────────────────────────────────────────────────────────────

class _AddBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _AddBtn({required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8)),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.add, size: 13, color: Colors.white),
              SizedBox(width: 6),
              Text(
                '+ Add Work Location',
                style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize:   13,
                    fontWeight: FontWeight.w600,
                    color:      Colors.white),
              ),
            ],
          ),
        ),
      );
}

// ── Gear button (actions placeholder) ────────────────────────────────────────

class _GearBtn extends StatelessWidget {
  const _GearBtn();
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        icon: const Icon(CupertinoIcons.gear,
            size: 18, color: AppColors.textSecondary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                Icon(CupertinoIcons.trash,
                    size: 15, color: AppColors.danger),
                SizedBox(width: 8),
                Text('Delete',
                    style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize:   13,
                        color:      AppColors.danger)),
              ],
            ),
          ),
        ],
        onSelected: (_) {},
      );
}

// ── Pagination button ─────────────────────────────────────────────────────────

class _PagBtn extends StatelessWidget {
  final String       label;
  final IconData     icon;
  final bool         enabled;
  final VoidCallback onTap;
  const _PagBtn(
      {required this.label,
      required this.icon,
      required this.enabled,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.primary.withOpacity(0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: enabled
                  ? AppColors.primary.withOpacity(0.3)
                  : AppColors.separator,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size:  13,
                  color: enabled
                      ? AppColors.primary
                      : AppColors.textTertiary),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   12,
                      fontWeight: FontWeight.w500,
                      color: enabled
                          ? AppColors.primary
                          : AppColors.textTertiary)),
            ],
          ),
        ),
      );
}

// ── Mobile card ───────────────────────────────────────────────────────────────

class _MobileCard extends StatelessWidget {
  final _WlmRow row;
  const _MobileCard({required this.row});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.employeeName ?? '—',
                        style: const TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize:   15,
                            fontWeight: FontWeight.w700,
                            color:      AppColors.textPrimary),
                      ),
                      Text(
                        row.employeeRole ?? '—',
                        style: const TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize:   12,
                            color:      AppColors.textTertiary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (row.cities.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing:    4,
                runSpacing: 4,
                children: row.cities
                    .map((c) => _CityPill(name: c))
                    .toList(),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(CupertinoIcons.map_pin,
                    size: 12, color: AppColors.textTertiary),
                const SizedBox(width: 4),
                Text(
                  [
                    if (row.stateName != null) row.stateName!,
                    if (row.countryName != null) row.countryName!,
                  ].join(', '),
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   12,
                      color:      AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      );
}
