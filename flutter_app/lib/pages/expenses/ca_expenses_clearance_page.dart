import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tp_expense_model.dart';
import '../../url_api.dart';

// ── Status parser ─────────────────────────────────────────────────────────────
TpExpenseStatus _parseTpExpStatus(dynamic v) {
  switch (v?.toString()) {
    case 'approved': return TpExpenseStatus.approved;
    case 'rejected': return TpExpenseStatus.rejected;
    case 'flagged':  return TpExpenseStatus.flagged;
    case 'partially_approved': return TpExpenseStatus.partially_approved;
    case 'processed': return TpExpenseStatus.processed;
    default:         return TpExpenseStatus.pending;
  }
}

// ── Column widths ─────────────────────────────────────────────────────────────
const double _kSlNo     = 52;
const double _kExec     = 160;
const double _kTpType   = 110;
const double _kDate     = 110;
const double _kBloodBnk = 170;
const double _kDcrStat  = 100;
const double _kMgrStat  = 100;
const double _kCaStat   = 100;
const double _kActions  = 90;
const double _kCellSum  = _kSlNo + _kExec + _kTpType + _kDate +
    _kBloodBnk + _kDcrStat + _kMgrStat + _kCaStat + _kActions;
const double _kTableW   = _kCellSum + 32;

/// Company Admin (role_id = 2) — view-only expense clearance screen.
class CaExpensesClearancePage extends StatefulWidget {
  const CaExpensesClearancePage({super.key});

  @override
  State<CaExpensesClearancePage> createState() =>
      _CaExpensesClearancePageState();
}

class _CaExpensesClearancePageState extends State<CaExpensesClearancePage> {
  // ── Filter state ─────────────────────────────────────────────────────────
  List<_ExecOpt> _execs        = [];
  _ExecOpt?      _selExec;
  bool           _loadingExecs = true;
  late DateTime  _selMonth;

  // ── Data ─────────────────────────────────────────────────────────────────
  List<_ExpRow>  _rows         = [];
  bool           _loadingData  = false;
  String?        _dataError;
  bool           _fetched      = false;

  // ── Pagination ────────────────────────────────────────────────────────────
  int _page     = 1;
  int _pageSize = 10;
  int _total    = 0;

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

  // ── Executives ────────────────────────────────────────────────────────────

  Future<void> _loadExecs() async {
    final res = await ApiService.get(UrlApi.executivesList);
    if (!mounted) return;
    final raw = res['data'];
    setState(() {
      _execs        = (raw is List ? raw : <dynamic>[])
          .map((e) => _ExecOpt.fromJson(e as Map<String, dynamic>))
          .toList();
      _loadingExecs = false;
    });
  }

  // ── Fetch data ────────────────────────────────────────────────────────────

  Future<void> _fetchData({int page = 1}) async {
    setState(() { _loadingData = true; _dataError = null; _fetched = false; });
    final params = <String, String>{
      'page':  '$page',
      'limit': '$_pageSize',
      'month': DateFormat('yyyy-MM').format(_selMonth),
      if (_selExec != null) 'userId': '${_selExec!.id}',
    };
    final res = await ApiService.get(UrlApi.tpExpenses, queryParams: params);
    if (!mounted) return;
    if (res['success'] == true) {
      final data    = res['data'] as Map<String, dynamic>? ?? {};
      final raw     = data['expenses'];
      final pageMap = data['pagination'] as Map<String, dynamic>? ?? {};
      setState(() {
        _rows        = (raw is List ? raw : <dynamic>[])
            .map((e) => _ExpRow.fromJson(e as Map<String, dynamic>))
            .toList();
        _total       = (pageMap['total'] as num?)?.toInt() ?? 0;
        _page        = page;
        _loadingData = false;
        _fetched     = true;
      });
    } else {
      setState(() {
        _dataError   = res['error']?.toString() ?? 'Failed to load data';
        _loadingData = false;
        _fetched     = true;
      });
    }
  }

