import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Models ────────────────────────────────────────────────────────────────────

class _ExecOption {
  final int id;
  final String name;
  final String roleName;

  const _ExecOption({required this.id, required this.name, required this.roleName});

  String get displayName => '$name ($roleName)';
}

class _ManageRow {
  final int id;
  final String agent;
  final String bloodBank;
  final String visitDate;
  final String visitTime;
  final String quantity;
  final String status;
  final String pendingDocuments;
  final String remarks;

  const _ManageRow({
    required this.id,
    required this.agent,
    required this.bloodBank,
    required this.visitDate,
    required this.visitTime,
    required this.quantity,
    required this.status,
    required this.pendingDocuments,
    required this.remarks,
  });

  factory _ManageRow.fromJson(Map<String, dynamic> j) => _ManageRow(
        id: int.tryParse(j['id']?.toString() ?? '') ?? 0,
        agent: j['agent']?.toString() ?? '-',
        bloodBank: j['blood_bank_name']?.toString() ?? '-',
        visitDate: j['visit_date']?.toString() ?? '-',
        visitTime: j['visit_time']?.toString() ?? '-',
        quantity: j['quantity']?.toString() ?? '-',
        status: j['status']?.toString() ?? '-',
        pendingDocuments: j['pending_documents']?.toString() ?? 'N/A',
        remarks: j['remarks']?.toString() ?? 'N/A',
      );

