import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Column widths ─────────────────────────────────────────────────────────────
const double _kSlNo   = 52;
const double _kEmp    = 160;
const double _kRole   = 140;
const double _kMaxKm  = 150;
const double _kPkm    = 130;
const double _kAct    = 140;
const double _kTableW = _kSlNo + _kEmp + _kRole + _kMaxKm + _kPkm + _kAct + 32;

/// Company Admin (role_id = 2) — User KiloMeter Mapping screen.
class UserKmMappingPage extends StatefulWidget {
  const UserKmMappingPage({super.key});

  @override
  State<UserKmMappingPage> createState() => _UserKmMappingPageState();
}

class _UserKmMappingPageState extends State<UserKmMappingPage> {
  List<_KmRow> _rows    = [];
  bool         _loading = true;
  String?      _error;
  String?      _successMsg;

  final int _pageSize = 10;
  int       _page     = 1;
  String    _search   = '';
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMappings();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMappings() async {
    setState(() { _loading = true; _error = null; });
    final res = await ApiService.get(UrlApi.kmMappingList);
    if (!mounted) return;
    if (res['success'] == true) {
      final raw = res['data'];
      setState(() {
        _rows    = (raw is List ? raw : <dynamic>[])
            .map((e) => _KmRow.fromJson(e as Map<String, dynamic>))
            .toList();
        _page    = 1;
        _loading = false;
      });
    } else {
      setState(() {
        _error   = res['error']?.toString() ?? 'Failed to load KM mappings';
        _loading = false;
      });
    }
  }

  List<_KmRow> get _filtered {
    if (_search.isEmpty) return _rows;
    final q = _search.toLowerCase();
    return _rows.where((r) =>
      (r.employee?.toLowerCase().contains(q) ?? false) ||
      (r.role?.toLowerCase().contains(q) ?? false)
    ).toList();
  }

  List<_KmRow> get _paginated {
    final src   = _filtered;
    final start = (_page - 1) * _pageSize;
    final end   = (start + _pageSize).clamp(0, src.length);
    if (start >= src.length) return [];
    return src.sublist(start, end);
  }

  int get _totalPages => (_filtered.length / _pageSize).ceil().clamp(1, 999);