  void _reset() {
    setState(() {
      _selExec = null;
      final now = DateTime.now();
      _selMonth = DateTime(now.year, now.month);
      _rows     = [];
      _fetched  = false;
      _search   = '';
    });
    _searchCtrl.clear();
  }

  // ── Month picker ──────────────────────────────────────────────────────────

  void _pickMonth() {
    DateTime temp = _selMonth;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 300,
        color: AppColors.cardBackground,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  child: const Text('Cancel',
                      style: TextStyle(color: AppColors.danger)),
                  onPressed: () => Navigator.pop(context),
                ),
                CupertinoButton(
                  child: const Text('Done',
                      style: TextStyle(color: AppColors.primary)),
                  onPressed: () {
                    setState(() => _selMonth = DateTime(temp.year, temp.month));
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode:            CupertinoDatePickerMode.monthYear,
                initialDateTime: _selMonth,
                minimumDate:     DateTime(2020),
                maximumDate:     DateTime(DateTime.now().year + 1, 12),
                onDateTimeChanged: (d) => temp = d,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Filtered rows (client-side search) ────────────────────────────────────

  List<_ExpRow> get _filtered {
    if (_search.isEmpty) return _rows;
    return _rows.where((r) =>
        (r.userName?.toLowerCase().contains(_search) ?? false) ||
        (r.tourPlanName?.toLowerCase().contains(_search) ?? false) ||
        (r.tpType?.toLowerCase().contains(_search) ?? false)).toList();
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
          Text('Expenses Clearance',
              style: AppTypography.title1.copyWith(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('Expenses Clearance / Views',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary)),
        ],
      );

  // ── Filter card ───────────────────────────────────────────────────────────

  Widget _buildFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 8, offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Executive dropdown
          Text('Collecting / Sourcing Executive',
              style: AppTypography.footnote.copyWith(
                  color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          _loadingExecs
              ? const CupertinoActivityIndicator(radius: 10)
              : _buildExecDropdown(),
          const SizedBox(height: 12),
          Row(
            children: [
              // Month picker
              Expanded(child: _buildMonthTile()),
              const SizedBox(width: 12),
              // Filter button
              _ActionBtn(
                label: 'Filter',
                color: const Color(0xFF1B5E20),
                icon:  CupertinoIcons.search,
                onTap: () => _fetchData(page: 1),
              ),
              const SizedBox(width: 8),
              // Reset button
              _ActionBtn(
                label: 'Reset',
                color: AppColors.textSecondary,
                icon:  CupertinoIcons.refresh,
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
        border:       Border.all(color: AppColors.inputBorder),
        borderRadius: BorderRadius.circular(8),
        color:        AppColors.systemBackground,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<_ExecOpt>(
          value:       _selExec,
          isExpanded:  true,
          hint: Text('All executives',
              style: AppTypography.footnote
                  .copyWith(color: AppColors.textTertiary)),
          icon: const Icon(Icons.arrow_drop_down,
              color: AppColors.textSecondary),
          items: _execs.map((e) => DropdownMenuItem(
            value: e,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(e.name,
                    style: AppTypography.footnote.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600)),
                Text(e.roleName,
                    style: AppTypography.caption
                        .copyWith(color: AppColors.textTertiary)),
              ],
            ),
          )).toList(),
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
            style: AppTypography.footnote.copyWith(
                color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: _pickMonth,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              border:       Border.all(color: AppColors.inputBorder),
              borderRadius: BorderRadius.circular(8),
              color:        AppColors.systemBackground,
            ),
            child: Row(
              children: [
                const Icon(CupertinoIcons.calendar,
                    size: 15, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(DateFormat('MMMM, yyyy').format(_selMonth),
                    style: AppTypography.footnote
                        .copyWith(color: AppColors.textPrimary)),
                const Spacer(),
                const Icon(Icons.arrow_drop_down,
                    size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Prompt (before first fetch) ───────────────────────────────────────────

  Widget _buildPrompt() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.money_dollar_circle,
                size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 12),
            Text('Select filters and tap Filter to load expenses',
                textAlign: TextAlign.center,
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textSecondary)),
          ],
        ),
      );

  Widget _buildError() => Center(
        child: Text(_dataError!,
            style: AppTypography.footnote
                .copyWith(color: AppColors.danger)),
      );

  // ── Table (web / wide) ────────────────────────────────────────────────────

  Widget _buildTableCard() {
    final rows = _filtered;
    final totalPages = (_total / _pageSize).ceil().clamp(1, 999);

    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05),
              blurRadius: 8, offset: const Offset(0, 2))
        ],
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
                      placeholder: 'Search executive, blood bank...',
                      style: AppTypography.footnote
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text('${rows.length} record${rows.length == 1 ? '' : 's'}',
                    style: AppTypography.footnote
                        .copyWith(color: AppColors.textTertiary)),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 0.5),
          // Table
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
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Center(
                            child: Text(
                              'No records found',
                              style: AppTypography.subheadline
                                  .copyWith(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      else
                        ...rows.asMap().entries.map((e) =>
                            _buildTableRow(e.key, e.value)),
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
      fontFamily:  '.SF Pro Text',
      fontSize:    12,
      fontWeight:  FontWeight.w700,
      color:       AppColors.textSecondary,
    );
    return Container(
      color: const Color(0xFFF8F9FA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: _kSlNo,     child: const Text('Sl No', style: hStyle)),
          SizedBox(width: _kExec,     child: const Text('Executive', style: hStyle)),
          SizedBox(width: _kTpType,   child: const Text('TP Type', style: hStyle)),
          SizedBox(width: _kDate,     child: const Text('Visit Date', style: hStyle)),
          SizedBox(width: _kBloodBnk, child: const Text('Blood Bank', style: hStyle)),
          SizedBox(width: _kDcrStat,  child: const Text('DCR Status', style: hStyle)),
          SizedBox(width: _kMgrStat,  child: const Text('Mgr Status', style: hStyle)),
          SizedBox(width: _kCaStat,   child: const Text('CA Status', style: hStyle)),
          SizedBox(width: _kActions,  child: const Text('Actions', style: hStyle)),
        ],
      ),
    );
  }

