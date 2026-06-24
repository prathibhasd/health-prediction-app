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
// Fixed column widths (px).  SUM + 32px h-padding = _kUeTableWidth.
// Source table: tp_expenses — columns: food, convention, tel_fax, lodging, sundry
// ─────────────────────────────────────────────────────────────────────────────
const double _kUeSlNo    = 52;
const double _kUeExec    = 150;
const double _kUeDate    = 100;
const double _kUeDesc    = 160;
const double _kUeFood    = 80;
const double _kUeConv    = 90;   // convention column
const double _kUeTelFax  = 80;
const double _kUeLodging = 90;
const double _kUeSundry  = 80;
const double _kUeTotal   = 110;

const double _kUeCellSum =
    _kUeSlNo + _kUeExec + _kUeDate + _kUeDesc + _kUeFood +
    _kUeConv + _kUeTelFax + _kUeLodging + _kUeSundry + _kUeTotal; // 992

const double _kUeTableWidth = _kUeCellSum + 32; // 1024

// ─────────────────────────────────────────────────────────────────────────────
// Inline models
// ─────────────────────────────────────────────────────────────────────────────

class _UeExecOption {
  final int    id;
  final String name;
  final String role;

  _UeExecOption({required this.id, required this.name, required this.role});

  factory _UeExecOption.fromJson(Map<String, dynamic> j) => _UeExecOption(
        id:   j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['name'] ?? j['full_name'] ?? '').toString(),
        role: (j['role_name'] ?? j['role'] ?? '').toString(),
      );

  @override
  bool operator ==(Object other) => other is _UeExecOption && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _UeRecord {
  final String executive;
  final String date;
  final String description;
  final double food;
  final double convention;
  final double telFax;
  final double lodging;
  final double sundry;
  final double totalPrice;

  const _UeRecord({
    required this.executive,
    required this.date,
    required this.description,
    required this.food,
    required this.convention,
    required this.telFax,
    required this.lodging,
    required this.sundry,
    required this.totalPrice,
  });

  factory _UeRecord.fromJson(Map<String, dynamic> j) {
    String s(String k1, [String k2 = '']) =>
        (j[k1] ?? (k2.isNotEmpty ? j[k2] : null) ?? '').toString();
    double n(String k1, [String k2 = '']) =>
        (j[k1] ?? (k2.isNotEmpty ? j[k2] : null) ?? 0).toDouble();

    return _UeRecord(
      executive:   s('executive'),
      date:        s('date'),
      description: s('description'),
      food:        n('food'),
      convention:  n('convention'),
      telFax:      n('tel_fax',    'telFax'),
      lodging:     n('lodging'),
      sundry:      n('sundry'),
      totalPrice:  n('total_price', 'totalPrice'),
    );
  }

  // Client-side search — checks all text and numeric fields
  bool matchesQuery(String q) {
    if (q.isEmpty) return true;
    final lower = q.toLowerCase();
    return executive.toLowerCase().contains(lower) ||
        description.toLowerCase().contains(lower) ||
        date.toLowerCase().contains(lower) ||
        food.toString().contains(lower) ||
        convention.toString().contains(lower) ||
        telFax.toString().contains(lower) ||
        lodging.toString().contains(lower) ||
        sundry.toString().contains(lower) ||
        totalPrice.toString().contains(lower);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class UserExpensesSummaryPage extends StatefulWidget {
  const UserExpensesSummaryPage({super.key});

  @override
  State<UserExpensesSummaryPage> createState() =>
      _UserExpensesSummaryPageState();
}

class _UserExpensesSummaryPageState extends State<UserExpensesSummaryPage> {
  // ── Executives dropdown ───────────────────────────────────────────────────
  List<_UeExecOption>       _allExecs      = [];
  final List<_UeExecOption> _selectedExecs = [];
  bool                      _loadingExecs  = false;

  // ── Date range ────────────────────────────────────────────────────────────
  late DateTime _fromDate;
  late DateTime _toDate;

  // ── Table data ────────────────────────────────────────────────────────────
  List<_UeRecord> _records      = [];
  bool            _loadingData  = false;
  String?         _dataError;
  bool            _hasSubmitted = false;

  // ── Table controls ────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  int _pageSize = 10;
  int _page     = 1;

  // ── Sorting ───────────────────────────────────────────────────────────────
  int  _sortCol = 0;   // index of sorted column (0 = none / sl_no)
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

  // ── Loader ────────────────────────────────────────────────────────────────

  Future<void> _loadExecs() async {
    setState(() => _loadingExecs = true);
    final res = await ApiService.get(UrlApi.executivesList);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        final data = res['data'];
        _allExecs     = (data is List ? data : <dynamic>[])
            .map((e) => _UeExecOption.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingExecs = false;
      });
    } else {
      setState(() => _loadingExecs = false);
    }
  }

  // ── Submit ────────────────────────────────────────────────────────────────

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
      UrlApi.userExpensesSummary,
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
            .map((e) => _UeRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingData = false;
      });
    } else {
      final errMsg   = (res['error']?.toString() ?? '').toLowerCase();
      final isNoData = errMsg.contains('not found') ||
          errMsg.contains('no record') ||
          errMsg.contains('no data') ||
          errMsg.contains('404');
      setState(() {
        _records     = isNoData ? [] : _records;
        _dataError   = isNoData
            ? null
            : (res['error']?.toString() ?? 'Failed to fetch data');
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
    final sheet = wb['User Expenses'];
    if (wb.sheets.containsKey('Sheet1')) wb.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('Sl.No.'),
      TextCellValue('Executive'),
      TextCellValue('Date'),
      TextCellValue('Description'),
      TextCellValue('Food'),
      TextCellValue('Convention'),
      TextCellValue('Tel/Fax'),
      TextCellValue('Lodging'),
      TextCellValue('Sundry'),
      TextCellValue('Total Price'),
    ]);

    for (int i = 0; i < _records.length; i++) {
      final r = _records[i];
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(r.executive),
        TextCellValue(_fmtExport(r.date)),
        TextCellValue(r.description),
        DoubleCellValue(r.food),
        DoubleCellValue(r.convention),
        DoubleCellValue(r.telFax),
        DoubleCellValue(r.lodging),
        DoubleCellValue(r.sundry),
        DoubleCellValue(r.totalPrice),
      ]);
    }

    final bytes = wb.save();
    if (bytes != null) {
      final from = _fmtApi(_fromDate);
      final to   = _fmtApi(_toDate);
      downloadXlsx(bytes, 'user_expenses_summary_${from}_$to.xlsx');
    }
  }

  // ── Date dialog ───────────────────────────────────────────────────────────

  void _openDatePicker() async {
    final result = await showDialog<_UeDateRange>(
      context: context,
      builder: (_) => _UeDateRangeDialog(from: _fromDate, to: _toDate),
    );
    if (result != null) {
      setState(() {
        _fromDate = result.from;
        _toDate   = result.to;
      });
    }
  }

  // ── Sorting ───────────────────────────────────────────────────────────────

  void _onSort(int col) {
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

  List<_UeRecord> get _sorted {
    final src = List<_UeRecord>.from(_filtered);
    if (_sortCol == 0) return src; // default order (already sorted by date from API)
    int compare(_UeRecord a, _UeRecord b) {
      int res;
      switch (_sortCol) {
        case 1: res = a.executive.compareTo(b.executive); break;
        case 2: res = a.date.compareTo(b.date); break;
        case 3: res = a.description.compareTo(b.description); break;
        case 4: res = a.food.compareTo(b.food); break;
        case 5: res = a.convention.compareTo(b.convention); break;
        case 6: res = a.telFax.compareTo(b.telFax); break;
        case 7: res = a.lodging.compareTo(b.lodging); break;
        case 8: res = a.sundry.compareTo(b.sundry); break;
        case 9: res = a.totalPrice.compareTo(b.totalPrice); break;
        default: res = 0;
      }
      return _sortAsc ? res : -res;
    }
    src.sort(compare);
    return src;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _fmtApi(DateTime d)     => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
  String _fmtDisplay(DateTime d) => '${_p2(d.day)}/${_p2(d.month)}/${d.year}';
  String _p2(int v)              => v.toString().padLeft(2, '0');

  // "YYYY-MM-DD" → "DD MMM YYYY"
  String _fmtExport(String apiDate) {
    final parts = apiDate.split('-');
    if (parts.length != 3) return apiDate;
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    final m = int.tryParse(parts[1]) ?? 1;
    return '${parts[2]} ${months[m - 1]} ${parts[0]}';
  }

  // Format number with ₹ and 2 decimal places
  String _fmtAmt(double v) => '₹${v.toStringAsFixed(2)}';

  List<_UeRecord> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _records;
    return _records.where((r) => r.matchesQuery(q)).toList();
  }

  List<_UeRecord> get _paged {
    final f = _sorted;
    final s = (_page - 1) * _pageSize;
    if (s >= f.length) return [];
    return f.skip(s).take(_pageSize).toList();
  }

  int get _totalPages =>
      (_filtered.isEmpty ? 1 : (_filtered.length / _pageSize).ceil());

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
                'User Expenses Summary',
                style: AppTypography.title1.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'View expense records by executive and date range',
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        if (_hasSubmitted && _records.isNotEmpty)
          _UePillButton(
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
    return _UeSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filters',
              style: AppTypography.headline
                  .copyWith(color: AppColors.textPrimary)),
          const SizedBox(height: 16),

          // Executives | Date Range
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _UeLabeledField(
                  label: 'Executives',
                  child: _buildExecsDropdown(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _UeLabeledField(
                  label: 'Date Range',
                  child: _UeDateFieldTile(
                    from:  _fmtDisplay(_fromDate),
                    to:    _fmtDisplay(_toDate),
                    onTap: _openDatePicker,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Submit button aligned right
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _UePillButton(
                label:   'Submit',
                icon:    CupertinoIcons.checkmark_circle_fill,
                color:   const Color(0xFF1560BD),
                loading: _loadingData,
                onTap:   _loadingData ? null : _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExecsDropdown() {
    return DropdownSearch<_UeExecOption>.multiSelection(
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
      itemAsString: (item) => item.name,
      enabled:      !_loadingExecs,
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: InputDecoration(
          hintText: _loadingExecs ? 'Loading…' : 'Select executives…',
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
            _UeDropdownTile(label: item.name, sub: item.role, isSelected: isSel),
        selectionWidget: (_, __, isSel) =>
            _UeCheckBox(checked: isSel, onChanged: (_) {}),
      ),
    );
  }

  // ── Table card ────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    return _UeSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Controls
          Row(
            children: [
              Text('Show',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              _UeEntriesDropdown(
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
                child: _UeSearchBox(controller: _searchCtrl),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Table — bounded by LayoutBuilder to prevent layout crash
          LayoutBuilder(builder: (_, bc) {
            final w = bc.maxWidth > _kUeTableWidth ? bc.maxWidth : _kUeTableWidth;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: w,
                child: _UeSummaryTable(
                  records:      _paged,
                  pageStart:    (_page - 1) * _pageSize,
                  isLoading:    _loadingData,
                  error:        _dataError,
                  hasSubmitted: _hasSubmitted,
                  fmtDate:      _fmtExport,
                  fmtAmt:       _fmtAmt,
                  sortCol:      _sortCol,
                  sortAsc:      _sortAsc,
                  onSort:       _onSort,
                  onRetry:      _submit,
                ),
              ),
            );
          }),

          // Pagination
          if (_hasSubmitted &&
              !_loadingData &&
              _dataError == null &&
              _filtered.isNotEmpty) ...[
            const SizedBox(height: 16),
            _UePaginationRow(
              page:       _page,
              totalPages: _totalPages,
              totalItems: _filtered.length,
              pageSize:   _pageSize,
              onPrev: _page > 1
                  ? () => setState(() => _page--)
                  : null,
              onNext: _page < _totalPages
                  ? () => setState(() => _page++)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _UeDropdownTile
// ─────────────────────────────────────────────────────────────────────────────

class _UeDropdownTile extends StatelessWidget {
  final String label;
  final String sub;
  final bool   isSelected;
  const _UeDropdownTile(
      {required this.label, this.sub = '', required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      color: isSelected
          ? const Color(0xFF1560BD).withOpacity(0.07)
          : Colors.white,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: AppTypography.subheadline.copyWith(
                      color: isSelected
                          ? const Color(0xFF1560BD)
                          : AppColors.textPrimary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    )),
                if (sub.isNotEmpty)
                  Text(sub,
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textTertiary)),
              ],
            ),
          ),
          if (isSelected)
            const Icon(CupertinoIcons.checkmark_alt,
                size: 14, color: Color(0xFF1560BD)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _UeCheckBox
// ─────────────────────────────────────────────────────────────────────────────

class _UeCheckBox extends StatelessWidget {
  final bool                checked;
  final ValueChanged<bool?> onChanged;
  const _UeCheckBox({required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Checkbox(
          value:         checked,
          onChanged:     onChanged,
          activeColor:   const Color(0xFF1560BD),
          shape:         RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4)),
          side: const BorderSide(color: AppColors.inputBorder),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// _UeSummaryTable — 10-column sortable fixed-width table
// ─────────────────────────────────────────────────────────────────────────────

class _UeSummaryTable extends StatelessWidget {
  final List<_UeRecord>         records;
  final int                     pageStart;
  final bool                    isLoading;
  final String?                 error;
  final bool                    hasSubmitted;
  final String Function(String) fmtDate;
  final String Function(double) fmtAmt;
  final int                     sortCol;
  final bool                    sortAsc;
  final ValueChanged<int>       onSort;
  final VoidCallback            onRetry;

  const _UeSummaryTable({
    required this.records,
    required this.pageStart,
    required this.isLoading,
    required this.error,
    required this.hasSubmitted,
    required this.fmtDate,
    required this.fmtAmt,
    required this.sortCol,
    required this.sortAsc,
    required this.onSort,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width:   double.infinity,
            color:   AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              children: [
                _UeHCell('Sl.No.',      w: _kUeSlNo,    col: 0,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort),
                _UeHCell('Executive',   w: _kUeExec,    col: 1,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort),
                _UeHCell('Date',        w: _kUeDate,    col: 2,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort),
                _UeHCell('Description', w: _kUeDesc,    col: 3,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort),
                _UeHCell('Food',        w: _kUeFood,    col: 4,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort, align: TextAlign.right),
                _UeHCell('Convention',  w: _kUeConv,    col: 5,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort, align: TextAlign.right),
                _UeHCell('Tel/Fax',     w: _kUeTelFax,  col: 6,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort, align: TextAlign.right),
                _UeHCell('Lodging',     w: _kUeLodging, col: 7,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort, align: TextAlign.right),
                _UeHCell('Sundry',      w: _kUeSundry,  col: 8,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort, align: TextAlign.right),
                _UeHCell('Total Price', w: _kUeTotal,   col: 9,  sortCol: sortCol, sortAsc: sortAsc, onSort: onSort, align: TextAlign.right, last: true),
              ],
            ),
          ),
          Container(width: double.infinity, height: 1, color: AppColors.separator),

          // Body
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF1560BD), strokeWidth: 2.5),
              ),
            )
          else if (error != null)
            _UeStatusMsg(
              icon:  CupertinoIcons.exclamationmark_circle,
              color: AppColors.danger,
              text:  error!,
              action: TextButton(
                onPressed: onRetry,
                child: const Text('Retry',
                    style: TextStyle(color: Color(0xFF1560BD))),
              ),
            )
          else if (!hasSubmitted)
            const _UeStatusMsg(
              icon:  CupertinoIcons.arrow_right_circle,
              color: AppColors.textTertiary,
              text:  'Select filters and click Submit',
            )
          else if (records.isEmpty)
            const _UeStatusMsg(
              icon:  CupertinoIcons.doc_text,
              color: AppColors.textTertiary,
              text:  'No records found',
            )
          else
            ...records.asMap().entries.map((e) => _UeDataRow(
                  sno:     pageStart + e.key + 1,
                  record:  e.value,
                  isEven:  e.key.isEven,
                  fmtDate: fmtDate,
                  fmtAmt:  fmtAmt,
                )),
        ],
      ),
    );
  }
}

// ── Sortable header cell ───────────────────────────────────────────────────────

class _UeHCell extends StatelessWidget {
  final String          label;
  final double          w;
  final int             col;
  final int             sortCol;
  final bool            sortAsc;
  final ValueChanged<int> onSort;
  final bool            last;
  final TextAlign       align;

  const _UeHCell(this.label, {
    required this.w,
    required this.col,
    required this.sortCol,
    required this.sortAsc,
    required this.onSort,
    this.last  = false,
    this.align = TextAlign.left,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = sortCol == col;
    return GestureDetector(
      onTap: () => onSort(col),
      child: SizedBox(
        width: w,
        child: Padding(
          padding: EdgeInsets.only(right: last ? 0 : 8),
          child: Row(
            mainAxisAlignment: align == TextAlign.right
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(label,
                    textAlign: align,
                    style: AppTypography.caption.copyWith(
                      color:      AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 3),
              Icon(
                isActive
                    ? (sortAsc
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down)
                    : CupertinoIcons.chevron_up_chevron_down,
                size:  10,
                color: isActive
                    ? const Color(0xFF1560BD)
                    : AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Data row ──────────────────────────────────────────────────────────────────

class _UeDataRow extends StatefulWidget {
  final int                     sno;
  final _UeRecord               record;
  final bool                    isEven;
  final String Function(String) fmtDate;
  final String Function(double) fmtAmt;

  const _UeDataRow({
    required this.sno,
    required this.record,
    required this.isEven,
    required this.fmtDate,
    required this.fmtAmt,
  });

  @override
  State<_UeDataRow> createState() => _UeDataRowState();
}

class _UeDataRowState extends State<_UeDataRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width:   double.infinity,
        color: _hovered
            ? AppColors.tableRowHover
            : widget.isEven
                ? Colors.white
                : const Color(0xFFFAFCFD),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        child: Row(
          children: [
            _UeDCell('${widget.sno}',           w: _kUeSlNo),
            _UeDCell(r.executive,               w: _kUeExec,    bold: true),
            _UeDCell(widget.fmtDate(r.date),    w: _kUeDate),
            _UeDCell(r.description,             w: _kUeDesc),
            _UeDCell(widget.fmtAmt(r.food),     w: _kUeFood,    align: TextAlign.right),
            _UeDCell(widget.fmtAmt(r.convention), w: _kUeConv,  align: TextAlign.right),
            _UeDCell(widget.fmtAmt(r.telFax),   w: _kUeTelFax,  align: TextAlign.right),
            _UeDCell(widget.fmtAmt(r.lodging),  w: _kUeLodging, align: TextAlign.right),
            _UeDCell(widget.fmtAmt(r.sundry),   w: _kUeSundry,  align: TextAlign.right),
            _UeDCell(widget.fmtAmt(r.totalPrice), w: _kUeTotal, align: TextAlign.right, last: true, bold: true),
          ],
        ),
      ),
    );
  }
}

// ── Data cell ─────────────────────────────────────────────────────────────────

class _UeDCell extends StatelessWidget {
  final String    text;
  final double    w;
  final bool      bold;
  final bool      last;
  final TextAlign align;

  const _UeDCell(this.text, {
    required this.w,
    this.bold  = false,
    this.last  = false,
    this.align = TextAlign.left,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        width: w,
        child: Padding(
          padding: EdgeInsets.only(right: last ? 0 : 8),
          child: Text(
            text.isEmpty ? '—' : text,
            textAlign: align,
            style: AppTypography.caption.copyWith(
              color: text.isEmpty
                  ? AppColors.textTertiary
                  : AppColors.textPrimary,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// _UeDateFieldTile
// ─────────────────────────────────────────────────────────────────────────────

class _UeDateFieldTile extends StatelessWidget {
  final String       from;
  final String       to;
  final VoidCallback onTap;
  const _UeDateFieldTile(
      {required this.from, required this.to, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height:  48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(10),
            border:       Border.all(color: AppColors.inputBorder),
          ),
          child: Row(
            children: [
              const Icon(CupertinoIcons.calendar,
                  size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$from  →  $to',
                  style: AppTypography.subheadline.copyWith(
                    color:      AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(CupertinoIcons.chevron_down,
                  size: 13, color: AppColors.textTertiary),
            ],
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// _UeDateRange + _UeDateRangeDialog  (2-month side-by-side calendar)
// ─────────────────────────────────────────────────────────────────────────────

class _UeDateRange {
  final DateTime from;
  final DateTime to;
  const _UeDateRange(this.from, this.to);
}

class _UeDateRangeDialog extends StatefulWidget {
  final DateTime from;
  final DateTime to;
  const _UeDateRangeDialog({required this.from, required this.to});

  @override
  State<_UeDateRangeDialog> createState() => _UeDateRangeDialogState();
}

class _UeDateRangeDialogState extends State<_UeDateRangeDialog> {
  late DateTime _leftMonth;
  DateTime?     _tempFrom;
  DateTime?     _tempTo;
  bool          _awaitingEnd = false;

  static const _blue = Color(0xFF1560BD);
  static const _days = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

  @override
  void initState() {
    super.initState();
    _tempFrom  = DateTime(widget.from.year, widget.from.month, widget.from.day);
    _tempTo    = DateTime(widget.to.year,   widget.to.month,   widget.to.day);
    _leftMonth = DateTime(_tempFrom!.year,  _tempFrom!.month);
  }

  DateTime get _rightMonth =>
      DateTime(_leftMonth.year, _leftMonth.month + 1);

  void _prev() => setState(() =>
      _leftMonth = DateTime(_leftMonth.year, _leftMonth.month - 1));
  void _next() => setState(() =>
      _leftMonth = DateTime(_leftMonth.year, _leftMonth.month + 1));

  void _selectDay(DateTime d) {
    setState(() {
      if (!_awaitingEnd) {
        _tempFrom    = d;
        _tempTo      = null;
        _awaitingEnd = true;
      } else {
        if (d.isBefore(_tempFrom!)) {
          _tempFrom    = d;
          _tempTo      = null;
          _awaitingEnd = true;
        } else {
          _tempTo      = d;
          _awaitingEnd = false;
        }
      }
    });
  }

  bool _isStart(DateTime d) =>
      _tempFrom != null &&
      d.year == _tempFrom!.year && d.month == _tempFrom!.month && d.day == _tempFrom!.day;

  bool _isEnd(DateTime d) =>
      _tempTo != null &&
      d.year == _tempTo!.year && d.month == _tempTo!.month && d.day == _tempTo!.day;

  bool _inRange(DateTime d) {
    if (_tempFrom == null || _tempTo == null) return false;
    return d.isAfter(_tempFrom!) && d.isBefore(_tempTo!);
  }

  String _monthLabel(DateTime m) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${months[m.month - 1]} ${m.year}';
  }

  Widget _buildCalendar(DateTime month) {
    final firstDay    = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final startWd     = firstDay.weekday % 7;
    final now         = DateTime.now();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: _days
              .map((d) => Expanded(
                    child: Center(
                      child: Text(d,
                          style: AppTypography.caption.copyWith(
                              color:      AppColors.textTertiary,
                              fontWeight: FontWeight.w600)),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 6),
        ...() {
          final cells = <Widget>[];
          int          cell = 0;
          List<Widget> row  = [];

          for (int i = 0; i < startWd; i++) {
            row.add(const Expanded(child: SizedBox(height: 36)));
            cell++;
          }
          for (int day = 1; day <= daysInMonth; day++) {
            final d       = DateTime(month.year, month.month, day);
            final isStart = _isStart(d);
            final isEnd   = _isEnd(d);
            final inRange = _inRange(d);
            final isToday = d.year == now.year &&
                d.month == now.month && d.day == now.day;

            row.add(
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectDay(d),
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: (isStart || isEnd)
                          ? _blue
                          : inRange
                              ? _blue.withOpacity(0.12)
                              : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text('$day',
                          style: AppTypography.caption.copyWith(
                            fontWeight: (isStart || isEnd || isToday)
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: (isStart || isEnd)
                                ? Colors.white
                                : isToday
                                    ? _blue
                                    : AppColors.textPrimary,
                          )),
                    ),
                  ),
                ),
              ),
            );
            cell++;
            if (cell % 7 == 0 || day == daysInMonth) {
              while (cell % 7 != 0) {
                row.add(const Expanded(child: SizedBox(height: 36)));
                cell++;
              }
              cells.add(Row(children: row));
              row = [];
            }
          }
          return cells;
        }(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canApply = _tempFrom != null && _tempTo != null;
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text('Select Date Range',
                    style: AppTypography.headline.copyWith(
                        color:      AppColors.textPrimary,
                        fontWeight: FontWeight.w700)),
                const Spacer(),
                IconButton(
                  onPressed: _prev,
                  icon: const Icon(CupertinoIcons.chevron_left,
                      size: 16, color: AppColors.textSecondary),
                ),
                IconButton(
                  onPressed: _next,
                  icon: const Icon(CupertinoIcons.chevron_right,
                      size: 16, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(_monthLabel(_leftMonth),
                            style: AppTypography.subheadline.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        _buildCalendar(_leftMonth),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(width: 1, color: AppColors.separator),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        Text(_monthLabel(_rightMonth),
                            style: AppTypography.subheadline.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        _buildCalendar(_rightMonth),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_tempFrom != null)
              Text(
                _tempTo != null
                    ? '${_tempFrom!.day}/${_tempFrom!.month}/${_tempFrom!.year}  →  ${_tempTo!.day}/${_tempTo!.month}/${_tempTo!.year}'
                    : 'Select end date…',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary),
              ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('Cancel',
                      style: AppTypography.subheadline
                          .copyWith(color: AppColors.textSecondary)),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: canApply
                      ? () => Navigator.of(context)
                          .pop(_UeDateRange(_tempFrom!, _tempTo!))
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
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
// Shared small widgets
// ─────────────────────────────────────────────────────────────────────────────

class _UeSectionCard extends StatelessWidget {
  final Widget child;
  const _UeSectionCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width:      double.infinity,
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color:      Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset:     const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child:   child,
      );
}

class _UeLabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _UeLabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppTypography.footnote.copyWith(
                color:      AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              )),
          const SizedBox(height: 6),
          child,
        ],
      );
}

class _UePillButton extends StatelessWidget {
  final String       label;
  final IconData     icon;
  final Color        color;
  final bool         loading;
  final VoidCallback? onTap;

  const _UePillButton({
    required this.label,
    required this.icon,
    required this.color,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity:  enabled ? 1.0 : 0.55,
        duration: const Duration(milliseconds: 150),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color:        color,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const SizedBox(
                  width: 14, height: 14,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2),
                )
              else
                Icon(icon, size: 15, color: Colors.white),
              const SizedBox(width: 7),
              Text(label,
                  style: AppTypography.footnote.copyWith(
                    color:      Colors.white,
                    fontWeight: FontWeight.w600,
                  )),
            ],
          ),
        ),
      ),
    );
  }
}

class _UeEntriesDropdown extends StatelessWidget {
  final int              value;
  final ValueChanged<int> onChanged;
  const _UeEntriesDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => DropdownButton<int>(
        value:     value,
        isDense:   true,
        underline: const SizedBox.shrink(),
        style:     AppTypography.footnote.copyWith(
            color: AppColors.textPrimary),
        items: [10, 25, 50, 100].map((n) => DropdownMenuItem(
              value: n,
              child: Text('$n'),
            )).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      );
}

class _UeSearchBox extends StatelessWidget {
  final TextEditingController controller;
  const _UeSearchBox({required this.controller});

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        style:      AppTypography.footnote.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText:       'Search…',
          hintStyle:      AppTypography.footnote
              .copyWith(color: AppColors.textTertiary),
          prefixIcon:     const Icon(CupertinoIcons.search,
              size: 15, color: AppColors.textTertiary),
          isDense:        true,
          contentPadding: const EdgeInsets.symmetric(
              vertical: 10, horizontal: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.inputBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.inputBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                  color: Color(0xFF1560BD), width: 1.5)),
          filled:    true,
          fillColor: Colors.white,
        ),
      );
}

class _UeStatusMsg extends StatelessWidget {
  final IconData  icon;
  final Color     color;
  final String    text;
  final Widget?   action;
  const _UeStatusMsg(
      {required this.icon, required this.color, required this.text,
       this.action});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 36, color: color),
              const SizedBox(height: 10),
              Text(text,
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary)),
              if (action != null) ...[const SizedBox(height: 8), action!],
            ],
          ),
        ),
      );
}

class _UePaginationRow extends StatelessWidget {
  final int          page;
  final int          totalPages;
  final int          totalItems;
  final int          pageSize;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _UePaginationRow({
    required this.page,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    this.onPrev,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final start = (page - 1) * pageSize + 1;
    final end   = (page * pageSize).clamp(0, totalItems);
    return Row(
      children: [
        Text(
          'Showing $start–$end of $totalItems entries',
          style: AppTypography.footnote
              .copyWith(color: AppColors.textSecondary),
        ),
        const Spacer(),
        _UePageBtn(label: 'Previous', enabled: onPrev != null, onTap: onPrev),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color:        const Color(0xFF1560BD),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$page',
              style: AppTypography.footnote.copyWith(
                color:      Colors.white,
                fontWeight: FontWeight.w600,
              )),
        ),
        const SizedBox(width: 8),
        _UePageBtn(label: 'Next', enabled: onNext != null, onTap: onNext),
      ],
    );
  }
}

class _UePageBtn extends StatelessWidget {
  final String       label;
  final bool         enabled;
  final VoidCallback? onTap;
  const _UePageBtn({required this.label, required this.enabled, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color:        enabled ? Colors.white : const Color(0xFFF2F2F7),
            border:       Border.all(
                color: enabled ? AppColors.inputBorder : Colors.transparent),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label,
              style: AppTypography.footnote.copyWith(
                color: enabled
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
                fontWeight: FontWeight.w500,
              )),
        ),
      );
}
