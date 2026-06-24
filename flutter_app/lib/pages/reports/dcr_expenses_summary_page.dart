// ignore_for_file: use_build_context_synchronously
import 'package:dropdown_search/dropdown_search.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/xlsx_downloader.dart';
import '../../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Fixed column widths (px).  SUM + 32px h-padding = _kDeTableWidth.
// 19 columns: 12 DCR + 7 Expense.
// ─────────────────────────────────────────────────────────────────────────────
const double _kDeSlNo      = 52;
const double _kDeExec      = 160;
const double _kDeTp        = 70;
const double _kDeDate      = 100;
const double _kDeTpType    = 110;
const double _kDeTourPlan  = 160;
const double _kDeQty       = 60;
const double _kDeRemarks   = 140;
const double _kDeTpStat    = 100;
const double _kDeMgrStat   = 100;
const double _kDeCaStat    = 100;
const double _kDeAvailQty  = 80;
const double _kDeExpDesc   = 150;
const double _kDeFood      = 80;
const double _kDeConv      = 100;
const double _kDeTelFax    = 80;
const double _kDeLodging   = 90;
const double _kDeSundry    = 80;
const double _kDeTotal     = 110;

const double _kDeCellSum =
    _kDeSlNo + _kDeExec + _kDeTp + _kDeDate + _kDeTpType + _kDeTourPlan +
    _kDeQty + _kDeRemarks + _kDeTpStat + _kDeMgrStat + _kDeCaStat +
    _kDeAvailQty + _kDeExpDesc + _kDeFood + _kDeConv + _kDeTelFax +
    _kDeLodging + _kDeSundry + _kDeTotal; // 1922

const double _kDeTableWidth = _kDeCellSum + 32; // 1954

// ─────────────────────────────────────────────────────────────────────────────
// Inline models
// ─────────────────────────────────────────────────────────────────────────────

class _DeExecOption {
  final int    id;
  final String name;
  final String role;

  _DeExecOption({required this.id, required this.name, required this.role});

