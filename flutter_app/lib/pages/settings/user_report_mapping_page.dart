import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Column widths ──────────────────────────────────────────────────────────────
const double _kSlNo    = 52;
const double _kEntity  = 140;
const double _kMgr     = 150;
const double _kMgrRole = 120;
const double _kEmp     = 150;
const double _kEmpRole = 120;
const double _kCreated = 120;
const double _kAct     = 80;
const double _kTableW  =
    _kSlNo + _kEntity + _kMgr + _kMgrRole + _kEmp + _kEmpRole + _kCreated + _kAct + 32;

/// Company Admin (role_id = 2) — User Report Mapping screen.
class UserReportMappingPage extends StatefulWidget {
  const UserReportMappingPage({super.key});

  @override
  State<UserReportMappingPage> createState() => _UserReportMappingPageState();
}

class _UserReportMappingPageState extends State<UserReportMappingPage> {
  List<_MapRow> _rows        = [];
  bool          _loading     = true;
  String?       _error;
  String?       _successMsg;
  int?          _entityId;

  // ── Pagination ────────────────────────────────────────────────────────────
  final int _pageSize = 10;
  int       _page     = 1;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('pg_user');
    if (userStr != null) {
      try {
        final u = jsonDecode(userStr) as Map<String, dynamic>;
        final eId = u['entityId'] ?? u['entity_id'];
        if (eId != null) _entityId = int.tryParse(eId.toString());
      } catch (_) {}
    }
    await _loadMappings();
  }

  Future<void> _loadMappings() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.get(UrlApi.userReportMappings);
    if (!mounted) return;
    if (res['success'] == true) {
      final raw = res['data'];
      setState(() {
        _rows    = (raw is List ? raw : <dynamic>[])
            .map((e) => _MapRow.fromJson(e as Map<String, dynamic>))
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
      builder: (_) => _AddMappingDialog(entityId: _entityId),
    );
    if (added == true && mounted) {
      setState(() => _successMsg = 'Mapping added successfully.');
      _loadMappings();
    }
  }

  // ── Pagination helpers ────────────────────────────────────────────────────

  List<_MapRow> get _paginated {
    final start = (_page - 1) * _pageSize;
    final end   = (start + _pageSize).clamp(0, _rows.length);
    if (start >= _rows.length) return [];
    return _rows.sublist(start, end);
  }

  int get _totalPages => (_rows.length / _pageSize).ceil().clamp(1, 999);

  // ── Build ─────────────────────────────────────────────────────────────────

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
                  msg:   _successMsg!,
                  bg:    const Color(0xFFDCFCE7),
                  border: const Color(0xFF86EFAC),
                  icon:  CupertinoIcons.checkmark_circle_fill,
                  color: const Color(0xFF166534),
                  onClose: () => setState(() => _successMsg = null),
                ),
                const SizedBox(height: 12),
              ],
              if (_error != null) ...[
                _buildBanner(
                  msg:    _error!,
                  bg:     const Color(0xFFFFE4E4),
                  border: const Color(0xFFFCA5A5),
                  icon:   CupertinoIcons.exclamationmark_circle_fill,
                  color:  AppColors.danger,
                  onClose: () => setState(() => _error = null),
                ),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: _loading
                    ? const Center(child: CupertinoActivityIndicator(radius: 14))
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
                  'User Report Mapping',
                  style: AppTypography.title1.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  'Manage User Report Mappings',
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
    required String     msg,
    required Color      bg,
    required Color      border,
    required IconData   icon,
    required Color      color,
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

  // ── Table (web / wide) ────────────────────────────────────────────────────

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
          // Top info bar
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
          // Table — header always visible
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
      child: Row(
        children: const [
          SizedBox(width: _kSlNo,    child: Text('Sl No',        style: hStyle)),
          SizedBox(width: _kEntity,  child: Text('Entity',        style: hStyle)),
          SizedBox(width: _kMgr,     child: Text('Manager',       style: hStyle)),
          SizedBox(width: _kMgrRole, child: Text('Manager Role',  style: hStyle)),
          SizedBox(width: _kEmp,     child: Text('Employee',      style: hStyle)),
          SizedBox(width: _kEmpRole, child: Text('Employee Role', style: hStyle)),
          SizedBox(width: _kCreated, child: Text('Created At',    style: hStyle)),
          SizedBox(width: _kAct,     child: Text('Actions',       style: hStyle)),
        ],
      ),
    );
  }

  Widget _buildTableRow(int idx, _MapRow row) {
    final slNo   = (_page - 1) * _pageSize + idx + 1;
    final isEven = idx.isEven;
    return Container(
      color: isEven ? Colors.white : const Color(0xFFFAFAFA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: _kSlNo,    child: _cell('$slNo', bold: true)),
          SizedBox(width: _kEntity,  child: _cell(row.entityName  ?? '—')),
          SizedBox(width: _kMgr,     child: _cell(row.managerName ?? '—', bold: true)),
          SizedBox(width: _kMgrRole, child: _cell(row.managerRole ?? '—')),
          SizedBox(width: _kEmp,     child: _cell(row.employeeName ?? '—', bold: true)),
          SizedBox(width: _kEmpRole, child: _cell(row.employeeRole ?? '—')),
          SizedBox(width: _kCreated, child: _cell(row.formattedDate)),
          SizedBox(width: _kAct,     child: _GearBtn()),
        ],
      ),
    );
  }

  Widget _buildPagination(int totalPages) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.separator, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Page $_page of $totalPages  ·  ${_rows.length} total',
            style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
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
            const Icon(CupertinoIcons.person_2,
                size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              'No mappings found',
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

class _MapRow {
  final int     id;
  final String? entityName;
  final String? managerName;
  final String? managerRole;
  final String? employeeName;
  final String? employeeRole;
  final DateTime createdAt;

  const _MapRow({
    required this.id,
    this.entityName,
    this.managerName,
    this.managerRole,
    this.employeeName,
    this.employeeRole,
    required this.createdAt,
  });

  factory _MapRow.fromJson(Map<String, dynamic> j) => _MapRow(
        id:           (j['id'] as num).toInt(),
        entityName:   j['entity_name']?.toString(),
        managerName:  j['manager_name']?.toString(),
        managerRole:  j['manager_role_name']?.toString(),
        employeeName: j['employee_name']?.toString(),
        employeeRole: j['employee_role_name']?.toString(),
        createdAt:    DateTime.tryParse(j['created_at']?.toString() ?? '') ??
                      DateTime.now(),
      );

  String get formattedDate =>
      DateFormat('dd MMM yyyy').format(createdAt);
}

// ── Role option ───────────────────────────────────────────────────────────────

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

// ── User option ───────────────────────────────────────────────────────────────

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

// ── Add Mapping Dialog ────────────────────────────────────────────────────────

class _AddMappingDialog extends StatefulWidget {
  final int? entityId;
  const _AddMappingDialog({this.entityId});
  @override
  State<_AddMappingDialog> createState() => _AddMappingDialogState();
}

class _AddMappingDialogState extends State<_AddMappingDialog> {
  // Roles
  List<_RoleOpt> _roles        = [];
  bool           _loadingRoles = true;

  // Manager side
  _RoleOpt?      _mgrRole;
  List<_UserOpt> _managers     = [];
  bool           _loadingMgrs  = false;
  _UserOpt?      _selMgr;

  // Employee side
  _RoleOpt?      _empRole;
  List<_UserOpt> _employees    = [];
  bool           _loadingEmps  = false;
  _UserOpt?      _selEmp;

  // Submit
  bool    _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    final res = await ApiService.get(UrlApi.roles);
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _roles        = (raw is List ? raw : <dynamic>[])
          .map((e) => _RoleOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingRoles = false;
    });
  }

  Future<void> _loadUsers(int roleId, {required bool forManager}) async {
    if (forManager) {
      setState(() { _loadingMgrs = true; _managers = []; _selMgr = null; });
    } else {
      setState(() { _loadingEmps = true; _employees = []; _selEmp = null; });
    }
    final res = await ApiService.get(
      UrlApi.executivesList,
      queryParams: {'role_id': '$roleId'},
    );
    if (!mounted) return;
    final raw   = res['data'];
    final users = (raw is List ? raw : <dynamic>[])
        .map((e) => _UserOpt.fromJson(e as Map<String, dynamic>))
        .toList();
    setState(() {
      if (forManager) {
        _managers    = users;
        _loadingMgrs = false;
      } else {
        _employees   = users;
        _loadingEmps = false;
      }
    });
  }

  String? _validate() {
    if (_mgrRole == null) return 'Manager Role is required';
    if (_selMgr  == null) return 'Manager is required';
    if (_empRole == null) return 'Employee Role is required';
    if (_selEmp  == null) return 'Employee is required';
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) { setState(() => _error = err); return; }
    setState(() { _saving = true; _error = null; });
    final res = await ApiService.post(
      UrlApi.userReportMappings,
      {
        'manager_role_id':  _mgrRole!.id,
        'manager_user_id':  _selMgr!.id,
        'employee_role_id': _empRole!.id,
        'employee_user_id': _selEmp!.id,
        if (widget.entityId != null) 'entity_id': widget.entityId,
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
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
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
                      'Add User Report Mapping',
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
                const SizedBox(height: 20),

                // ── Manager Role ───────────────────────────────────────────
                _fieldLabel('Manager Role *'),
                const SizedBox(height: 8),
                _loadingRoles
                    ? const _LoadingField()
                    : _buildRoleDropdown(
                        value:    _mgrRole,
                        hint:     'Select Manager Role',
                        onChanged: (v) {
                          setState(() { _mgrRole = v; });
                          if (v != null) _loadUsers(v.id, forManager: true);
                        },
                      ),
                const SizedBox(height: 16),

                // ── Manager ────────────────────────────────────────────────
                _fieldLabel('Manager *'),
                const SizedBox(height: 8),
                _loadingMgrs
                    ? const _LoadingField()
                    : _buildUserDropdown(
                        value:    _selMgr,
                        hint:     _mgrRole == null
                            ? 'Select Manager Role first'
                            : _managers.isEmpty
                                ? 'No users for this role'
                                : 'Select Manager',
                        items:    _managers,
                        enabled:  _mgrRole != null && _managers.isNotEmpty,
                        onChanged: (v) => setState(() => _selMgr = v),
                      ),
                const SizedBox(height: 16),

                // ── Employee Role ──────────────────────────────────────────
                _fieldLabel('Employee Role *'),
                const SizedBox(height: 8),
                _loadingRoles
                    ? const _LoadingField()
                    : _buildRoleDropdown(
                        value:    _empRole,
                        hint:     'Select Employee Role',
                        onChanged: (v) {
                          setState(() { _empRole = v; });
                          if (v != null) _loadUsers(v.id, forManager: false);
                        },
                      ),
                const SizedBox(height: 16),

                // ── Employee ───────────────────────────────────────────────
                _fieldLabel('Employee *'),
                const SizedBox(height: 8),
                _loadingEmps
                    ? const _LoadingField()
                    : _buildUserDropdown(
                        value:    _selEmp,
                        hint:     _empRole == null
                            ? 'Select Employee Role first'
                            : _employees.isEmpty
                                ? 'No users for this role'
                                : 'Select Employee',
                        items:    _employees,
                        enabled:  _empRole != null && _employees.isNotEmpty,
                        onChanged: (v) => setState(() => _selEmp = v),
                      ),

                // ── Error ──────────────────────────────────────────────────
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color:        const Color(0xFFFFE4E4),
                      borderRadius: BorderRadius.circular(8),
                      border:       Border.all(color: const Color(0xFFFCA5A5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.exclamationmark_circle_fill,
                            size: 15, color: AppColors.danger),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize:   13,
                                  color:      AppColors.danger)),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // ── Buttons ────────────────────────────────────────────────
                Row(
                  children: [
                    // Submit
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
                                      color: AppColors.primary
                                          .withOpacity(0.28),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    )
                                  ],
                          ),
                          child: Center(
                            child: _saving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2),
                                  )
                                : const Text(
                                    'Submit',
                                    style: TextStyle(
                                        fontFamily: '.SF Pro Text',
                                        fontSize:   15,
                                        fontWeight: FontWeight.w600,
                                        color:      Colors.white),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Cancel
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
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize:   15,
                                  fontWeight: FontWeight.w600,
                                  color:      AppColors.textSecondary),
                            ),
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
      ),
    );
  }

  // ── Dropdown builders ─────────────────────────────────────────────────────

  Widget _buildRoleDropdown({
    required _RoleOpt?                  value,
    required String                     hint,
    required ValueChanged<_RoleOpt?>    onChanged,
  }) =>
      _dropContainer(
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
                      value: r,
                      child: Text(r.name),
                    ))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      );

  Widget _buildUserDropdown({
    required _UserOpt?                  value,
    required String                     hint,
    required List<_UserOpt>             items,
    required bool                       enabled,
    required ValueChanged<_UserOpt?>    onChanged,
  }) =>
      _dropContainer(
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

  Widget _dropContainer({required Widget child}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: child,
      );

  Widget _fieldLabel(String label) => Text(
        label,
        style: AppTypography.footnote.copyWith(
            color:      AppColors.textSecondary,
            fontWeight: FontWeight.w600),
      );
}

