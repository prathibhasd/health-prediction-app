import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Column widths ─────────────────────────────────────────────────────────────
const double _kSlNo = 52;
const double _kEmp = 170;
const double _kDate = 110;
const double _kStatus = 100;
const double _kMgr = 100;
const double _kCa = 100;
const double _kActions = 150;
const double _kCellSum = _kSlNo + _kEmp + _kDate + _kStatus + _kMgr + _kCa + _kActions;
const double _kTableW = _kCellSum + 32;

/// Company Admin (role_id = 2) — Pending DCR Submits screen.
/// Lists DCRs with status = 'pending'; CA can "Final Submit" each one.
class PendingDcrSubmitPage extends StatefulWidget {
  const PendingDcrSubmitPage({super.key});

  @override
  State<PendingDcrSubmitPage> createState() => _PendingDcrSubmitPageState();
}

class _PendingDcrSubmitPageState extends State<PendingDcrSubmitPage> {
  // ── Filter state ──────────────────────────────────────────────────────────
  List<_ExecOpt> _execs = [];
  _ExecOpt? _selExec;
  bool _loadingExecs = true;
  late DateTime _selMonth;

  // ── Data ──────────────────────────────────────────────────────────────────
  List<_DcrRow> _rows = [];
  bool _loadingData = false;
  String? _dataError;
  bool _fetched = false;

  // ── Pagination ────────────────────────────────────────────────────────────
  int _page = 1;
  int _pageSize = 10;
  int _total = 0;

  // ── Search ────────────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';

  // ── Action state ──────────────────────────────────────────────────────────
  int? _submittingId; // id of row being submitted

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
    final res = await ApiService.get(UrlApi.dcrPendingSubmits, queryParams: params);
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      final raw = data is Map ? data['submissions'] : null;
      final pageMap = data is Map ? (data['pagination'] as Map<String, dynamic>? ?? {}) : <String, dynamic>{};
      setState(() {
        _rows = (raw is List ? raw : <dynamic>[]).map((e) => _DcrRow.fromJson(e as Map<String, dynamic>)).toList();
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

  // ── Final Submit ──────────────────────────────────────────────────────────

  Future<void> _confirmFinalSubmit(_DcrRow row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDialog(agentName: row.agentName ?? 'this agent'),
    );
    if (confirmed != true || !mounted) return;
    await _doFinalSubmit(row);
  }

  Future<void> _doFinalSubmit(_DcrRow row) async {
    setState(() => _submittingId = row.id);
    final res = await ApiService.patch(UrlApi.dcrFinalSubmit(row.id), {});
    if (!mounted) return;
    setState(() => _submittingId = null);
    if (res['success'] == true) {
      // Remove submitted row from list optimistically and refresh
      setState(() => _rows.removeWhere((r) => r.id == row.id));
      _showSnack('DCR final submitted successfully', success: true);
      // Full refresh to sync pagination totals
      await _fetchData(page: _page);
    } else {
      _showSnack(res['error']?.toString() ?? 'Final submit failed');
    }
  }

  void _showSnack(String msg, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success ? const Color(0xFF1B5E20) : AppColors.danger,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── Filtered rows ─────────────────────────────────────────────────────────

  List<_DcrRow> get _filtered {
    if (_search.isEmpty) return _rows;
    return _rows
        .where((r) =>
            (r.agentName?.toLowerCase().contains(_search) ?? false) ||
            (r.agentEmployeeId?.toLowerCase().contains(_search) ?? false))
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
            'Pending DCR Submits',
            style: AppTypography.title1.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            'Pending DCR Submits / Pending DCR Submit',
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
          hint: Text('All agents', style: AppTypography.footnote.copyWith(color: AppColors.textTertiary)),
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
            const Icon(CupertinoIcons.clock, size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              'Select filters and tap Filter to load pending DCRs',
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
                      placeholder: 'Search employee, ID...',
                      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Show ${_pageSize} entries',
                  style: AppTypography.footnote.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5),
          // Table — header always visible; "no data" row when empty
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
          SizedBox(width: _kEmp, child: const Text('Employee', style: hStyle)),
          SizedBox(width: _kDate, child: const Text('Visit Date', style: hStyle)),
          SizedBox(width: _kStatus, child: const Text('Status', style: hStyle)),
          SizedBox(width: _kMgr, child: const Text('Mgr Status', style: hStyle)),
          SizedBox(width: _kCa, child: const Text('CA Status', style: hStyle)),
          SizedBox(width: _kActions, child: const Text('Actions', style: hStyle)),
        ],
      ),
    );
  }

  Widget _buildTableRow(int idx, _DcrRow row) {
    final offset = (_page - 1) * _pageSize;
    final slNo = offset + idx + 1;
    final isEven = idx.isEven;
    final isBusy = _submittingId == row.id;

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
                  _cellText(row.agentName ?? '—', bold: true),
                  if (row.agentEmployeeId != null)
                    Text(row.agentEmployeeId!,
                        style:
                            const TextStyle(fontFamily: '.SF Pro Text', fontSize: 11, color: AppColors.textTertiary)),
                ],
              )),
          SizedBox(width: _kDate, child: _cellText(row.formattedDate)),
          SizedBox(width: _kStatus, child: _StatusChip(label: row.status)),
          SizedBox(width: _kMgr, child: _StatusChip(label: row.mgrStatus)),
          SizedBox(width: _kCa, child: _StatusChip(label: row.caStatus)),
          SizedBox(
            width: _kActions,
            child: isBusy
                ? const SizedBox(width: 20, height: 20, child: CupertinoActivityIndicator(radius: 9))
                : _SubmitBtn(onTap: () => _confirmFinalSubmit(row)),
          ),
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
      itemBuilder: (_, i) => _MobileCard(
        row: rows[i],
        isBusy: _submittingId == rows[i].id,
        onSubmit: () => _confirmFinalSubmit(rows[i]),
      ),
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