  Widget _buildTableRow(int idx, _ExpRow row) {
    final offset   = (_page - 1) * _pageSize;
    final slNo     = offset + idx + 1;
    final isEven   = idx.isEven;

    return Container(
      color: isEven ? Colors.white : const Color(0xFFFAFAFA),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: _kSlNo,
              child: _cellText('$slNo', bold: true)),
          SizedBox(width: _kExec,
              child: _cellText(row.userName ?? '—')),
          SizedBox(width: _kTpType,
              child: _cellText(row.tpType ?? '—')),
          SizedBox(width: _kDate,
              child: _cellText(row.formattedDate)),
          SizedBox(width: _kBloodBnk,
              child: _cellText(row.tourPlanName ?? '—')),
          SizedBox(width: _kDcrStat,
              child: _StatusChip(label: row.dcrStatus ?? '—')),
          SizedBox(width: _kMgrStat,
              child: _StatusChip(label: row.mgrStatus ?? '—')),
          SizedBox(width: _kCaStat,
              child: _StatusChip(label: _expStatusLabel(row.status))),
          SizedBox(width: _kActions,
              child: _ViewBtn(onTap: () => _showDetail(row))),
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
            style: AppTypography.caption
                .copyWith(color: AppColors.textTertiary),
          ),
          Row(
            children: [
              _PagBtn(
                icon:    CupertinoIcons.chevron_left,
                enabled: _page > 1,
                onTap:   () => _fetchData(page: _page - 1),
              ),
              const SizedBox(width: 6),
              _PagBtn(
                icon:    CupertinoIcons.chevron_right,
                enabled: _page < totalPages,
                onTap:   () => _fetchData(page: _page + 1),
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
          child: Text('No records found',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary)));
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _MobileCard(row: rows[i], onView: () => _showDetail(rows[i])),
    );
  }

  // ── Detail dialog ─────────────────────────────────────────────────────────

  void _showDetail(_ExpRow row) {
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
          fontFamily:  '.SF Pro Text',
          fontSize:    13,
          fontWeight:  bold ? FontWeight.w600 : FontWeight.w400,
          color:       AppColors.textPrimary,
        ),
      );

  String _expStatusLabel(TpExpenseStatus s) {
    switch (s) {
      case TpExpenseStatus.approved: return 'Approved';
      case TpExpenseStatus.rejected: return 'Rejected';
      case TpExpenseStatus.flagged:  return 'Flagged';
      case TpExpenseStatus.partially_approved: return 'P. Approved';
      case TpExpenseStatus.processed: return 'Processed';
      default: return 'Pending';
    }
  }
}