// ── Loading field placeholder ─────────────────────────────────────────────────

class _LoadingField extends StatelessWidget {
  const _LoadingField();
  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: const Align(
          alignment: Alignment.centerLeft,
          child: CupertinoActivityIndicator(radius: 10),
        ),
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
              color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(CupertinoIcons.add, size: 13, color: Colors.white),
              SizedBox(width: 6),
              Text(
                '+ Add Mapping',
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

// ── Gear button (actions) ─────────────────────────────────────────────────────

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
                Icon(CupertinoIcons.trash, size: 15, color: AppColors.danger),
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
        onSelected: (_) {}, // placeholder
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
  final _MapRow row;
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
                  child: Text(
                    row.managerName ?? '—',
                    style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize:   15,
                        fontWeight: FontWeight.w700,
                        color:      AppColors.textPrimary),
                  ),
                ),
                Text(
                  row.managerRole ?? '—',
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   12,
                      color:      AppColors.textTertiary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(CupertinoIcons.arrow_down_right_circle,
                    size: 12, color: AppColors.textTertiary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${row.employeeName ?? "—"}  (${row.employeeRole ?? "—"})',
                    style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize:   13,
                        color:      AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(CupertinoIcons.calendar,
                    size: 12, color: AppColors.textTertiary),
                const SizedBox(width: 6),
                Text(
                  row.formattedDate,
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