  Future<void> _openAddDialog() async {
    final added = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _KmMappingDialog(),
    );
    if (added == true && mounted) {
      setState(() => _successMsg = 'KM Mapping added successfully.');
      _loadMappings();
    }
  }

  Future<void> _openEditDialog(_KmRow row) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _KmMappingDialog(editRow: row),
    );
    if (updated == true && mounted) {
      setState(() => _successMsg = 'KM Mapping updated successfully.');
      _loadMappings();
    }
  }

  Future<void> _confirmDelete(_KmRow row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          'Delete KM Mapping',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize:   17,
            fontWeight: FontWeight.w700,
            color:      AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Are you sure you want to delete this KM mapping for ${row.employee ?? 'this user'}?',
          style: AppTypography.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: AppTypography.body
                  .copyWith(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Confirm',
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize:   14,
                fontWeight: FontWeight.w600,
                color:      Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final res = await ApiService.delete(UrlApi.kmMappingDelete(row.id));
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() => _successMsg = 'KM Mapping deleted successfully.');
      _loadMappings();
    } else {
      setState(() =>
          _error = res['error']?.toString() ?? 'Failed to delete mapping');
    }
  }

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
                  'User KiloMeter Mapping',
                  style: AppTypography.title1.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  'KiloMeter Mapping / View',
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
    required String       msg,
    required Color        bg,
    required Color        border,
    required IconData     icon,
    required Color        color,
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
    final filtered   = _filtered;

    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color:      Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset:     const Offset(0, 2))
        ],
      ),
      child: Column(
        children: [
          // ── Card header: title + search ──────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KiloMeter & Price Mapping',
                        style: AppTypography.headline.copyWith(
                            color:      AppColors.textPrimary,
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${filtered.length} record${filtered.length == 1 ? '' : 's'}',
                        style: AppTypography.footnote
                            .copyWith(color: AppColors.textTertiary),
                      ),
                    ],
                  ),
                ),
                // Search box
                SizedBox(
                  width: 200,
                  height: 34,
                  child: TextField(
                    controller: _searchCtrl,
                    style: AppTypography.footnote
                        .copyWith(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Search…',
                      hintStyle: AppTypography.footnote
                          .copyWith(color: AppColors.textTertiary),
                      prefixIcon: const Icon(
                          CupertinoIcons.search,
                          size:  14,
                          color: AppColors.textTertiary),
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 4),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            const BorderSide(color: AppColors.inputBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            const BorderSide(color: AppColors.inputBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide:
                            const BorderSide(color: AppColors.primary),
                      ),
                    ),
                    onChanged: (v) =>
                        setState(() { _search = v; _page = 1; }),
                  ),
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
                          padding:
                              const EdgeInsets.symmetric(vertical: 36),
                          child: Center(
                            child: Text(
                              'No data available in table',
                              style: AppTypography.subheadline.copyWith(
                                  color: AppColors.textSecondary),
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
          if (filtered.length > _pageSize) _buildPagination(totalPages),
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
          SizedBox(width: _kSlNo,  child: Text('Sl No',            style: hStyle)),
          SizedBox(width: _kEmp,   child: Text('Employee',         style: hStyle)),
          SizedBox(width: _kRole,  child: Text('Role',             style: hStyle)),
          SizedBox(
            width: _kMaxKm,
            child: Text('Max KM Allocated', style: hStyle,
                textAlign: TextAlign.right),
          ),
          SizedBox(
            width: _kPkm,
            child: Text('Price Per KM', style: hStyle,
                textAlign: TextAlign.right),
          ),
          SizedBox(width: _kAct, child: Text('Action', style: hStyle)),
        ],
      ),
    );
  }

  Widget _buildTableRow(int idx, _KmRow row) {
    final slNo   = (_page - 1) * _pageSize + idx + 1;
    final isEven = idx.isEven;
    final fmt    = NumberFormat('#,##0.00');
    return Container(
      color: isEven ? Colors.white : const Color(0xFFFAFAFA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(width: _kSlNo,
              child: _cell('$slNo', bold: true)),
          SizedBox(width: _kEmp,
              child: _cell(row.employee ?? '—', bold: true)),
          SizedBox(width: _kRole,
              child: _cell(row.role ?? '—')),
          SizedBox(
            width: _kMaxKm,
            child: Text(
              row.maxKmAllocated != null
                  ? fmt.format(row.maxKmAllocated)
                  : '—',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize:   13,
                fontWeight: FontWeight.w500,
                color:      AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(
            width: _kPkm,
            child: Text(
              row.pricePerKm != null ? fmt.format(row.pricePerKm) : '—',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize:   13,
                fontWeight: FontWeight.w500,
                color:      AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(
            width: _kAct,
            child: Row(
              children: [
                _ActionBtn(
                  label: 'Edit',
                  color: AppColors.primary,
                  onTap: () => _openEditDialog(row),
                ),
                const SizedBox(width: 6),
                _ActionBtn(
                  label: 'Delete',
                  color: AppColors.danger,
                  onTap: () => _confirmDelete(row),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPagination(int totalPages) {
    final filtered = _filtered;
    final start    = (_page - 1) * _pageSize + 1;
    final end      = (_page * _pageSize).clamp(0, filtered.length);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(
            top: BorderSide(color: AppColors.separator, width: 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Showing $start to $end of ${filtered.length} entries',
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

  // ── Mobile card list ──────────────────────────────────────────────────────

  Widget _buildCardList() {
    if (_rows.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.speedometer,
                size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              'No KM mappings found',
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
      itemBuilder: (_, i) => _MobileCard(
        row:      _rows[i],
        onEdit:   () => _openEditDialog(_rows[i]),
        onDelete: () => _confirmDelete(_rows[i]),
      ),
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

class _KmRow {
  final int     id;
  final int     slNo;
  final String? employee;
  final String? role;
  final double? maxKmAllocated;
  final double? pricePerKm;
  final int     userId;
  final int     roleId;

  const _KmRow({
    required this.id,
    required this.slNo,
    this.employee,
    this.role,
    this.maxKmAllocated,
    this.pricePerKm,
    required this.userId,
    required this.roleId,
  });

  factory _KmRow.fromJson(Map<String, dynamic> j) => _KmRow(
        id:             (j['id']    as num).toInt(),
        slNo:           int.tryParse(j['sl_no']?.toString() ?? '') ?? 0,
        employee:       j['employee']?.toString(),
        role:           j['role']?.toString(),
        maxKmAllocated: double.tryParse(
            j['max_km_allocated']?.toString() ?? ''),
        pricePerKm:     double.tryParse(
            j['price_per_km']?.toString() ?? ''),
        userId:         (j['user_id'] as num).toInt(),
        roleId:         (j['role_id'] as num).toInt(),
      );
}

class _RoleOpt {
  final int    id;
  final String name;
  const _RoleOpt({required this.id, required this.name});
  factory _RoleOpt.fromJson(Map<String, dynamic> j) =>
      _RoleOpt(
          id:   (j['id'] as num).toInt(),
          name: j['name']?.toString() ?? '');
  @override bool operator ==(Object o) => o is _RoleOpt && o.id == id;
  @override int  get hashCode => id.hashCode;
}

class _EmpOpt {
  final int    id;
  final String name;
  const _EmpOpt({required this.id, required this.name});
  factory _EmpOpt.fromJson(Map<String, dynamic> j) =>
      _EmpOpt(
          id:   (j['id'] as num).toInt(),
          name: j['name']?.toString() ?? '');
  @override bool operator ==(Object o) => o is _EmpOpt && o.id == id;
  @override int  get hashCode => id.hashCode;
}

// ── Add / Edit Dialog ─────────────────────────────────────────────────────────

class _KmMappingDialog extends StatefulWidget {
  final _KmRow? editRow;
  const _KmMappingDialog({this.editRow});

  @override
  State<_KmMappingDialog> createState() => _KmMappingDialogState();
}

class _KmMappingDialogState extends State<_KmMappingDialog> {
  bool get _isEdit => widget.editRow != null;

  List<_RoleOpt> _roles        = [];
  bool           _loadingRoles = true;

  _RoleOpt?      _selRole;
  List<_EmpOpt>  _employees    = [];
  bool           _loadingEmps  = false;
  _EmpOpt?       _selEmp;

  final _maxKmCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();

  bool    _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _maxKmCtrl.text =
          widget.editRow!.maxKmAllocated?.toStringAsFixed(2) ?? '';
      _priceCtrl.text =
          widget.editRow!.pricePerKm?.toStringAsFixed(2) ?? '';
    }
    _loadRoles();
  }

  @override
  void dispose() {
    _maxKmCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    final res = await ApiService.get(UrlApi.kmMappingRoles);
    if (!mounted) return;
    final raw   = res['data'];
    final roles = (raw is List ? raw : <dynamic>[])
        .map((e) => _RoleOpt.fromJson(e as Map<String, dynamic>))
        .toList();
    setState(() {
      _roles        = roles;
      _loadingRoles = false;
    });
    // In edit mode pre-select the role then load employees
    if (_isEdit) {
      final preRole = roles
          .where((r) => r.id == widget.editRow!.roleId)
          .firstOrNull;
      if (preRole != null) {
        setState(() => _selRole = preRole);
        await _loadEmployees(preRole.id,
            excludeExcept: widget.editRow!.userId);
        if (mounted) {
          final preEmp = _employees
              .where((e) => e.id == widget.editRow!.userId)
              .firstOrNull;
          if (preEmp != null) setState(() => _selEmp = preEmp);
        }
      }
    }
  }

  Future<void> _loadEmployees(int roleId, {int? excludeExcept}) async {
    setState(() {
      _loadingEmps = true;
      _employees   = [];
      _selEmp      = null;
    });
    final res = await ApiService.get(
      UrlApi.executivesList,
      queryParams: {'role_id': '$roleId'},
    );
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _employees   = (raw is List ? raw : <dynamic>[])
          .map((e) => _EmpOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingEmps = false;
    });
  }

  String? _validate() {
    if (_selRole == null)               return 'Employee Role is required';
    if (_selEmp  == null)               return 'Employee Name is required';
    if (_maxKmCtrl.text.trim().isEmpty) return 'Max KM Allocated is required';
    if (_priceCtrl.text.trim().isEmpty) return 'Price Per KM is required';
    final km    = double.tryParse(_maxKmCtrl.text.trim());
    final price = double.tryParse(_priceCtrl.text.trim());
    if (km    == null || km    <= 0) return 'Max KM Allocated must be a positive number';
    if (price == null || price <= 0) return 'Price Per KM must be a positive number';
    return null;
  }

  Future<void> _submit() async {
    final err = _validate();
    if (err != null) { setState(() => _error = err); return; }
    setState(() { _saving = true; _error = null; });

    final body = {
      'user_id':          _selEmp!.id,
      'role_id':          _selRole!.id,
      'max_km_allocated': double.parse(_maxKmCtrl.text.trim()),
      'price_per_km':     double.parse(_priceCtrl.text.trim()),
    };

    final Map<String, dynamic> res;
    if (_isEdit) {
      res = await ApiService.put(
        UrlApi.kmMappingUpdate(widget.editRow!.id),
        body,
        auth: true,
      );
    } else {
      res = await ApiService.post(
        UrlApi.kmMappingCreate,
        body,
        auth: true,
      );
    }

    if (!mounted) return;
    if (res['success'] == true) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error  = res['error']?.toString() ?? 'Failed to save KM mapping';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Title ─────────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      _isEdit
                          ? 'Edit KiloMeter & Price Mapping'
                          : 'Add KiloMeter & Price Mapping',
                      style: const TextStyle(
                          fontFamily: '.SF Pro Display',
                          fontSize:   18,
                          fontWeight: FontWeight.w700,
                          color:      AppColors.textPrimary),
                    ),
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

              // ── Form ──────────────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Employee Role | Employee Name
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Employee Role
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _fLabel('Employee Role *'),
                                const SizedBox(height: 6),
                                _loadingRoles
                                    ? const _LoadingField()
                                    : _dropBox(
                                        child:
                                            DropdownButtonHideUnderline(
                                          child: DropdownButton<_RoleOpt>(
                                            value:      _selRole,
                                            isExpanded: true,
                                            hint: Text('Select Role',
                                                style: AppTypography
                                                    .footnote
                                                    .copyWith(
                                                        color: AppColors
                                                            .textTertiary)),
                                            icon: const Icon(
                                                Icons.arrow_drop_down,
                                                color: AppColors
                                                    .textSecondary),
                                            style: AppTypography.body
                                                .copyWith(
                                                    color: AppColors
                                                        .textPrimary),
                                            items: _roles
                                                .map((r) =>
                                                    DropdownMenuItem(
                                                        value: r,
                                                        child:
                                                            Text(r.name)))
                                                .toList(),
                                            onChanged: (v) {
                                              setState(() {
                                                _selRole   = v;
                                                _selEmp    = null;
                                                _employees = [];
                                              });
                                              if (v != null) {
                                                _loadEmployees(v.id);
                                              }
                                            },
                                          ),
                                        ),
                                      ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Employee Name
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _fLabel('Employee Name *'),
                                const SizedBox(height: 6),
                                _loadingEmps
                                    ? const _LoadingField()
                                    : _dropBox(
                                        enabled: _selRole != null &&
                                            _employees.isNotEmpty,
                                        child:
                                            DropdownButtonHideUnderline(
                                          child: DropdownButton<_EmpOpt>(
                                            value:      _selEmp,
                                            isExpanded: true,
                                            hint: Text(
                                              _selRole == null
                                                  ? 'Select Role first'
                                                  : _employees.isEmpty
                                                      ? 'No employees'
                                                      : 'Select Employee',
                                              style: AppTypography
                                                  .footnote
                                                  .copyWith(
                                                      color: AppColors
                                                          .textTertiary),
                                            ),
                                            icon: const Icon(
                                                Icons.arrow_drop_down,
                                                color: AppColors
                                                    .textSecondary),
                                            style: AppTypography.body
                                                .copyWith(
                                                    color: AppColors
                                                        .textPrimary),
                                            items: _selRole != null &&
                                                    _employees.isNotEmpty
                                                ? _employees
                                                    .map((e) =>
                                                        DropdownMenuItem(
                                                            value: e,
                                                            child: Text(
                                                                e.name)))
                                                    .toList()
                                                : [],
                                            onChanged: _selRole != null &&
                                                    _employees.isNotEmpty
                                                ? (v) => setState(
                                                    () => _selEmp = v)
                                                : null,
                                          ),
                                        ),
                                      ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Row 2: Max KM | Price Per KM
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Max KM Allocated
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _fLabel('Max KM Allocated *'),
                                const SizedBox(height: 6),
                                _inputField(
                                  controller: _maxKmCtrl,
                                  hint:       'e.g. 300.00',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Price Per KM
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _fLabel('Price Per KM *'),
                                const SizedBox(height: 6),
                                _inputField(
                                  controller: _priceCtrl,
                                  hint:       'e.g. 6.00',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ── Error ─────────────────────────────────────────────────────
              if (_error != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color:        const Color(0xFFFFE4E4),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                          CupertinoIcons.exclamationmark_circle_fill,
                          size:  14,
                          color: AppColors.danger),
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

              // ── Buttons ───────────────────────────────────────────────────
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
                                    color:      AppColors.primary
                                        .withOpacity(0.28),
                                    blurRadius: 8,
                                    offset:     const Offset(0, 3),
                                  )
                                ],
                        ),
                        child: Center(
                          child: _saving
                              ? const SizedBox(
                                  width:  20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color:       Colors.white,
                                      strokeWidth: 2))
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

  Widget _dropBox({required Widget child, bool enabled = true}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color: enabled
              ? AppColors.systemBackground
              : const Color(0xFFEEEEEE),
        ),
        child: child,
      );

  Widget _inputField({
    required TextEditingController controller,
    required String                hint,
  }) =>
      Container(
        decoration: BoxDecoration(
          border:       Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
          color:        AppColors.systemBackground,
        ),
        child: TextField(
          controller:   controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.footnote
                .copyWith(color: AppColors.textTertiary),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 12),
            border: InputBorder.none,
          ),
        ),
      );

  Widget _fLabel(String label) => Text(
        label,
        style: AppTypography.footnote.copyWith(
            color:      AppColors.textSecondary,
            fontWeight: FontWeight.w600),
      );
}

// ── Shared small widgets ──────────────────────────────────────────────────────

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

class _AddBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _AddBtn({required this.onTap});
  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add, size: 16, color: Colors.white),
        label: const Text(
          '+ Add KM',
          style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize:   13,
              fontWeight: FontWeight.w600,
              color:      Colors.white),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          elevation:       0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10)),
        ),
      );
}

class _ActionBtn extends StatelessWidget {
  final String       label;
  final Color        color;
  final VoidCallback onTap;
  const _ActionBtn({
    required this.label,
    required this.color,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          elevation:       0,
          padding:         const EdgeInsets.symmetric(
              horizontal: 10, vertical: 6),
          minimumSize: const Size(0, 28),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6)),
        ),
        child: Text(
          label,
          style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize:   11,
              fontWeight: FontWeight.w600,
              color:      Colors.white),
        ),
      );
}

class _PagBtn extends StatelessWidget {
  final String       label;
  final IconData     icon;
  final bool         enabled;
  final VoidCallback onTap;
  const _PagBtn({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
              if (label == 'Previous') ...[
                Icon(icon,
                    size:  12,
                    color: enabled
                        ? AppColors.primary
                        : AppColors.textTertiary),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize:   12,
                  fontWeight: FontWeight.w500,
                  color: enabled ? AppColors.primary : AppColors.textTertiary,
                ),
              ),
              if (label == 'Next') ...[
                const SizedBox(width: 4),
                Icon(icon,
                    size:  12,
                    color: enabled
                        ? AppColors.primary
                        : AppColors.textTertiary),
              ],
            ],
          ),
        ),
      );
}