// ── Expense row data ──────────────────────────────────────────────────────────

class _ExpRow {
  final int              id;
  final String?          userName;
  final String?          tpType;
  final DateTime         expenseDate;
  final String?          tourPlanName;
  final String?          dcrStatus;
  final String?          mgrStatus;
  final TpExpenseStatus  status;
  final double           totalPrice;
  final double           food;
  final double           convention;
  final double           telFax;
  final double           lodging;
  final double           sundry;
  final String?          description;
  final String?          remarks;
  final bool             billAvailable;
  final String?          approvedByName;
  final DateTime?        approvedAt;
  final String?          rejectionRemarks;

  const _ExpRow({
    required this.id,
    this.userName,
    this.tpType,
    required this.expenseDate,
    this.tourPlanName,
    this.dcrStatus,
    this.mgrStatus,
    required this.status,
    required this.totalPrice,
    required this.food,
    required this.convention,
    required this.telFax,
    required this.lodging,
    required this.sundry,
    this.description,
    this.remarks,
    required this.billAvailable,
    this.approvedByName,
    this.approvedAt,
    this.rejectionRemarks,
  });

  factory _ExpRow.fromJson(Map<String, dynamic> j) => _ExpRow(
        id:               (j['id'] as num).toInt(),
        userName:         j['user_name']?.toString(),
        tpType:           j['tp_type']?.toString(),
        expenseDate:      DateTime.tryParse(j['expense_date']?.toString() ?? '') ?? DateTime.now(),
        tourPlanName:     j['tour_plan_name']?.toString(),
        dcrStatus:        j['dcr_status']?.toString(),
        mgrStatus:        j['mgr_status']?.toString(),
        status:           _parseTpExpStatus(j['status']),
        totalPrice:       (j['total_price'] as num?)?.toDouble() ?? 0,
        food:             (j['food'] as num?)?.toDouble() ?? 0,
        convention:       (j['convention'] as num?)?.toDouble() ?? 0,
        telFax:           (j['tel_fax'] as num?)?.toDouble() ?? 0,
        lodging:          (j['lodging'] as num?)?.toDouble() ?? 0,
        sundry:           (j['sundry'] as num?)?.toDouble() ?? 0,
        description:      j['description']?.toString(),
        remarks:          j['remarks']?.toString(),
        billAvailable:    j['bill_available'] == true,
        approvedByName:   j['approved_by_name']?.toString(),
        approvedAt:       j['approved_at'] != null
            ? DateTime.tryParse(j['approved_at'].toString())
            : null,
        rejectionRemarks: j['rejection_remarks']?.toString(),
      );

  String get formattedDate => DateFormat('dd MMM yyyy').format(expenseDate);
}

// ── Exec option ───────────────────────────────────────────────────────────────

class _ExecOpt {
  final int    id;
  final String name;
  final String roleName;
  const _ExecOpt({required this.id, required this.name, required this.roleName});
  factory _ExecOpt.fromJson(Map<String, dynamic> j) => _ExecOpt(
        id:       j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name:     (j['name'] ?? j['full_name'] ?? '').toString(),
        roleName: (j['role_name'] ?? j['role'] ?? '').toString(),
      );
  @override bool operator ==(Object o) => o is _ExecOpt && o.id == id;
  @override int get hashCode => id.hashCode;
}

