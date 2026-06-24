import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Column widths ─────────────────────────────────────────────────────────────
const double _kSlNo = 52;
const double _kEmp = 200;
const double _kDate = 120;
const double _kActions = 80;
const double _kCellSum = _kSlNo + _kEmp + _kDate + _kActions;
const double _kTableW = _kCellSum + 32;

/// Company Admin (role_id = 2) — view-only Non-Field Work screen.
class NonFieldWorkPage extends StatefulWidget {
  const NonFieldWorkPage({super.key});

  @override
  State<NonFieldWorkPage> createState() => _NonFieldWorkPageState();
}

class _NonFieldWorkPageState extends State<NonFieldWorkPage> {
  // ── Filter state ──────────────────────────────────────────────────────────
  List<_ExecOpt> _execs = [];
  _ExecOpt? _selExec;
  bool _loadingExecs = true;
  late DateTime _selMonth;

  // ── Data ──────────────────────────────────────────────────────────────────
  List<_NfwRow> _rows = [];
  bool _loadingData = false;
  String? _dataError;
  bool _fetched = false;

  // ── Pagination ────────────────────────────────────────────────────────────
  int _page = 1;
  final int _pageSize = 10;
  int _total = 0;

  // ── Search ────────────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selMonth = DateTime(now.year, now.month);
    _loadExecs();
    _searchCtrl.addListener(() => setState(() => _search = _searchCtrl.text.trim().toLowerCase()));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Load executives ───────────────────────────────────────────────────────

