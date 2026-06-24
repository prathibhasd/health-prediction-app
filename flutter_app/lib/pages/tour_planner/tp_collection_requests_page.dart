import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Column widths ─────────────────────────────────────────────────────────────
const double _kSlNo = 52;
const double _kAgent = 160;
const double _kDate = 110;
const double _kCity = 130;
const double _kEditReq = 180;
const double _kComments = 180;
const double _kActions = 80;
const double _kCellSum = _kSlNo + _kAgent + _kDate + _kCity + _kEditReq + _kComments + _kActions;
const double _kTableW = _kCellSum + 32;

/// Company Admin (role_id = 2) — view-only Tour Plan Collection Requests.
class TpCollectionRequestsPage extends StatefulWidget {
  const TpCollectionRequestsPage({super.key});

  @override
  State<TpCollectionRequestsPage> createState() => _TpCollectionRequestsPageState();
}

class _TpCollectionRequestsPageState extends State<TpCollectionRequestsPage> {
  // ── Filter state ──────────────────────────────────────────────────────────
  List<_ExecOpt> _execs = [];
  _ExecOpt? _selExec;
  bool _loadingExecs = true;
  late DateTime _selMonth;

  // ── Data ──────────────────────────────────────────────────────────────────
  List<_TpRow> _rows = [];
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
    final res = await ApiService.get(UrlApi.tpCollectionRequests, queryParams: params);
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      final raw = data is Map ? data['requests'] : null;
      final pageMap = data is Map ? (data['pagination'] as Map<String, dynamic>? ?? {}) : <String, dynamic>{};
      setState(() {
        _rows = (raw is List ? raw : <dynamic>[]).map((e) => _TpRow.fromJson(e as Map<String, dynamic>)).toList();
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

  // ── Filtered rows (client-side search) ────────────────────────────────────

  List<_TpRow> get _filtered {
    if (_search.isEmpty) return _rows;
    return _rows
        .where((r) =>
            (r.agentName?.toLowerCase().contains(_search) ?? false) ||
            (r.city?.toLowerCase().contains(_search) ?? false) ||
            (r.bloodBankName?.toLowerCase().contains(_search) ?? false) ||
            (r.remarks?.toLowerCase().contains(_search) ?? false))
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
            'Tour Plan Collection Requests',
            style: AppTypography.title1.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            'Tour Plan Collection Requests / View',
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
            'View Collection Requests',
            style: AppTypography.headline.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Text(
            'Agent',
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
          hint: Text(
            'All agents',
            style: AppTypography.footnote.copyWith(color: AppColors.textTertiary),
          ),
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
            const Icon(CupertinoIcons.doc_text_search, size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text(
              'Select filters and tap Filter to load requests',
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
                      placeholder: 'Search agent, city, blood bank...',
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
          // Table — always render header, show "no data" row when empty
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
          // Pagination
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
          SizedBox(width: _kAgent, child: const Text('Agent', style: hStyle)),
          SizedBox(width: _kDate, child: const Text('Visit Date', style: hStyle)),
          SizedBox(width: _kCity, child: const Text('City', style: hStyle)),
          SizedBox(width: _kEditReq, child: const Text('Edit Request', style: hStyle)),
          SizedBox(width: _kComments, child: const Text('Comments', style: hStyle)),
          SizedBox(width: _kActions, child: const Text('Actions', style: hStyle)),
        ],
      ),
    );
  }

  Widget _buildTableRow(int idx, _TpRow row) {
    final offset = (_page - 1) * _pageSize;
    final slNo = offset + idx + 1;
    final isEven = idx.isEven;

    return Container(
      color: isEven ? Colors.white : const Color(0xFFFAFAFA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: _kSlNo, child: _cellText('$slNo', bold: true)),
          SizedBox(width: _kAgent, child: _cellText(row.agentName ?? '—')),
          SizedBox(width: _kDate, child: _cellText(row.formattedDate)),
          SizedBox(width: _kCity, child: _cellText(row.city ?? '—')),
          SizedBox(width: _kEditReq, child: _cellText(row.remarks ?? '—')),
          SizedBox(width: _kComments, child: _cellText(row.rejectionRemarks ?? '—')),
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
                icon: CupertinoIcons.chevron_left,
                label: 'Previous',
                enabled: _page > 1,
                onTap: () => _fetchData(page: _page - 1),
              ),
              const SizedBox(width: 6),
              _PagBtn(
                icon: CupertinoIcons.chevron_right,
                label: 'Next',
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

  void _showDetail(_TpRow row) {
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

// ── Tour Plan row data ─────────────────────────────────────────────────────────

class _TpRow {
  final int id;
  final String? agentName;
  final String? agentRole;
  final String? agentEmployeeId;
  final DateTime planDate;
  final String? city;
  final String? bloodBankName;
  final String? status;
  final String? tpTypeLabel;
  final String? tpTypeColor;
  final String? remarks;
  final String? rejectionRemarks;
  final String? createdByName;
  final int? collectionReportId;
  final String? warehouseName;
  final String? transportMode;
  final double? totalInvoicePrice;

  const _TpRow({
    required this.id,
    this.agentName,
    this.agentRole,
    this.agentEmployeeId,
    required this.planDate,
    this.city,
    this.bloodBankName,
    this.status,
    this.tpTypeLabel,
    this.tpTypeColor,
    this.remarks,
    this.rejectionRemarks,
    this.createdByName,
    this.collectionReportId,
    this.warehouseName,
    this.transportMode,
    this.totalInvoicePrice,
  });

  factory _TpRow.fromJson(Map<String, dynamic> j) => _TpRow(
        id: (j['id'] as num).toInt(),
        agentName: j['agent_name']?.toString(),
        agentRole: j['agent_role']?.toString(),
        agentEmployeeId: j['agent_employee_id']?.toString(),
        planDate: DateTime.tryParse(j['plan_date']?.toString() ?? '') ?? DateTime.now(),
        city: j['city']?.toString(),
        bloodBankName: j['blood_bank_name']?.toString(),
        status: j['status']?.toString(),
        tpTypeLabel: j['tp_type_label']?.toString(),
        tpTypeColor: j['tp_type_color']?.toString(),
        remarks: j['remarks']?.toString(),
        rejectionRemarks: j['rejection_remarks']?.toString(),
        createdByName: j['created_by_name']?.toString(),
        collectionReportId: j['collection_report_id'] != null ? (j['collection_report_id'] as num).toInt() : null,
        warehouseName: j['warehouse_name']?.toString(),
        transportMode: j['transport_mode']?.toString(),
        totalInvoicePrice: (j['total_invoice_price'] as num?)?.toDouble(),
      );

  String get formattedDate => DateFormat('dd MMM yyyy').format(planDate);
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
      case 'pending':
        return const Color(0xFFFFF3CD);
      case 'submitted':
        return const Color(0xFFE0F2FE);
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
      case 'pending':
        return const Color(0xFF92400E);
      case 'submitted':
        return const Color(0xFF0369A1);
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
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _fg,
          ),
        ),
      );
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
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;
  const _PagBtn({required this.icon, required this.label, required this.enabled, required this.onTap});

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
              Text(
                label,
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: enabled ? AppColors.primary : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      );
}

// ── Mobile card ───────────────────────────────────────────────────────────────

class _MobileCard extends StatelessWidget {
  final _TpRow row;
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
                  child: Text(
                    row.agentName ?? '—',
                    style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                ),
                _ViewBtn(onTap: onView),
              ],
            ),
            const SizedBox(height: 6),
            _MobileRow(icon: CupertinoIcons.calendar, label: row.formattedDate),
            if (row.city != null) _MobileRow(icon: CupertinoIcons.location, label: row.city!),
            if (row.bloodBankName != null) _MobileRow(icon: CupertinoIcons.building_2_fill, label: row.bloodBankName!),
            if (row.tpTypeLabel != null) _MobileRow(icon: CupertinoIcons.tag, label: row.tpTypeLabel!),
            const SizedBox(height: 8),
            if (row.status != null) _StatusChip(label: row.status!),
          ],
        ),
      );
}