// ── Status chip ───────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final String label;
  const _StatusChip({required this.label});

  Color get _bg {
    switch (label.toLowerCase()) {
      case 'approved': return const Color(0xFFDCFCE7);
      case 'rejected': return const Color(0xFFFFE4E4);
      case 'pending':  return const Color(0xFFFFF3CD);
      default:         return const Color(0xFFF0F0F0);
    }
  }
  Color get _fg {
    switch (label.toLowerCase()) {
      case 'approved': return const Color(0xFF166534);
      case 'rejected': return const Color(0xFF991B1B);
      case 'pending':  return const Color(0xFF92400E);
      default:         return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color:        _bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily:  '.SF Pro Text',
            fontSize:    11,
            fontWeight:  FontWeight.w600,
            color:       _fg,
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
            color:        AppColors.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text(
            'View',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize:   12,
              fontWeight: FontWeight.w600,
              color:      Colors.white,
            ),
          ),
        ),
      );
}

// ── Action button (Filter / Reset) ────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  final String     label;
  final Color      color;
  final IconData   icon;
  final VoidCallback onTap;
  const _ActionBtn({required this.label, required this.color,
      required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(8)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: Colors.white),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color:      Colors.white)),
            ],
          ),
        ),
      );
}

// ── Pagination button ─────────────────────────────────────────────────────────

class _PagBtn extends StatelessWidget {
  final IconData icon;
  final bool     enabled;
  final VoidCallback onTap;
  const _PagBtn({required this.icon, required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color:        enabled ? AppColors.primary.withOpacity(0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            border:       Border.all(
              color: enabled ? AppColors.primary.withOpacity(0.3) : AppColors.separator,
            ),
          ),
          child: Icon(icon,
              size:  14,
              color: enabled ? AppColors.primary : AppColors.textTertiary),
        ),
      );
}

// ── Mobile card ───────────────────────────────────────────────────────────────

class _MobileCard extends StatelessWidget {
  final _ExpRow      row;
  final VoidCallback onView;
  const _MobileCard({required this.row, required this.onView});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05),
                blurRadius: 8, offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(row.userName ?? '—',
                      style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize:   15,
                          fontWeight: FontWeight.w700,
                          color:      AppColors.textPrimary)),
                ),
                _ViewBtn(onTap: onView),
              ],
            ),
            const SizedBox(height: 6),
            _MobileRow(
                icon: CupertinoIcons.calendar,
                label: row.formattedDate),
            if (row.tourPlanName != null)
              _MobileRow(
                  icon: CupertinoIcons.building_2_fill,
                  label: row.tourPlanName!),
            if (row.tpType != null)
              _MobileRow(
                  icon: CupertinoIcons.tag,
                  label: row.tpType!),
            const SizedBox(height: 8),
            Row(
              children: [
                _StatusChip(label: row.dcrStatus ?? '—'),
                const SizedBox(width: 6),
                _StatusChip(label: row.mgrStatus ?? '—'),
                const SizedBox(width: 6),
                _StatusChip(
                    label: row.status == TpExpenseStatus.approved
                        ? 'Approved'
                        : row.status == TpExpenseStatus.rejected
                            ? 'Rejected'
                            : 'Pending'),
              ],
            ),
          ],
        ),
      );
}