  Future<void> _loadExecs() async {
    final res = await ApiService.get(UrlApi.executivesList);
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _execs = (raw is List ? raw : <dynamic>[]).map((e) => _ExecOpt.fromJson(e as Map<String, dynamic>)).toList();
      _loadingExecs = false;
    });
  }

  // ── Fetch data ────────────────────────────────────────────────────────────

  Future<void> _fetchData({int page = 1}) async {
    setState(() {
      _loadingData = true;
      _dataError = null;
      _fetched = false;
    });
    final params = <String, String>{
      'page': '$page',
      'limit': '$_pageSize',
      'month': DateFormat('yyyy-MM').format(_selMonth),
      if (_selExec != null) 'userId': '${_selExec!.id}',
    };
    final res = await ApiService.get(UrlApi.nonFieldWork, queryParams: params);
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      final raw = data is Map ? data['records'] : null;
      final pageMap = data is Map ? (data['pagination'] as Map<String, dynamic>? ?? {}) : <String, dynamic>{};
      setState(() {
        _rows = (raw is List ? raw : <dynamic>[]).map((e) => _NfwRow.fromJson(e as Map<String, dynamic>)).toList();
        _total = (pageMap['total'] as num?)?.toInt() ?? 0;
        _page = page;
        _loadingData = false;
        _fetched = true;
      });
    } else {
      setState(() {
        _dataError = res['error']?.toString() ?? 'Failed to load data';
        _loadingData = false;
        _fetched = true;
      });
    }
  }

  void _reset() {
    setState(() {
      _selExec = null;
      final now = DateTime.now();
      _selMonth = DateTime(now.year, now.month);
      _rows = [];
      _fetched = false;
      _search = '';
    });
    _searchCtrl.clear();
  }

  // ── Generate month options ────────────────────────────────────────────────

  List<DateTime> _getMonthOptions() {
    final now = DateTime.now();
    final months = <DateTime>[];
    // 24 months: past 12 + next 12
    for (int i = -12; i <= 12; i++) {
      months.add(DateTime(now.year, now.month + i));
    }
    return months;
  }

  // ── Filtered rows ─────────────────────────────────────────────────────────

  List<_NfwRow> get _filtered {
    if (_search.isEmpty) return _rows;
    return _rows
        .where((r) =>
            (r.employeeName?.toLowerCase().contains(_search) ?? false) ||
            (r.workType.toLowerCase().contains(_search)) ||
            (r.description?.toLowerCase().contains(_search) ?? false))
        .toList();
  }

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
              const SizedBox(height: 16),
              _buildFilterCard(),
              const SizedBox(height: 16),
              Expanded(
                child: !_fetched && !_loadingData
                    ? _buildPrompt()
                    : _loadingData
                        ? const Center(child: CupertinoActivityIndicator(radius: 14))
                        : _dataError != null
                            ? _buildError()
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

  Widget _buildHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Non-Field Work',
            style: AppTypography.title1.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            'Non-Field Work / Non-Field Work',
            style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
          ),
        ],
      );

  // ── Filter card ───────────────────────────────────────────────────────────

  Widget _buildFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Collecting / Sourcing Executives',
            style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          _loadingExecs ? const CupertinoActivityIndicator(radius: 10) : _buildExecDropdown(),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildMonthTile()),
              const SizedBox(width: 12),
              _ActionBtn(
                label: 'Filter',
                color: const Color(0xFF1B5E20),
                icon: CupertinoIcons.search,
                onTap: () => _fetchData(page: 1),
              ),
              const SizedBox(width: 8),
              _ActionBtn(
                label: 'Reset',
                color: AppColors.textSecondary,
                icon: CupertinoIcons.refresh,
                onTap: _reset,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExecDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(8),
        color: AppColors.systemBackground,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<_ExecOpt>(
          value: _selExec,
          isExpanded: true,
          hint: Text('All executives', style: AppTypography.footnote.copyWith(color: AppColors.textTertiary)),
          icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
          items: _execs
              .map((e) => DropdownMenuItem(
                    value: e,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(e.name,
                            style: AppTypography.footnote
                                .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                        Text(e.roleName, style: AppTypography.caption.copyWith(color: AppColors.textTertiary)),
                      ],
                    ),
                  ))
              .toList(),
          onChanged: (v) => setState(() => _selExec = v),
        ),
      ),
    );
  }

  Widget _buildMonthTile() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Month',
            style: AppTypography.footnote.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.inputBorder),
            borderRadius: BorderRadius.circular(8),
            color: AppColors.systemBackground,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<DateTime>(
              value: _selMonth,
              isExpanded: true,
              icon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
              items: _getMonthOptions()
                  .map((month) => DropdownMenuItem(
                        value: month,
                        child: Text(
                          DateFormat('MMMM, yyyy').format(month),
                          style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
                        ),
                      ))
                  .toList(),
              onChanged: (month) {
                if (month != null) {
                  setState(() => _selMonth = month);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  // ── Prompt / Error ────────────────────────────────────────────────────────

  Widget _buildPrompt() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.briefcase, size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              'Select filters and tap Filter to load records',
              textAlign: TextAlign.center,
              style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      );

  Widget _buildError() => Center(
        child: Text(_dataError!, style: AppTypography.footnote.copyWith(color: AppColors.danger)),
      );

  // ── Table (web / wide) ────────────────────────────────────────────────────

  Widget _buildTableCard() {
    final rows = _filtered;
    final totalPages = (_total / _pageSize).ceil().clamp(1, 999);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          // Search + count bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: CupertinoSearchTextField(
                      controller: _searchCtrl,
                      placeholder: 'Search employee, work type...',
                      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Show $_pageSize entries',
                  style: AppTypography.footnote.copyWith(color: AppColors.textTertiary),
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
                              style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...rows.asMap().entries.map((e) => _buildTableRow(e.key, e.value)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_total > 0) _buildPagination(totalPages),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    const hStyle = TextStyle(
      fontFamily: '.SF Pro Text',
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: AppColors.textSecondary,
    );
    return Container(
      color: const Color(0xFFF8F9FA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: _kSlNo, child: const Text('Sl No', style: hStyle)),
          SizedBox(width: _kEmp, child: const Text('Employee Name', style: hStyle)),
          SizedBox(width: _kDate, child: const Text('Visit Date', style: hStyle)),
          SizedBox(width: _kActions, child: const Text('Actions', style: hStyle)),
        ],
      ),
    );
  }

  Widget _buildTableRow(int idx, _NfwRow row) {
    final offset = (_page - 1) * _pageSize;
    final slNo = offset + idx + 1;
    final isEven = idx.isEven;

    return Container(
      color: isEven ? Colors.white : const Color(0xFFFAFAFA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: _kSlNo, child: _cellText('$slNo', bold: true)),
          SizedBox(
            width: _kEmp,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _cellText(row.employeeName ?? '—', bold: true),
                if (row.employeeCode != null)
                  Text(row.employeeCode!,
                      style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 11, color: AppColors.textTertiary)),
              ],
            ),
          ),
          SizedBox(width: _kDate, child: _cellText(row.formattedDate)),
          SizedBox(width: _kActions, child: _ViewBtn(onTap: () => _showDetail(row))),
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
            'Page $_page of $totalPages  ·  $_total total',
            style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
          ),
          Row(
            children: [
              _PagBtn(
                label: 'Previous',
                icon: CupertinoIcons.chevron_left,
                enabled: _page > 1,
                onTap: () => _fetchData(page: _page - 1),
              ),
              const SizedBox(width: 6),
              _PagBtn(
                label: 'Next',
                icon: CupertinoIcons.chevron_right,
                enabled: _page < totalPages,
                onTap: () => _fetchData(page: _page + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Card list (mobile) ────────────────────────────────────────────────────

  Widget _buildCardList() {
    final rows = _filtered;
    if (rows.isEmpty) {
      return Center(
        child: Text(
          'No data available in table',
          style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _MobileCard(row: rows[i], onView: () => _showDetail(rows[i])),
    );
  }

  // ── Detail dialog ─────────────────────────────────────────────────────────

  void _showDetail(_NfwRow row) {
    showDialog(
      context: context,
      builder: (_) => _DetailDialog(row: row),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _cellText(String v, {bool bold = false}) => Text(
        v,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 13,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
          color: AppColors.textPrimary,
        ),
      );
}

// ── Non-Field Work row data ───────────────────────────────────────────────────

class _NfwRow {
  final int id;
  final String? employeeName;
  final String? employeeCode;
  final String? employeeRole;
  final DateTime workDate;
  final String workType;
  final String? description;
  final String? remarks;
  final DateTime createdAt;

  const _NfwRow({
    required this.id,
    this.employeeName,
    this.employeeCode,
    this.employeeRole,
    required this.workDate,
    required this.workType,
    this.description,
    this.remarks,
    required this.createdAt,
  });

  factory _NfwRow.fromJson(Map<String, dynamic> j) => _NfwRow(
        id: (j['id'] as num).toInt(),
        employeeName: j['employee_name']?.toString(),
        employeeCode: j['employee_code']?.toString(),
        employeeRole: j['employee_role']?.toString(),
        workDate: DateTime.tryParse(j['work_date']?.toString() ?? '') ?? DateTime.now(),
        workType: j['work_type']?.toString() ?? 'Office Work',
        description: j['description']?.toString(),
        remarks: j['remarks']?.toString(),
        createdAt: DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      );

  String get formattedDate => DateFormat('dd MMM yyyy').format(workDate);
}

// ── Exec option ───────────────────────────────────────────────────────────────

class _ExecOpt {
  final int id;
  final String name;
  final String roleName;
  const _ExecOpt({required this.id, required this.name, required this.roleName});
  factory _ExecOpt.fromJson(Map<String, dynamic> j) => _ExecOpt(
        id: j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['name'] ?? j['full_name'] ?? '').toString(),
        roleName: (j['role_name'] ?? j['role'] ?? '').toString(),
      );
  @override
  bool operator ==(Object o) => o is _ExecOpt && o.id == id;
  @override
  int get hashCode => id.hashCode;
}

// ── View button ───────────────────────────────────────────────────────────────

class _ViewBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _ViewBtn({required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            'View',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      );
}

// ── Action button (Filter / Reset) ────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.color, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: Colors.white),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text', fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
            ],
          ),
        ),
      );
}