class _MobileCard extends StatelessWidget {
  final _KmRow       row;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const _MobileCard({
    required this.row,
    required this.onEdit,
    required this.onDelete,
  });
  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color:      Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset:     const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.employee ?? '—',
                  style: AppTypography.headline
                      .copyWith(color: AppColors.textPrimary),
                ),
              ),
              Row(
                children: [
                  _ActionBtn(
                      label: 'Edit',
                      color: AppColors.primary,
                      onTap: onEdit),
                  const SizedBox(width: 6),
                  _ActionBtn(
                      label: 'Delete',
                      color: AppColors.danger,
                      onTap: onDelete),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            row.role ?? '—',
            style: AppTypography.subheadline
                .copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, thickness: 0.5),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _stat(
                    'Max KM',
                    row.maxKmAllocated != null
                        ? fmt.format(row.maxKmAllocated)
                        : '—'),
              ),
              Expanded(
                child: _stat(
                    'Price / KM',
                    row.pricePerKm != null
                        ? fmt.format(row.pricePerKm)
                        : '—'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppTypography.caption
                  .copyWith(color: AppColors.textTertiary)),
          const SizedBox(height: 2),
          Text(value,
              style: AppTypography.headline
                  .copyWith(color: AppColors.textPrimary)),
        ],
      );
}