  bool matchesSearch(String q) {
    if (q.isEmpty) return true;
    final lq = q.toLowerCase();
    return id.toString().contains(lq) ||
        agent.toLowerCase().contains(lq) ||
        bloodBank.toLowerCase().contains(lq) ||
        visitDate.toLowerCase().contains(lq) ||
        quantity.toLowerCase().contains(lq) ||
        status.toLowerCase().contains(lq) ||
        pendingDocuments.toLowerCase().contains(lq) ||
        remarks.toLowerCase().contains(lq);
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────

class ManageCollectionsPage extends StatefulWidget {
  const ManageCollectionsPage({super.key});

  @override
  State<ManageCollectionsPage> createState() => _ManageCollectionsPageState();
}

class _ManageCollectionsPageState extends State<ManageCollectionsPage> {
  // ── Executives dropdown ──
  List<_ExecOption> _executives = [];
  _ExecOption? _selectedExec;

  // ── Month picker ──
  late DateTime _selectedMonth;

  // ── Table data ──
  List<_ManageRow> _allRows = [];
  bool _tableLoading = false;
  bool _submitted = false; // true once Submit pressed at least once

  // ── Search & pagination ──
  final _searchCtrl = TextEditingController();
  String _search = '';
  int _page = 1;
  int _pageSize = 10;

  // ── Sort ──
  String _sortCol = 'id';
  bool _sortAsc = false;

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
    _loadExecutives();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Load executives ───────────────────────────────────────────────────────

  Future<void> _loadExecutives() async {
    final res = await ApiService.get(UrlApi.executivesList);
    if (!mounted) return;
    if (res['success'] == true) {
      final list = (res['data'] as List? ?? []);
      setState(() {
        _executives = list
            .map((e) => _ExecOption(
                  id: int.tryParse(e['id']?.toString() ?? '') ?? 0,
                  name: e['name']?.toString() ?? '',
                  roleName: e['role_name']?.toString() ?? '',
                ))
            .toList();
      });
    }
  }

  // ── Submit / Reset ────────────────────────────────────────────────────────

  Future<void> _submit() async {
    setState(() {
      _tableLoading = true;
      _submitted = true;
      _page = 1;
      _search = '';
      _searchCtrl.clear();
    });
    try {
      final body = <String, dynamic>{
        'month': DateFormat('yyyy-MM').format(_selectedMonth),
        if (_selectedExec != null) 'user_id': _selectedExec!.id,
      };
      final res = await ApiService.post(
          UrlApi.manageCollectionsList, body,
          auth: true);
      if (!mounted) return;
      if (res['success'] == true) {
        final list = (res['data'] as List? ?? []);
        setState(() {
          _allRows = list
              .map((j) => _ManageRow.fromJson(j as Map<String, dynamic>))
              .toList();
          _tableLoading = false;
        });
      } else {
        setState(() => _tableLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(res['error']?.toString() ?? 'Failed to load')));
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _tableLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _reset() {
    setState(() {
      _selectedExec = null;
      _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
      _allRows = [];
      _submitted = false;
      _search = '';
      _searchCtrl.clear();
      _page = 1;
      _pageSize = 10;
      _sortCol = 'id';
      _sortAsc = false;
    });
  }

  // ── Month picker ──────────────────────────────────────────────────────────

  Future<void> _pickMonth() async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => _MonthPickerDialog(initial: _selectedMonth),
    );
    if (picked != null && mounted) {
      setState(() => _selectedMonth = picked);
    }
  }

  // ── Sorted & filtered rows ────────────────────────────────────────────────

  List<_ManageRow> get _filtered {
    var rows = _allRows.where((r) => r.matchesSearch(_search)).toList();
    rows.sort((a, b) {
      int cmp;
      switch (_sortCol) {
        case 'id':
          cmp = a.id.compareTo(b.id);
          break;
        case 'agent':
          cmp = a.agent.compareTo(b.agent);
          break;
        case 'bloodBank':
          cmp = a.bloodBank.compareTo(b.bloodBank);
          break;
        case 'visitDate':
          cmp = a.visitDate.compareTo(b.visitDate);
          break;
        case 'status':
          cmp = a.status.compareTo(b.status);
          break;
        default:
          cmp = 0;
      }
      return _sortAsc ? cmp : -cmp;
    });
    return rows;
  }

  List<_ManageRow> get _paginated {
    final src = _filtered;
    final start = (_page - 1) * _pageSize;
    final end = (start + _pageSize).clamp(0, src.length);
    if (start >= src.length) return [];
    return src.sublist(start, end);
  }

  int get _totalPages => (_filtered.isEmpty ? 1 : (_filtered.length / _pageSize).ceil());

  void _setSort(String col) {
    setState(() {
      if (_sortCol == col) {
        _sortAsc = !_sortAsc;
      } else {
        _sortCol = col;
        _sortAsc = true;
      }
      _page = 1;
    });
  }

  // ── Status color ─────────────────────────────────────────────────────────

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'accepted':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      case 'rejected':
        return AppColors.danger;
      default:
        return AppColors.textSecondary;
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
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
              Expanded(child: _buildTableCard()),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'View All Collections',
          style: AppTypography.title1.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Manage Collections / View',
          style:
              AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  // ── Filter Card ───────────────────────────────────────────────────────────

  Widget _buildFilterCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.separator),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Executive dropdown
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Executive',
                    style: AppTypography.footnote.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                _buildExecDropdown(),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Month picker
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Select Month',
                    style: AppTypography.footnote.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                _buildMonthField(),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Submit button
          SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E6B3E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              ),
              onPressed: _tableLoading ? null : _submit,
              icon: const Icon(CupertinoIcons.slider_horizontal_3,
                  size: 16, color: Colors.white),
              label: const Text('Submit',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ),
          ),
          const SizedBox(width: 8),
          // Reset button
          SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A4A4A),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              ),
              onPressed: _tableLoading ? null : _reset,
              icon: const Icon(CupertinoIcons.refresh,
                  size: 16, color: Colors.white),
              label: const Text('Reset',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecDropdown() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<_ExecOption>(
                value: _selectedExec,
                hint: const Text('Select Executive',
                    style: TextStyle(
                        color: AppColors.textTertiary, fontSize: 13)),
                isExpanded: true,
                style: const TextStyle(
                    color: AppColors.textPrimary, fontSize: 13),
                icon: const SizedBox.shrink(),
                items: _executives
                    .map((e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e.displayName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ))
                    .toList(),
                onChanged: _tableLoading
                    ? null
                    : (v) => setState(() => _selectedExec = v),
              ),
            ),
          ),
          if (_selectedExec != null)
            GestureDetector(
              onTap: _tableLoading
                  ? null
                  : () => setState(() => _selectedExec = null),
              child: const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.clear,
                    size: 16, color: AppColors.textSecondary),
              ),
            ),
          const Icon(Icons.arrow_drop_down,
              size: 20, color: AppColors.textSecondary),
        ],
      ),
    );
  }

  Widget _buildMonthField() {
    return GestureDetector(
      onTap: _tableLoading ? null : _pickMonth,
      child: Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                DateFormat('MMMM, yyyy').format(_selectedMonth),
                style: const TextStyle(
                    color: AppColors.textPrimary, fontSize: 13),
              ),
            ),
            const Icon(CupertinoIcons.calendar,
                size: 16, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  // ── Table Card ────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.separator),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTableToolbar(),
          const Divider(height: 1, color: AppColors.separator),
          Expanded(child: _buildTableBody()),
          const Divider(height: 1, color: AppColors.separator),
          _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildTableToolbar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          // Show entries
          const Text('Show',
              style: TextStyle(
                  fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.inputBorder),
              borderRadius: BorderRadius.circular(6),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _pageSize,
                style: const TextStyle(
                    color: AppColors.textPrimary, fontSize: 13),
                items: [10, 25, 50, 100]
                    .map((n) => DropdownMenuItem(
                          value: n,
                          child: Text('$n'),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() { _pageSize = v; _page = 1; });
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          const Text('entries',
              style: TextStyle(
                  fontSize: 13, color: AppColors.textSecondary)),
          const Spacer(),
          // Search
          SizedBox(
            width: 200,
            height: 36,
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle: const TextStyle(
                    fontSize: 13, color: AppColors.textTertiary),
                prefixIcon: const Icon(CupertinoIcons.search,
                    size: 16, color: AppColors.textSecondary),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            size: 16, color: AppColors.textSecondary),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() { _search = ''; _page = 1; });
                        },
                      )
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 8),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide:
                        const BorderSide(color: AppColors.inputBorder)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide:
                        const BorderSide(color: AppColors.inputBorder)),
                isDense: true,
              ),
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textPrimary),
              onChanged: (v) => setState(() { _search = v; _page = 1; }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableBody() {
    if (_tableLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!_submitted) {
      return _emptyState(
          CupertinoIcons.doc_text_search,
          'Select filters and press Submit\nto view collections.');
    }
    if (_filtered.isEmpty) {
      return _emptyState(
          CupertinoIcons.tray, 'No data available in table');
    }
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: _buildDataTable(),
      ),
    );
  }

  Widget _emptyState(IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AppColors.textTertiary),
          const SizedBox(height: 12),
          Text(msg,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildDataTable() {
    final rows = _paginated;
    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      border: TableBorder(
        horizontalInside: BorderSide(
            color: AppColors.separator.withOpacity(0.6), width: 0.5),
      ),
      children: [
        _buildHeaderRow(),
        ...rows.asMap().entries.map((e) => _buildDataRow(e.value, e.key)),
      ],
    );
  }

  TableRow _buildHeaderRow() {
    final cols = [
      ('id', 'ID'),
      ('agent', 'AGENT'),
      ('bloodBank', 'BLOOD BANK'),
      ('visitDate', 'VISIT DATE'),
      ('visitTime', 'VISIT TIME'),
      ('quantity', 'QUANTITY'),
      ('status', 'STATUS'),
      ('pendingDocs', 'PENDING DOCS'),
      ('remarks', 'REMARKS'),
      ('actions', 'ACTIONS'),
    ];
    return TableRow(
      decoration: const BoxDecoration(color: AppColors.tableHeader),
      children: cols.map((c) {
        final isSortable = c.$1 != 'actions' && c.$1 != 'pendingDocs' && c.$1 != 'remarks' && c.$1 != 'visitTime' && c.$1 != 'quantity';
        return GestureDetector(
          onTap: isSortable ? () => _setSort(c.$1) : null,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(c.$2,
                    style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4)),
                if (isSortable) ...[
                  const SizedBox(width: 4),
                  Icon(
                    _sortCol == c.$1
                        ? (_sortAsc
                            ? Icons.arrow_upward
                            : Icons.arrow_downward)
                        : Icons.unfold_more,
                    size: 12,
                    color: _sortCol == c.$1
                        ? AppColors.primary
                        : AppColors.textTertiary,
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  TableRow _buildDataRow(_ManageRow row, int index) {
    final bg = index.isEven ? Colors.white : AppColors.tableHeader;
    final sc = _statusColor(row.status);
    return TableRow(
      decoration: BoxDecoration(color: bg),
      children: [
        _cell('#${row.id}',
            style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: AppColors.textPrimary)),
        _cell(row.agent),
        _wideCell(row.bloodBank),
        _cell(row.visitDate),
        _cell(row.visitTime),
        _cell(row.quantity),
        // Status badge
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: sc.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              row.status,
              style: TextStyle(
                  color: sc,
                  fontWeight: FontWeight.w600,
                  fontSize: 12),
            ),
          ),
        ),
        _cell(row.pendingDocuments),
        _wideCell(row.remarks),
        // Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: IconButton(
            icon: const Icon(CupertinoIcons.eye_fill,
                size: 18, color: AppColors.primary),
            tooltip: 'View',
            onPressed: () => _openView(row.id),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ),
      ],
    );
  }

  Widget _cell(String text, {TextStyle? style}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(text,
            style: style ??
                const TextStyle(
                    fontSize: 13, color: AppColors.textPrimary)),
      );

  Widget _wideCell(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: SizedBox(
          width: 150,
          child: Text(text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textPrimary)),
        ),
      );

  // ── Pagination ────────────────────────────────────────────────────────────

  Widget _buildPagination() {
    final total = _filtered.length;
    final start = total == 0 ? 0 : (_page - 1) * _pageSize + 1;
    final end = (_page * _pageSize).clamp(0, total);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Text(
            total == 0
                ? 'Showing 0 to 0 of 0 entries'
                : 'Showing $start to $end of $total entries',
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary),
          ),
          const Spacer(),
          _pageBtn('Previous', _page > 1
              ? () => setState(() => _page--)
              : null),
          const SizedBox(width: 6),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('$_page',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
          const SizedBox(width: 6),
          _pageBtn('Next', _page < _totalPages
              ? () => setState(() => _page++)
              : null),
        ],
      ),
    );
  }

  Widget _pageBtn(String label, VoidCallback? onTap) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(
              color: enabled ? AppColors.inputBorder : AppColors.separator),
          borderRadius: BorderRadius.circular(6),
          color: enabled ? Colors.white : AppColors.tableHeader,
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                color: enabled
                    ? AppColors.textPrimary
                    : AppColors.textTertiary)),
      ),
    );
  }

  // ── View popup ────────────────────────────────────────────────────────────

  void _openView(int id) {
    showDialog(
      context: context,
      builder: (ctx) => _ManageViewDialog(tourPlanId: id),
    );
  }
}