// ── Pagination button ─────────────────────────────────────────────────────────

class _PagBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _PagBtn({required this.label, required this.icon, required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: enabled ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: enabled ? AppColors.primary.withOpacity(0.3) : AppColors.separator,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: enabled ? AppColors.primary : AppColors.textTertiary),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: enabled ? AppColors.primary : AppColors.textTertiary)),
            ],
          ),
        ),
      );
}

// ── Mobile card ───────────────────────────────────────────────────────────────

class _MobileCard extends StatelessWidget {
  final _NfwRow row;
  final VoidCallback onView;
  const _MobileCard({required this.row, required this.onView});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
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
                      Text(row.employeeName ?? '—',
                          style: const TextStyle(
                              fontFamily: '.SF Pro Text',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      if (row.employeeCode != null)
                        Text(row.employeeCode!,
                            style: const TextStyle(
                                fontFamily: '.SF Pro Text', fontSize: 12, color: AppColors.textTertiary)),
                    ],
                  ),
                ),
                _ViewBtn(onTap: onView),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(CupertinoIcons.calendar, size: 12, color: AppColors.textTertiary),
                const SizedBox(width: 6),
                Text(row.formattedDate,
                    style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 13, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(CupertinoIcons.briefcase, size: 12, color: AppColors.textTertiary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(row.workType,
                      style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 13, color: AppColors.textSecondary),
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ],
        ),
      );
}