  factory _DeExecOption.fromJson(Map<String, dynamic> j) => _DeExecOption(
        id:   j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['name'] ?? j['full_name'] ?? '').toString(),
        role: (j['role_name'] ?? j['role'] ?? '').toString(),
      );

  @override
  bool operator ==(Object other) => other is _DeExecOption && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _DeRecord {
  final int    slNo;
  final String executive;
  final int    tp;
  final String date;
  final String tpType;
  final String tourPlan;
  final int    qty;
  final String remarks;
  final String tpStatus;
  final String mgrStatus;
  final String caStatus;
  final int    availQty;
  final String expenseDescription;
  final double food;
  final double conveyance;
  final double telFax;
  final double lodging;
  final double sundry;
  final double totalExpense;

  const _DeRecord({
    required this.slNo,
    required this.executive,
    required this.tp,
    required this.date,
    required this.tpType,
    required this.tourPlan,
    required this.qty,
    required this.remarks,
    required this.tpStatus,
    required this.mgrStatus,
    required this.caStatus,
    required this.availQty,
    required this.expenseDescription,
    required this.food,
    required this.conveyance,
    required this.telFax,
    required this.lodging,
    required this.sundry,
    required this.totalExpense,
  });

  factory _DeRecord.fromJson(Map<String, dynamic> j) {
    int    ni(String k) =>
        (j[k] is int ? j[k] : int.tryParse(j[k]?.toString() ?? '') ?? 0) as int;
    double nd(String k) =>
        (j[k] is num ? (j[k] as num).toDouble()
                     : double.tryParse(j[k]?.toString() ?? '') ?? 0.0);
    String s(String k) => (j[k] ?? '').toString();

    return _DeRecord(
      slNo:               ni('sl_no'),
      executive:          s('executive'),
      tp:                 ni('tp'),
      date:               s('date'),
      tpType:             s('tp_type'),
      tourPlan:           s('tour_plan'),
      qty:                ni('qty'),
      remarks:            s('remarks'),
      tpStatus:           s('tp_status'),
      mgrStatus:          s('mgr_status'),
      caStatus:           s('ca_status'),
      availQty:           ni('avail_qty'),
      expenseDescription: s('expense_description'),
      food:               nd('food'),
      conveyance:         nd('conveyance'),
      telFax:             nd('tel_fax'),
      lodging:            nd('lodging'),
      sundry:             nd('sundry'),
      totalExpense:       nd('total_expense'),
    );
  }

  bool matchesQuery(String q) {
    if (q.isEmpty) return true;
    final l = q.toLowerCase();
    return executive.toLowerCase().contains(l) ||
        date.contains(l) ||
        tpType.toLowerCase().contains(l) ||
        tourPlan.toLowerCase().contains(l) ||
        remarks.toLowerCase().contains(l) ||
        tpStatus.toLowerCase().contains(l) ||
        mgrStatus.toLowerCase().contains(l) ||
        caStatus.toLowerCase().contains(l) ||
        expenseDescription.toLowerCase().contains(l);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Date-range helper
// ─────────────────────────────────────────────────────────────────────────────

class _DeDateRange {
  final DateTime from;
  final DateTime to;
  const _DeDateRange(this.from, this.to);
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class DcrExpensesSummaryPage extends StatefulWidget {
  const DcrExpensesSummaryPage({super.key});

  @override
  State<DcrExpensesSummaryPage> createState() => _DcrExpensesSummaryPageState();
}

class _DcrExpensesSummaryPageState extends State<DcrExpensesSummaryPage> {
  // ── Executives ────────────────────────────────────────────────────────────
  List<_DeExecOption>       _allExecs      = [];
  final List<_DeExecOption> _selectedExecs = [];
  bool                      _loadingExecs  = false;

  // ── Date range ────────────────────────────────────────────────────────────
  late DateTime _fromDate;
  late DateTime _toDate;

  // ── Table data ────────────────────────────────────────────────────────────
  List<_DeRecord> _records      = [];
  bool            _loadingData  = false;
  String?         _dataError;
  bool            _hasSubmitted = false;

  // ── Table controls ────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  int _pageSize = 10;
  int _page     = 1;

  // ── Sort ─────────────────────────────────────────────────────────────────
  int  _sortCol = 0;
  bool _sortAsc = true;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate   = now;
    _fromDate = now.subtract(const Duration(days: 30));
    _loadExecs();
    _searchCtrl.addListener(() => setState(() => _page = 1));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Loaders ───────────────────────────────────────────────────────────────

  Future<void> _loadExecs() async {
    setState(() => _loadingExecs = true);
    final res = await ApiService.get(
      UrlApi.executivesList,
      queryParams: const {'role_id': '2'},
    );
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        final data = res['data'];
        _allExecs = (data is List ? data : <dynamic>[])
            .map((e) => _DeExecOption.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingExecs = false;
      });
    } else {
      setState(() => _loadingExecs = false);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _loadingData  = true;
      _dataError    = null;
      _hasSubmitted = true;
      _page         = 1;
      _sortCol      = 0;
      _sortAsc      = true;
    });

    final res = await ApiService.post(
      UrlApi.dcrExpensesSummary,
      {
        'user_ids':   _selectedExecs.map((e) => e.id).toList(),
        'start_date': _fmtApi(_fromDate),
        'end_date':   _fmtApi(_toDate),
      },
      auth: true,
    );

    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _records     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _DeRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingData = false;
      });
    } else {
      setState(() {
        _dataError   = res['error']?.toString() ?? 'Failed to fetch data';
        _loadingData = false;
      });
    }
  }

  // ── Export ────────────────────────────────────────────────────────────────

  void _export() {
    if (_records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No data to export')),
      );
      return;
    }

    final wb    = Excel.createExcel();
    final sheet = wb['DCR + Expenses'];
    if (wb.sheets.containsKey('Sheet1')) wb.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('Sl.No.'),
      TextCellValue('Executive'),
      TextCellValue('TP'),
      TextCellValue('Date'),
      TextCellValue('TP Type'),
      TextCellValue('Tour Plan'),
      TextCellValue('Qty'),
      TextCellValue('Remarks'),
      TextCellValue('TP Status'),
      TextCellValue('Mgr Status'),
      TextCellValue('CA Status'),
      TextCellValue('Avail Qty'),
      TextCellValue('Expense Description'),
      TextCellValue('Food'),
      TextCellValue('Conveyance'),
      TextCellValue('Tel/Fax'),
      TextCellValue('Lodging'),
      TextCellValue('Sundry'),
      TextCellValue('Total Expense'),
    ]);

    for (final r in _sorted) {
      sheet.appendRow([
        IntCellValue(r.slNo),
        TextCellValue(r.executive),
        IntCellValue(r.tp),
        TextCellValue(r.date),
        TextCellValue(r.tpType),
        TextCellValue(r.tourPlan),
        IntCellValue(r.qty),
        TextCellValue(r.remarks),
        TextCellValue(r.tpStatus),
        TextCellValue(r.mgrStatus),
        TextCellValue(r.caStatus),
        IntCellValue(r.availQty),
        TextCellValue(r.expenseDescription),
        DoubleCellValue(r.food),
        DoubleCellValue(r.conveyance),
        DoubleCellValue(r.telFax),
        DoubleCellValue(r.lodging),
        DoubleCellValue(r.sundry),
        DoubleCellValue(r.totalExpense),
      ]);
    }

    final bytes = wb.save();
    if (bytes != null) {
      final from = _fmtApi(_fromDate);
      final to   = _fmtApi(_toDate);
      downloadXlsx(bytes, 'dcr_expenses_summary_${from}_$to.xlsx');
    }
  }

  // ── Date picker ───────────────────────────────────────────────────────────

  void _openDatePicker() async {
    final result = await showDialog<_DeDateRange>(
      context: context,
      builder: (_) => _DeDateRangeDialog(from: _fromDate, to: _toDate),
    );
    if (result != null) {
      setState(() {
        _fromDate = result.from;
        _toDate   = result.to;
      });
    }
  }

  // ── Sorting ───────────────────────────────────────────────────────────────

  void _onSort(int col) => setState(() {
        if (_sortCol == col) {
          _sortAsc = !_sortAsc;
        } else {
          _sortCol = col;
          _sortAsc = true;
        }
        _page = 1;
      });

  List<_DeRecord> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _records;
    return _records.where((r) => r.matchesQuery(q)).toList();
  }

  List<_DeRecord> get _sorted {
    final src = List<_DeRecord>.from(_filtered);
    if (_sortCol == 0) return src;
    src.sort((a, b) {
      int cmp;
      switch (_sortCol) {
        case 1:  cmp = a.executive.compareTo(b.executive);               break;
        case 2:  cmp = a.tp.compareTo(b.tp);                             break;
        case 3:  cmp = a.date.compareTo(b.date);                         break;
        case 4:  cmp = a.tpType.compareTo(b.tpType);                     break;
        case 5:  cmp = a.tourPlan.compareTo(b.tourPlan);                 break;
        case 6:  cmp = a.qty.compareTo(b.qty);                           break;
        case 7:  cmp = a.remarks.compareTo(b.remarks);                   break;
        case 8:  cmp = a.tpStatus.compareTo(b.tpStatus);                 break;
        case 9:  cmp = a.mgrStatus.compareTo(b.mgrStatus);               break;
        case 10: cmp = a.caStatus.compareTo(b.caStatus);                 break;
        case 11: cmp = a.availQty.compareTo(b.availQty);                 break;
        case 12: cmp = a.expenseDescription.compareTo(b.expenseDescription); break;
        case 13: cmp = a.food.compareTo(b.food);                         break;
        case 14: cmp = a.conveyance.compareTo(b.conveyance);             break;
        case 15: cmp = a.telFax.compareTo(b.telFax);                     break;
        case 16: cmp = a.lodging.compareTo(b.lodging);                   break;
        case 17: cmp = a.sundry.compareTo(b.sundry);                     break;
        case 18: cmp = a.totalExpense.compareTo(b.totalExpense);         break;
        default: cmp = 0;
      }
      return _sortAsc ? cmp : -cmp;
    });
    return src;
  }

  List<_DeRecord> get _paged {
    final f = _sorted;
    final s = (_page - 1) * _pageSize;
    if (s >= f.length) return [];
    return f.skip(s).take(_pageSize).toList();
  }

  int get _totalPages =>
      (_filtered.isEmpty ? 1 : (_filtered.length / _pageSize).ceil());

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _fmtApi(DateTime d) =>
      '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
  String _fmtDisplay(DateTime d) => _fmtApi(d); // YYYY-MM-DD
  String _p2(int v) => v.toString().padLeft(2, '0');

  // ─────────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              _buildFilterCard(),
              const SizedBox(height: 20),
              _buildTableCard(),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DCR + Expenses Summary',
                style: AppTypography.title1.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'View combined DCR and expense records by executive and date range',
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        if (_hasSubmitted && _records.isNotEmpty)
          _DePillButton(
            label: 'Export',
            icon:  CupertinoIcons.arrow_down_circle,
            color: AppColors.textSecondary,
            onTap: _export,
          ),
      ],
    );
  }

  // ── Filter card ───────────────────────────────────────────────────────────

  Widget _buildFilterCard() {
    return _DeSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filters',
              style: AppTypography.headline
                  .copyWith(color: AppColors.textPrimary)),
          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _DeLabeledField(
                  label: 'Executives',
                  child: _buildExecsDropdown(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: _DeLabeledField(
                  label: 'Date Range',
                  child: _DeDateFieldTile(
                    from:  _fmtDisplay(_fromDate),
                    to:    _fmtDisplay(_toDate),
                    onTap: _openDatePicker,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _DePillButton(
                label:   'Submit',
                icon:    CupertinoIcons.checkmark_circle_fill,
                color:   const Color(0xFF1B5E20),  // dark green
                loading: _loadingData,
                onTap:   _loadingData ? null : _submit,
              ),
              const SizedBox(width: 10),
              _DePillButton(
                label: 'Export',
                icon:  CupertinoIcons.arrow_down_to_line,
                color: const Color(0xFF00838F),    // cyan
                onTap: _filtered.isEmpty ? null : _export,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExecsDropdown() {
    return DropdownSearch<_DeExecOption>.multiSelection(
      items:         _allExecs,
      filterFn:      (item, f) =>
          item.name.toLowerCase().contains(f.toLowerCase()),
      selectedItems: _selectedExecs,
      onChanged: (vals) => setState(() {
        _selectedExecs
          ..clear()
          ..addAll(vals);
      }),
      compareFn:    (a, b) => a.id == b.id,
      itemAsString: (item) => '${item.name} (${item.role})',
      enabled:      !_loadingExecs,
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: InputDecoration(
          hintText: _loadingExecs ? 'Loading…' : 'Select an option',
          hintStyle: AppTypography.footnote
              .copyWith(color: AppColors.textTertiary),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.inputBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.inputBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: Color(0xFF1560BD), width: 1.5)),
          filled: true, fillColor: Colors.white,
        ),
      ),
      popupProps: PopupPropsMultiSelection.menu(
        showSearchBox:     true,
        showSelectedItems: true,
        fit:               FlexFit.loose,
        constraints:       const BoxConstraints(maxHeight: 340),
        searchFieldProps: const TextFieldProps(
          decoration: InputDecoration(
            hintText:       'Search executives…',
            prefixIcon:     Icon(CupertinoIcons.search,
                size: 15, color: AppColors.textTertiary),
            isDense:        true,
            contentPadding: EdgeInsets.symmetric(vertical: 10),
            border:         OutlineInputBorder(),
          ),
        ),
        itemBuilder: (ctx, item, isSel) =>
            _DeDropdownTile(
                label: item.name, sub: item.role, isSelected: isSel),
        selectionWidget: (_, __, isSel) =>
            _DeCheckBox(checked: isSel, onChanged: (_) {}),
      ),
    );
  }

  // ── Table card ────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    return _DeSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Show',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              _DeEntriesDropdown(
                value:     _pageSize,
                onChanged: (v) =>
                    setState(() { _pageSize = v; _page = 1; }),
              ),
              const SizedBox(width: 8),
              Text('entries',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary)),
              const Spacer(),
              SizedBox(
                width: 220,
                child: _DeSearchBox(controller: _searchCtrl),
              ),
            ],
          ),
          const SizedBox(height: 16),

          LayoutBuilder(builder: (_, bc) {
            final w = bc.maxWidth > _kDeTableWidth
                ? bc.maxWidth
                : _kDeTableWidth;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: w,
                child: _DeTable(
                  records:      _paged,
                  isLoading:    _loadingData,
                  hasSubmitted: _hasSubmitted,
                  error:        _dataError,
                  sortCol:      _sortCol,
                  sortAsc:      _sortAsc,
                  onSort:       _onSort,
                  onRetry:      _submit,
                ),
              ),
            );
          }),
          const SizedBox(height: 12),

          _DePagination(
            page:       _page,
            totalPages: _totalPages,
            totalCount: _filtered.length,
            pageSize:   _pageSize,
            onPrev:     _page > 1
                ? () => setState(() => _page--)
                : null,
            onNext:     _page < _totalPages
                ? () => setState(() => _page++)
                : null,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Table widget
// ─────────────────────────────────────────────────────────────────────────────

class _DeTable extends StatelessWidget {
  final List<_DeRecord>    records;
  final bool               isLoading;
  final bool               hasSubmitted;
  final String?            error;
  final int                sortCol;
  final bool               sortAsc;
  final void Function(int) onSort;
  final VoidCallback       onRetry;

  const _DeTable({
    required this.records,
    required this.isLoading,
    required this.hasSubmitted,
    required this.error,
    required this.sortCol,
    required this.sortAsc,
    required this.onSort,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        _buildBody(context),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppColors.tableHeader,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _DeHCell('Sl.No.',       _kDeSlNo,     0,  sortCol, sortAsc, onSort),
          _DeHCell('Executive',    _kDeExec,      1,  sortCol, sortAsc, onSort),
          _DeHCell('TP',           _kDeTp,        2,  sortCol, sortAsc, onSort),
          _DeHCell('Date',         _kDeDate,      3,  sortCol, sortAsc, onSort),
          _DeHCell('TP Type',      _kDeTpType,    4,  sortCol, sortAsc, onSort),
          _DeHCell('Tour Plan',    _kDeTourPlan,  5,  sortCol, sortAsc, onSort),
          _DeHCell('Qty',          _kDeQty,       6,  sortCol, sortAsc, onSort),
          _DeHCell('Remarks',      _kDeRemarks,   7,  sortCol, sortAsc, onSort),
          _DeHCell('TP Status',    _kDeTpStat,    8,  sortCol, sortAsc, onSort),
          _DeHCell('Mgr Status',   _kDeMgrStat,   9,  sortCol, sortAsc, onSort),
          _DeHCell('CA Status',    _kDeCaStat,    10, sortCol, sortAsc, onSort),
          _DeHCell('Avail Qty',    _kDeAvailQty,  11, sortCol, sortAsc, onSort),
          _DeHCell('Expense Desc', _kDeExpDesc,   12, sortCol, sortAsc, onSort),
          _DeHCell('Food',         _kDeFood,      13, sortCol, sortAsc, onSort),
          _DeHCell('Conveyance',   _kDeConv,      14, sortCol, sortAsc, onSort),
          _DeHCell('Tel/Fax',      _kDeTelFax,    15, sortCol, sortAsc, onSort),
          _DeHCell('Lodging',      _kDeLodging,   16, sortCol, sortAsc, onSort),
          _DeHCell('Sundry',       _kDeSundry,    17, sortCol, sortAsc, onSort),
          _DeHCell('Total Expense',_kDeTotal,     18, sortCol, sortAsc, onSort),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Column(children: [
            Text('Error: $error',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.danger)),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ]),
        ),
      );
    }
    if (!hasSubmitted) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text('Select filters and press Submit',
              style: AppTypography.footnote
                  .copyWith(color: AppColors.textTertiary)),
        ),
      );
    }
    if (records.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Center(
          child: Text(
            'No data available in table',
            style: AppTypography.footnote
                .copyWith(color: AppColors.textTertiary),
          ),
        ),
      );
    }

    String fmt(double v) => '₹${v.toStringAsFixed(2)}';

    return Column(
      children: List.generate(records.length, (i) {
        final r  = records[i];
        final bg = i.isEven ? Colors.white : AppColors.tableHeader;
        return Container(
          color: bg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _DeDCell('${r.slNo}',                             _kDeSlNo),
              _DeDCell(r.executive,                             _kDeExec),
              _DeDCell(r.tp == 0 ? '-' : '${r.tp}',           _kDeTp),
              _DeDCell(r.date,                                  _kDeDate),
              _DeDCell(r.tpType,                                _kDeTpType),
              _DeDCell(r.tourPlan,                              _kDeTourPlan),
              _DeDCell('${r.qty}',                              _kDeQty),
              _DeDCell(r.remarks,                               _kDeRemarks),
              _DeStatusCell(status: r.tpStatus,  w: _kDeTpStat),
              _DeStatusCell(status: r.mgrStatus, w: _kDeMgrStat),
              _DeStatusCell(status: r.caStatus,  w: _kDeCaStat),
              _DeDCell('${r.availQty}',                         _kDeAvailQty),
              _DeDCell(r.expenseDescription,                    _kDeExpDesc),
              _DeNumCell(fmt(r.food),         _kDeFood),
              _DeNumCell(fmt(r.conveyance),   _kDeConv),
              _DeNumCell(fmt(r.telFax),       _kDeTelFax),
              _DeNumCell(fmt(r.lodging),      _kDeLodging),
              _DeNumCell(fmt(r.sundry),       _kDeSundry),
              _DeNumCell(fmt(r.totalExpense), _kDeTotal, bold: true),
            ],
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header cell (sortable)
// ─────────────────────────────────────────────────────────────────────────────

class _DeHCell extends StatelessWidget {
  final String   label;
  final double   w;
  final int      colIdx;
  final int      sortCol;
  final bool     sortAsc;
  final void Function(int) onSort;

  const _DeHCell(
      this.label, this.w, this.colIdx, this.sortCol, this.sortAsc, this.onSort);

  @override
  Widget build(BuildContext context) {
    final active = sortCol == colIdx;
    return GestureDetector(
      onTap: () => onSort(colIdx),
      child: SizedBox(
        width: w,
        child: Row(
          children: [
            Flexible(
              child: Text(label,
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 2),
            Icon(
              active
                  ? (sortAsc ? Icons.arrow_upward : Icons.arrow_downward)
                  : Icons.unfold_more,
              size: 12,
              color: active ? AppColors.primary : AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Data cells
// ─────────────────────────────────────────────────────────────────────────────

class _DeDCell extends StatelessWidget {
  final String text;
  final double w;
  const _DeDCell(this.text, this.w);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: w,
      child: Text(
        text,
        style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _DeNumCell extends StatelessWidget {
  final String text;
  final double w;
  final bool   bold;
  const _DeNumCell(this.text, this.w, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: w,
      child: Text(
        text,
        textAlign: TextAlign.right,
        style: AppTypography.footnote.copyWith(
          color:      AppColors.textPrimary,
          fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Status badge cell
// ─────────────────────────────────────────────────────────────────────────────

class _DeStatusCell extends StatelessWidget {
  final String status;
  final double w;
  const _DeStatusCell({required this.status, required this.w});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    if (s.isEmpty) return SizedBox(width: w);

    Color bg, fg;
    if (s == 'approved' || s == 'accepted') {
      bg = const Color(0xFFD1FAE5); fg = const Color(0xFF065F46);
    } else if (s == 'rejected') {
      bg = const Color(0xFFFEE2E2); fg = const Color(0xFF991B1B);
    } else if (s == 'submitted') {
      bg = const Color(0xFFDBEAFE); fg = const Color(0xFF1E40AF);
    } else if (s == 'pending') {
      bg = const Color(0xFFFEF3C7); fg = const Color(0xFF92400E);
    } else if (s == 'cancelled') {
      bg = const Color(0xFFF3F4F6); fg = const Color(0xFF6B7280);
    } else {
      bg = const Color(0xFFF3F4F6); fg = AppColors.textSecondary;
    }

    return SizedBox(
      width: w,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: bg, borderRadius: BorderRadius.circular(4)),
          child: Text(
            status,
            style: AppTypography.caption.copyWith(
                fontSize: 10, color: fg, fontWeight: FontWeight.w600),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared small widgets (all prefixed _De)
// ─────────────────────────────────────────────────────────────────────────────

class _DeSectionCard extends StatelessWidget {
  final Widget child;
  const _DeSectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8, offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _DeLabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _DeLabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTypography.footnote.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _DeDateFieldTile extends StatelessWidget {
  final String       from;
  final String       to;
  final VoidCallback onTap;
  const _DeDateFieldTile(
      {required this.from, required this.to, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.inputBorder),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.calendar,
                size: 16, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$from - $to',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textPrimary),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DePillButton extends StatelessWidget {
  final String       label;
  final IconData     icon;
  final Color        color;
  final bool         loading;
  final VoidCallback? onTap;

  const _DePillButton({
    required this.label,
    required this.icon,
    required this.color,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: onTap == null
              ? AppColors.textTertiary.withOpacity(0.2)
              : color,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              const SizedBox(
                width: 14, height: 14,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            else
              Icon(icon, size: 15, color: Colors.white),
            const SizedBox(width: 6),
            Text(label,
                style: AppTypography.footnote.copyWith(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _DeEntriesDropdown extends StatelessWidget {
  final int              value;
  final void Function(int) onChanged;
  const _DeEntriesDropdown(
      {required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButton<int>(
      value: value,
      isDense: true,
      underline: const SizedBox(),
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      items: [10, 25, 50, 100]
          .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
          .toList(),
      onChanged: (v) { if (v != null) onChanged(v); },
    );
  }
}

class _DeSearchBox extends StatelessWidget {
  final TextEditingController controller;
  const _DeSearchBox({required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Search…',
        hintStyle: AppTypography.footnote
            .copyWith(color: AppColors.textTertiary),
        prefixIcon: const Icon(CupertinoIcons.search,
            size: 15, color: AppColors.textTertiary),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.inputBorder)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: AppColors.inputBorder)),
        filled: true, fillColor: Colors.white,
      ),
    );
  }
}

class _DePagination extends StatelessWidget {
  final int         page;
  final int         totalPages;
  final int         totalCount;
  final int         pageSize;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _DePagination({
    required this.page,
    required this.totalPages,
    required this.totalCount,
    required this.pageSize,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final from = totalCount == 0 ? 0 : (page - 1) * pageSize + 1;
    final to   = (page * pageSize).clamp(0, totalCount);
    return Row(
      children: [
        Text(
          totalCount == 0
              ? 'No entries'
              : 'Showing $from to $to of $totalCount entries',
          style: AppTypography.caption
              .copyWith(color: AppColors.textTertiary),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 18),
          onPressed: onPrev,
          splashRadius: 16,
        ),
        Text('$page / $totalPages',
            style: AppTypography.footnote
                .copyWith(color: AppColors.textSecondary)),
        IconButton(
          icon: const Icon(Icons.chevron_right, size: 18),
          onPressed: onNext,
          splashRadius: 16,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dropdown popup helpers
// ─────────────────────────────────────────────────────────────────────────────

class _DeDropdownTile extends StatelessWidget {
  final String label;
  final String sub;
  final bool   isSelected;
  const _DeDropdownTile(
      {required this.label, required this.sub, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label,
          style: AppTypography.footnote.copyWith(
              color: AppColors.textPrimary,
              fontWeight:
                  isSelected ? FontWeight.w600 : FontWeight.normal)),
      subtitle: sub.isNotEmpty
          ? Text(sub,
              style: AppTypography.caption
                  .copyWith(color: AppColors.textTertiary))
          : null,
    );
  }
}

class _DeCheckBox extends StatelessWidget {
  final bool                  checked;
  final void Function(bool?)  onChanged;
  const _DeCheckBox({required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Checkbox(
      value: checked,
      onChanged: onChanged,
      activeColor: AppColors.primary,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Date-range dialog  (2-month side-by-side calendars)
// ─────────────────────────────────────────────────────────────────────────────

class _DeDateRangeDialog extends StatefulWidget {
  final DateTime from;
  final DateTime to;
  const _DeDateRangeDialog({required this.from, required this.to});

  @override
  State<_DeDateRangeDialog> createState() => _DeDateRangeDialogState();
}

class _DeDateRangeDialogState extends State<_DeDateRangeDialog> {
  late DateTime _start;
  late DateTime _end;
  late DateTime _leftMonth;

  @override
  void initState() {
    super.initState();
    _start     = widget.from;
    _end       = widget.to;
    _leftMonth = DateTime(widget.from.year, widget.from.month);
  }

  DateTime get _rightMonth =>
      DateTime(_leftMonth.year, _leftMonth.month + 1);

  void _onDayTap(DateTime day) {
    setState(() {
      if (_start != _end || day.isBefore(_start)) {
        _start = day;
        _end   = day;
      } else {
        _end = day;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Select Date Range',
                style: AppTypography.title3
                    .copyWith(color: AppColors.textPrimary)),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _DeMonthGrid(
                  month:  _leftMonth,
                  start:  _start,
                  end:    _end,
                  onTap:  _onDayTap,
                  onPrev: () => setState(() =>
                      _leftMonth = DateTime(
                          _leftMonth.year, _leftMonth.month - 1)),
                  onNext: null,
                )),
                const SizedBox(width: 12),
                Expanded(child: _DeMonthGrid(
                  month:  _rightMonth,
                  start:  _start,
                  end:    _end,
                  onTap:  _onDayTap,
                  onPrev: null,
                  onNext: () => setState(() =>
                      _leftMonth = DateTime(
                          _leftMonth.year, _leftMonth.month + 1)),
                )),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel')),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white),
                  onPressed: () =>
                      Navigator.pop(context, _DeDateRange(_start, _end)),
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Single-month grid
// ─────────────────────────────────────────────────────────────────────────────

class _DeMonthGrid extends StatelessWidget {
  final DateTime              month;
  final DateTime              start;
  final DateTime              end;
  final void Function(DateTime) onTap;
  final VoidCallback?         onPrev;
  final VoidCallback?         onNext;

  const _DeMonthGrid({
    required this.month,
    required this.start,
    required this.end,
    required this.onTap,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    const dayLabels = ['Su','Mo','Tu','We','Th','Fr','Sa'];
    final firstDay  = DateTime(month.year, month.month, 1);
    final daysInM   = DateTime(month.year, month.month + 1, 0).day;
    final startWd   = firstDay.weekday % 7;
    const months    = [
      '', 'January','February','March','April','May','June',
      'July','August','September','October','November','December',
    ];

    return Column(
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left, size: 18),
              onPressed: onPrev,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            Expanded(
              child: Text(
                '${months[month.month]} ${month.year}',
                textAlign: TextAlign.center,
                style: AppTypography.footnote
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, size: 18),
              onPressed: onNext,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: dayLabels
              .map((d) => Expanded(
                    child: Center(
                      child: Text(d,
                          style: AppTypography.caption.copyWith(
                              color: AppColors.textTertiary,
                              fontWeight: FontWeight.w600)),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 2),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, childAspectRatio: 1.2),
          itemCount: startWd + daysInM,
          itemBuilder: (_, idx) {
            if (idx < startWd) return const SizedBox();
            final day     = DateTime(month.year, month.month, idx - startWd + 1);
            final inRange = !day.isBefore(start) && !day.isAfter(end);
            final isEdge  = day == start || day == end;

            Color? bg;
            Color  fg = AppColors.textPrimary;
            if (isEdge)       { bg = AppColors.primary; fg = Colors.white; }
            else if (inRange) { bg = AppColors.primary.withOpacity(0.12); }

            return GestureDetector(
              onTap: () => onTap(day),
              child: Container(
                margin: const EdgeInsets.all(1),
                decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(4)),
                child: Center(
                  child: Text('${day.day}',
                      style: AppTypography.caption.copyWith(color: fg)),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