class _MobileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MobileRow({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(icon, size: 12, color: AppColors.textTertiary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 13, color: AppColors.textSecondary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}

// ── Detail dialog ─────────────────────────────────────────────────────────────

class _DetailDialog extends StatefulWidget {
  final _TpRow row;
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
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final res = await ApiService.get(UrlApi.tpCollectionRequest(widget.row.id));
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
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 600),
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
                    'Tour Plan Details',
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
                    child: _buildDetailContent(_detail!),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailContent(Map<String, dynamic> d) {
    final fmt = NumberFormat('#,##0.00');
    final status = d['status']?.toString() ?? '—';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DRow(label: 'Agent', value: d['agent_name']?.toString() ?? '—'),
        _DRow(label: 'Role', value: d['agent_role']?.toString() ?? '—'),
        if (d['agent_employee_id'] != null) _DRow(label: 'Emp ID', value: d['agent_employee_id'].toString()),
        _DRow(label: 'Visit Date', value: d['plan_date_fmt']?.toString() ?? d['plan_date']?.toString() ?? '—'),
        _DRow(label: 'Blood Bank', value: d['blood_bank_name']?.toString() ?? '—'),
        _DRow(label: 'City', value: d['city']?.toString() ?? '—'),
        _DRow(label: 'Plan Type', value: d['tp_type_label']?.toString() ?? '—'),
        if (d['quantity'] != null) _DRow(label: 'Quantity', value: d['quantity'].toString()),
        if (d['plan_time'] != null) _DRow(label: 'Plan Time', value: d['plan_time'].toString()),
        const SizedBox(height: 10),
        // Approval status
        const Text(
          'Status',
          style: TextStyle(
              fontFamily: '.SF Pro Text', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        _StatusChip(label: status),
        if (d['rejection_remarks'] != null) ...[
          const SizedBox(height: 8),
          _DRow(label: 'Comments', value: d['rejection_remarks'].toString()),
        ],
        if (d['remarks'] != null) ...[
          const SizedBox(height: 4),
          _DRow(label: 'Edit Request', value: d['remarks'].toString()),
        ],
        // Collection report section
        if (d['collection_report_id'] != null) ...[
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 0.5),
          const SizedBox(height: 10),
          const Text(
            'Collection Report',
            style: TextStyle(
                fontFamily: '.SF Pro Text', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          if (d['warehouse_name'] != null) _DRow(label: 'Warehouse', value: d['warehouse_name'].toString()),
          if (d['transport_mode'] != null) _DRow(label: 'Transport', value: d['transport_mode'].toString()),
          if (d['courier_name'] != null) _DRow(label: 'Courier', value: d['courier_name'].toString()),
          if (d['boxes_count'] != null) _DRow(label: 'Boxes', value: d['boxes_count'].toString()),
          if (d['litres_collected'] != null) _DRow(label: 'Litres', value: d['litres_collected'].toString()),
          if (d['total_invoice_price'] != null)
            _DRow(label: 'Invoice Total', value: '₹ ${fmt.format((d['total_invoice_price'] as num).toDouble())}'),
        ],
        // Linked expenses
        if (d['expenses'] is List && (d['expenses'] as List).isNotEmpty) ...[
          const SizedBox(height: 14),
          const Divider(height: 1, thickness: 0.5),
          const SizedBox(height: 10),
          const Text(
            'Linked Expenses',
            style: TextStyle(
                fontFamily: '.SF Pro Text', fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          ...(d['expenses'] as List).map((e) {
            final exp = e as Map<String, dynamic>;
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    exp['expense_date']?.toString() ?? '—',
                    style: const TextStyle(fontFamily: '.SF Pro Text', fontSize: 13, color: AppColors.textSecondary),
                  ),
                  Row(
                    children: [
                      Text(
                        '₹ ${fmt.format((exp['total_price'] as num?)?.toDouble() ?? 0)}',
                        style: const TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 8),
                      _StatusChip(label: exp['status']?.toString() ?? 'pending'),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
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
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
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