// ── Month Picker Dialog ───────────────────────────────────────────────────────

class _MonthPickerDialog extends StatefulWidget {
  final DateTime initial;
  const _MonthPickerDialog({required this.initial});

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year;
  late int _month;

  static const _months = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December',
  ];

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year;
    _month = widget.initial.month;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.calendar,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Select Month',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(CupertinoIcons.xmark_circle_fill,
                        color: Colors.white70, size: 20),
                  ),
                ],
              ),
            ),
            // Year row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(CupertinoIcons.chevron_left, size: 18),
                    color: AppColors.primary,
                    onPressed: () => setState(() => _year--),
                  ),
                  Text('$_year',
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  IconButton(
                    icon: const Icon(CupertinoIcons.chevron_right, size: 18),
                    color: AppColors.primary,
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
            ),
            // Month grid
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 12,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 2.5,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemBuilder: (_, i) {
                  final selected = _month == i + 1;
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(
                          context, DateTime(_year, i + 1));
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.tableHeader,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.separator),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _months[i].substring(0, 3),
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── View Dialog (loads detail internally) ────────────────────────────────────

class _ManageViewDialog extends StatefulWidget {
  final int tourPlanId;
  const _ManageViewDialog({required this.tourPlanId});

  @override
  State<_ManageViewDialog> createState() => _ManageViewDialogState();
}

class _ManageViewDialogState extends State<_ManageViewDialog> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res =
          await ApiService.get(UrlApi.collectionRequestDetail(widget.tourPlanId));
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _data = res['data'] as Map<String, dynamic>;
          _loading = false;
        });
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Failed to load';
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Widget _row(String label, String? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 180,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(value ?? '-',
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  Widget _divider() => const Divider(
      height: 1, thickness: 0.5, color: AppColors.separator);

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(title,
            style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8)),
      );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.doc_text_fill,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Collection Request Details',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(CupertinoIcons.xmark_circle_fill,
                        color: Colors.white70, size: 20),
                  ),
                ],
              ),
            ),
            // Body
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.danger)),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: _buildContent(_data!),
                ),
              ),
            // Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> d) {
    final hasVehicle = d['vehicle_detail_id'] != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('TOUR PLAN INFO'),
        _row('ID', '#${d['id']}'),
        _divider(),
        _row('Blood Bank', d['blood_bank_name']?.toString()),
        _divider(),
        _row('City', d['city']?.toString()),
        _divider(),
        _row('Executive', d['executive']?.toString()),
        _divider(),
        _row('Executive Role', d['executive_role']?.toString()),
        _divider(),
        _row('Visit Date', d['visit_date']?.toString()),
        _divider(),
        _row('Visit Time', d['visit_time']?.toString()),
        _divider(),
        _row('Quantity', d['quantity']?.toString()),
        _divider(),
        _row('Status', d['status']?.toString()),
        _divider(),
        _row('Remarks', d['remarks']?.toString()),
        if (d['rejection_remarks'] != null) ...[
          _divider(),
          _row('Rejection Remarks', d['rejection_remarks']?.toString()),
        ],
        _section('COLLECTION REPORT'),
        _row('Boxes Count', d['boxes_count']?.toString()),
        _divider(),
        _row('Transport Mode', d['transport_mode']?.toString()),
        _divider(),
        _row('Warehouse', d['cr_warehouse_name']?.toString()),
        _divider(),
        _row('Invoice Price', d['total_invoice_price']?.toString()),
        _divider(),
        _row('Litres Collected', d['litres_collected']?.toString()),
        _section('VEHICLE DETAILS'),
        if (!hasVehicle)
          const Text('No vehicle assigned yet.',
              style: TextStyle(color: AppColors.textTertiary, fontSize: 13))
        else ...[
          _row('Warehouse', d['warehouse_name']?.toString()),
          _divider(),
          _row('Transport Partner', d['transport_partner_name']?.toString()),
          _divider(),
          _row('Vehicle Number', d['vehicle_number']?.toString()),
          _divider(),
          _row('Driver Name', d['driver_name']?.toString()),
          _divider(),
          _row('Contact Number', d['contact_number']?.toString()),
          _divider(),
          _row('Email', d['email_id']?.toString()),
          _divider(),
          _row('Alternate Mobile', d['alternate_mobile_no']?.toString()),
          _divider(),
          _row('Vehicle Remarks', d['vehicle_remarks']?.toString()),
        ],
      ],
    );
  }
}