// ── DCR row data ──────────────────────────────────────────────────────────────

class _DcrRow {
  final int id;
  final String? agentName;
  final String? agentEmployeeId;
  final String? agentRole;
  final DateTime submissionDate;
  final DateTime? visitDate;
  final String status;
  final String mgrStatus;
  final String caStatus;
  final String? managerRemarks;
  final String? caRemarks;

  const _DcrRow({
    required this.id,
    this.agentName,
    this.agentEmployeeId,
    this.agentRole,
    required this.submissionDate,
    this.visitDate,
    required this.status,
    required this.mgrStatus,
    required this.caStatus,
    this.managerRemarks,
    this.caRemarks,
  });

  factory _DcrRow.fromJson(Map<String, dynamic> j) => _DcrRow(
        id: (j['id'] as num).toInt(),
        agentName: j['agent_name']?.toString(),
        agentEmployeeId: j['agent_employee_id']?.toString(),
        agentRole: j['agent_role']?.toString(),
        submissionDate: DateTime.tryParse(j['submission_date']?.toString() ?? '') ?? DateTime.now(),
        visitDate: j['visit_date'] != null ? DateTime.tryParse(j['visit_date'].toString()) : null,
        status: j['status']?.toString() ?? 'pending',
        mgrStatus: j['manager_status']?.toString() ?? 'pending',
        caStatus: j['ca_status']?.toString() ?? 'pending',
        managerRemarks: j['manager_remarks']?.toString(),
        caRemarks: j['ca_remarks']?.toString(),
      );

  String get formattedDate {
    final d = visitDate ?? submissionDate;
    return DateFormat('dd MMM yyyy').format(d);
  }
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

// ── Status chip ───────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final String label;
  const _StatusChip({required this.label});

  Color get _bg {
    switch (label.toLowerCase()) {
      case 'approved':
        return const Color(0xFFDCFCE7);
      case 'rejected':
        return const Color(0xFFFFE4E4);
      case 'submitted':
        return const Color(0xFFE0F2FE);
      case 'pending':
        return const Color(0xFFFFF3CD);
      default:
        return const Color(0xFFF0F0F0);
    }
  }

  Color get _fg {
    switch (label.toLowerCase()) {
      case 'approved':
        return const Color(0xFF166534);
      case 'rejected':
        return const Color(0xFF991B1B);
      case 'submitted':
        return const Color(0xFF0369A1);
      case 'pending':
        return const Color(0xFF92400E);
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _fg,
          ),
        ),
      );
}

// ── Final Submit button ───────────────────────────────────────────────────────

class _SubmitBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _SubmitBtn({required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF1B5E20),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            'Final DCR Submit',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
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
  final _DcrRow row;
  final bool isBusy;
  final VoidCallback onSubmit;
  const _MobileCard({required this.row, required this.isBusy, required this.onSubmit});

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
                      Text(row.agentName ?? '—',
                          style: const TextStyle(
                              fontFamily: '.SF Pro Text',
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      if (row.agentEmployeeId != null)
                        Text(row.agentEmployeeId!,
                            style: const TextStyle(
                                fontFamily: '.SF Pro Text', fontSize: 12, color: AppColors.textTertiary)),
                    ],
                  ),
                ),
                isBusy
                    ? const SizedBox(width: 20, height: 20, child: CupertinoActivityIndicator(radius: 9))
                    : _SubmitBtn(onTap: onSubmit),
              ],
            ),
            const SizedBox(height: 8),
            _MobileRow(icon: CupertinoIcons.calendar, label: row.formattedDate),
            const SizedBox(height: 8),
            Row(
              children: [
                _StatusChip(label: row.status),
                const SizedBox(width: 6),
                _StatusChip(label: row.mgrStatus),
                const SizedBox(width: 6),
                _StatusChip(label: row.caStatus),
              ],
            ),
          ],
        ),
      );
}

class _MobileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MobileRow({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 12, color: AppColors.textTertiary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(label,
                style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 13, color: AppColors.textSecondary),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      );
}

// ── Confirmation dialog ───────────────────────────────────────────────────────

class _ConfirmDialog extends StatelessWidget {
  final String agentName;
  const _ConfirmDialog({required this.agentName});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        'Confirm Submission',
        style: TextStyle(
          fontFamily: '.SF Pro Display',
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      content: Text(
        'Are you sure you want to submit the DCR for $agentName?\n\n'
        'This will mark the DCR as submitted and cannot be undone.',
        style: const TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pop(context, false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.systemBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.separator),
                  ),
                  child: const Center(
                    child: Text('Cancel',
                        style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pop(context, true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B5E20),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text('Yes, Submit',
                        style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