class _MobileRow extends StatelessWidget {
  final IconData icon;
  final String   label;
  const _MobileRow({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(icon, size: 12, color: AppColors.textTertiary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      color:      AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
}

// ── Detail dialog ─────────────────────────────────────────────────────────────

class _DetailDialog extends StatelessWidget {
  final _ExpRow row;
  const _DetailDialog({required this.row});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00');
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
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
                  const Text('Expense Details',
                      style: TextStyle(
                          fontFamily: '.SF Pro Display',
                          fontSize:   18,
                          fontWeight: FontWeight.w700,
                          color:      AppColors.textPrimary)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(CupertinoIcons.xmark_circle_fill,
                        size: 22, color: AppColors.textTertiary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, thickness: 0.5),
              const SizedBox(height: 16),

              // Info rows
              _DRow(label: 'Executive',  value: row.userName ?? '—'),
              _DRow(label: 'Blood Bank', value: row.tourPlanName ?? '—'),
              _DRow(label: 'TP Type',    value: row.tpType ?? '—'),
              _DRow(label: 'Visit Date', value: row.formattedDate),
              if (row.description != null)
                _DRow(label: 'Description', value: row.description!),
              const SizedBox(height: 12),

              // Expense breakdown
              const Text('Expense Breakdown',
                  style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      fontWeight: FontWeight.w700,
                      color:      AppColors.textSecondary)),
              const SizedBox(height: 8),
              _ExpBreakdown(
                food:       row.food,
                convention: row.convention,
                telFax:     row.telFax,
                lodging:    row.lodging,
                sundry:     row.sundry,
                total:      row.totalPrice,
                fmt:        fmt,
              ),
              const SizedBox(height: 12),

              // Statuses
              const Text('Approval Status',
                  style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      fontWeight: FontWeight.w700,
                      color:      AppColors.textSecondary)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _LabeledStatus(label: 'DCR',     value: row.dcrStatus ?? '—'),
                  const SizedBox(width: 12),
                  _LabeledStatus(label: 'Manager', value: row.mgrStatus ?? '—'),
                  const SizedBox(width: 12),
                  _LabeledStatus(
                    label: 'CA',
                    value: row.status == TpExpenseStatus.approved
                        ? 'Approved'
                        : row.status == TpExpenseStatus.rejected
                            ? 'Rejected'
                            : 'Pending',
                  ),
                ],
              ),

              if (row.approvedByName != null) ...[
                const SizedBox(height: 10),
                _DRow(label: 'Reviewed by', value: row.approvedByName!),
              ],
              if (row.rejectionRemarks != null) ...[
                const SizedBox(height: 4),
                _DRow(label: 'Remarks', value: row.rejectionRemarks!),
              ],
              if (row.remarks != null) ...[
                const SizedBox(height: 4),
                _DRow(label: 'Notes', value: row.remarks!),
              ],

              const SizedBox(height: 8),
              _DRow(
                  label: 'Bill Available',
                  value: row.billAvailable ? 'Yes' : 'No'),
            ],
          ),
        ),
      ),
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
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      color:      AppColors.textSecondary)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      fontWeight: FontWeight.w500,
                      color:      AppColors.textPrimary)),
            ),
          ],
        ),
      );
}

class _ExpBreakdown extends StatelessWidget {
  final double food, convention, telFax, lodging, sundry, total;
  final NumberFormat fmt;
  const _ExpBreakdown({
    required this.food, required this.convention, required this.telFax,
    required this.lodging, required this.sundry, required this.total,
    required this.fmt,
  });
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color:        AppColors.systemBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            _BdRow(label: 'Food',        amount: food,       fmt: fmt),
            _BdRow(label: 'Convention',  amount: convention, fmt: fmt),
            _BdRow(label: 'Tel / Fax',   amount: telFax,     fmt: fmt),
            _BdRow(label: 'Lodging',     amount: lodging,    fmt: fmt),
            _BdRow(label: 'Sundry',      amount: sundry,     fmt: fmt),
            const Divider(height: 12, thickness: 0.5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total',
                    style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize:   13,
                        fontWeight: FontWeight.w700,
                        color:      AppColors.textPrimary)),
                Text('₹ ${fmt.format(total)}',
                    style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize:   13,
                        fontWeight: FontWeight.w700,
                        color:      AppColors.primary)),
              ],
            ),
          ],
        ),
      );
}

class _BdRow extends StatelessWidget {
  final String label;
  final double amount;
  final NumberFormat fmt;
  const _BdRow({required this.label, required this.amount, required this.fmt});
  @override
  Widget build(BuildContext context) => amount <= 0
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   12,
                      color:      AppColors.textSecondary)),
              Text('₹ ${fmt.format(amount)}',
                  style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   12,
                      color:      AppColors.textPrimary)),
            ],
          ),
        );
}

class _LabeledStatus extends StatelessWidget {
  final String label;
  final String value;
  const _LabeledStatus({required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize:   11,
                  color:      AppColors.textTertiary)),
          const SizedBox(height: 3),
          _StatusChip(label: value),
        ],
      );
}