// ── Detail dialog ─────────────────────────────────────────────────────────────

class _DetailDialog extends StatefulWidget {
  final _NfwRow row;
  const _DetailDialog({required this.row});
  @override
  State<_DetailDialog> createState() => _DetailDialogState();
}

class _DetailDialogState extends State<_DetailDialog> {
  Map<String, dynamic>? _detail;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.get(UrlApi.nonFieldWorkDetail(widget.row.id));
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _detail = res['data'] as Map<String, dynamic>?;
        _loading = false;
      });
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Failed to load details';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 520),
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
                    'Non-Field Work Details',
                    style: TextStyle(
                        fontFamily: '.SF Pro Display',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(CupertinoIcons.xmark_circle_fill, size: 22, color: AppColors.textTertiary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, thickness: 0.5),
              const SizedBox(height: 12),
              if (_loading)
                const Center(child: CupertinoActivityIndicator(radius: 14))
              else if (_error != null)
                Text(_error!, style: AppTypography.footnote.copyWith(color: AppColors.danger))
              else
                Flexible(
                  child: SingleChildScrollView(
                    child: _buildContent(_detail!),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> d) {
    final workDate = d['work_date'] != null
        ? DateFormat('dd MMM yyyy').format(DateTime.tryParse(d['work_date'].toString()) ?? DateTime.now())
        : '—';
    final createdAt = d['created_at'] != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.tryParse(d['created_at'].toString()) ?? DateTime.now())
        : '—';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DRow(label: 'Employee', value: d['employee_name']?.toString() ?? '—'),
        if (d['employee_code'] != null) _DRow(label: 'Emp ID', value: d['employee_code'].toString()),
        if (d['employee_role'] != null) _DRow(label: 'Role', value: d['employee_role'].toString()),
        if (d['employee_email'] != null) _DRow(label: 'Email', value: d['employee_email'].toString()),
        const SizedBox(height: 6),
        const Divider(height: 1, thickness: 0.5),
        const SizedBox(height: 6),
        _DRow(label: 'Work Date', value: workDate),
        _DRow(label: 'Work Type', value: d['work_type']?.toString() ?? '—'),
        if (d['description'] != null && d['description'].toString().isNotEmpty)
          _DRow(label: 'Description', value: d['description'].toString()),
        if (d['remarks'] != null && d['remarks'].toString().isNotEmpty)
          _DRow(label: 'Remarks', value: d['remarks'].toString()),
        const SizedBox(height: 6),
        _DRow(label: 'Recorded', value: createdAt),
      ],
    );
  }
}

class _DRow extends StatelessWidget {
  final String label;
  final String value;
  const _DRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 100,
              child: Text(label,
                  style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 13, color: AppColors.textSecondary)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary)),
            ),
          ],
        ),
      );
}
