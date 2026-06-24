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
// Column widths (px).  SUM + 32 h-padding = _kCiTableWidth.
// ─────────────────────────────────────────────────────────────────────────────
const double _kCiSlNo       = 52;
const double _kCiExec       = 160;
const double _kCiDate       = 100;
const double _kCiCheckIn    = 100;
const double _kCiCheckOut   = 100;
const double _kCiWorkDur    = 130;
const double _kCiKm         = 130;
const double _kCiTotal      = 90;
const double _kCiReporting  = 110;
const double _kCiNonReport  = 140;

const double _kCiCellSum =
    _kCiSlNo + _kCiExec + _kCiDate + _kCiCheckIn + _kCiCheckOut +
    _kCiWorkDur + _kCiKm + _kCiTotal + _kCiReporting + _kCiNonReport; // 1112

const double _kCiTableWidth = _kCiCellSum + 32; // 1144

// ─────────────────────────────────────────────────────────────────────────────
// Inline models
// ─────────────────────────────────────────────────────────────────────────────

class _CiExecOption {
  final int    id;
  final String name;
  final String role;

  _CiExecOption({required this.id, required this.name, required this.role});

  factory _CiExecOption.fromJson(Map<String, dynamic> j) => _CiExecOption(
        id:   j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['name'] ?? j['full_name'] ?? '').toString(),
        role: (j['role_name'] ?? j['role'] ?? '').toString(),
      );

  @override
  bool operator ==(Object other) => other is _CiExecOption && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _CiRecord {
  final int    slNo;
  final String executive;
  final String date;
  final String checkIn;
  final String checkOut;
  final String workingDuration;
  final String totalKm;
  final int    totalPings;
  final int    reportingPings;
  final int    nonReportingPings;

  const _CiRecord({
    required this.slNo,
    required this.executive,
    required this.date,
    required this.checkIn,
    required this.checkOut,
    required this.workingDuration,
    required this.totalKm,
    required this.totalPings,
    required this.reportingPings,
    required this.nonReportingPings,
  });

  factory _CiRecord.fromJson(Map<String, dynamic> j) {
    int    n(String k) =>
        (j[k] is int ? j[k] : int.tryParse(j[k]?.toString() ?? '') ?? 0) as int;
    String s(String k) => (j[k] ?? '').toString();
    return _CiRecord(
      slNo:             n('sl_no'),
      executive:        s('executive'),
      date:             s('date'),
      checkIn:          s('check_in'),
      checkOut:         s('check_out'),
      workingDuration:  s('working_duration'),
      totalKm:          s('total_km_travelled'),
      totalPings:       n('total_pings'),
      reportingPings:   n('reporting_pings'),
      nonReportingPings: n('non_reporting_pings'),
    );
  }

  bool matchesQuery(String q) {
    if (q.isEmpty) return true;
    final l = q.toLowerCase();
    return executive.toLowerCase().contains(l) ||
        date.contains(l) ||
        checkIn.toLowerCase().contains(l) ||
        checkOut.toLowerCase().contains(l) ||
        workingDuration.toLowerCase().contains(l) ||
        totalKm.toLowerCase().contains(l) ||
        '$totalPings'.contains(l) ||
        '$reportingPings'.contains(l) ||
        '$nonReportingPings'.contains(l);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class CheckInCheckOutSummaryPage extends StatefulWidget {
  const CheckInCheckOutSummaryPage({super.key});

  @override
  State<CheckInCheckOutSummaryPage> createState() =>
      _CheckInCheckOutSummaryPageState();
}

class _CheckInCheckOutSummaryPageState
    extends State<CheckInCheckOutSummaryPage> {
  // ── Executives ────────────────────────────────────────────────────────────
  List<_CiExecOption>       _allExecs      = [];
  final List<_CiExecOption> _selectedExecs = [];
  bool                      _loadingExecs  = false;

  // ── Date range ────────────────────────────────────────────────────────────
  late DateTime _fromDate;
  late DateTime _toDate;

  // ── Table data ────────────────────────────────────────────────────────────
  List<_CiRecord> _records      = [];
  bool            _loadingData  = false;
  String?         _dataError;
  bool            _hasSubmitted = false;

  // ── Table controls ────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  int _pageSize = 10;
  int _page     = 1;

  // ── Sort ──────────────────────────────────────────────────────────────────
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
        _allExecs     = (data is List ? data : <dynamic>[])
            .map((e) => _CiExecOption.fromJson(e as Map<String, dynamic>))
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
      UrlApi.checkInCheckOutSummary,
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
            .map((e) => _CiRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingData = false;
      });
    } else {
      setState(() {
        _dataError   = res['error']?.toString() ?? 'Failed to fetch data';
        _loadingData = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_dataError!)),
      );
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
    final sheet = wb['CheckIn CheckOut Summary'];
    if (wb.sheets.containsKey('Sheet1')) wb.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('Sl.No'),
      TextCellValue('Executive'),
      TextCellValue('Date'),
      TextCellValue('Check In'),
      TextCellValue('Check Out'),
      TextCellValue('Working Duration'),
      TextCellValue('Total KM Travelled'),
      TextCellValue('Total Pings'),
      TextCellValue('Reporting Pings'),
      TextCellValue('Non-Reporting Pings'),
    ]);

    for (final r in _sorted) {
      sheet.appendRow([
        IntCellValue(r.slNo),
        TextCellValue(r.executive),
        TextCellValue(r.date),
        TextCellValue(r.checkIn),
        TextCellValue(r.checkOut),
        TextCellValue(r.workingDuration),
        TextCellValue(r.totalKm),
        IntCellValue(r.totalPings),
        IntCellValue(r.reportingPings),
        IntCellValue(r.nonReportingPings),
      ]);
    }

    final bytes = wb.save();
    if (bytes != null) {
      final from = _fmtApi(_fromDate);
      final to   = _fmtApi(_toDate);
      downloadXlsx(bytes, 'checkin_checkout_summary_${from}_$to.xlsx');
    }
  }

  // ── Date range picker ─────────────────────────────────────────────────────

  Future<void> _openDatePicker() async {
    final result = await showDateRangePicker(
      context:          context,
      firstDate:        DateTime(2020),
      lastDate:         DateTime.now(),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary:    AppColors.primary,
            onPrimary:  Colors.white,
            onSurface:  AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (result != null) {
      setState(() {
        _fromDate = result.start;
        _toDate   = result.end;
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

  List<_CiRecord> get _filtered {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return _records;
    return _records.where((r) => r.matchesQuery(q)).toList();
  }

  List<_CiRecord> get _sorted {
    final src = List<_CiRecord>.from(_filtered);
    if (_sortCol == 0) return src;
    src.sort((a, b) {
      int cmp;
      switch (_sortCol) {
        case 1:  cmp = a.executive.compareTo(b.executive);               break;
        case 2:  cmp = a.date.compareTo(b.date);                         break;
        case 3:  cmp = a.checkIn.compareTo(b.checkIn);                   break;
        case 4:  cmp = a.checkOut.compareTo(b.checkOut);                 break;
        case 5:  cmp = a.workingDuration.compareTo(b.workingDuration);   break;
        case 6:  cmp = a.totalKm.compareTo(b.totalKm);                   break;
        case 7:  cmp = a.totalPings.compareTo(b.totalPings);             break;
        case 8:  cmp = a.reportingPings.compareTo(b.reportingPings);     break;
        case 9:  cmp = a.nonReportingPings.compareTo(b.nonReportingPings); break;
        default: cmp = 0;
      }
      return _sortAsc ? cmp : -cmp;
    });
    return src;
  }

  List<_CiRecord> get _paged {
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
  String _fmtDisplay(DateTime d) =>
      '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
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

  // ── Page header ───────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Check In - Check Out Summary',
          style: AppTypography.title1.copyWith(
            color:      AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Reports / View',
          style: AppTypography.subheadline
              .copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  // ── Filter card ───────────────────────────────────────────────────────────

  Widget _buildFilterCard() {
    return _CiSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'View Check In - Check Out',
            style: AppTypography.headline
                .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Executives multi-select (left, wider) ───────────────────
              Expanded(
                flex: 3,
                child: _CiLabeledField(
                  label: 'Executives',
                  child: _buildExecsDropdown(),
                ),
              ),
              const SizedBox(width: 16),

              // ── Date Range + buttons (right) ─────────────────────────────
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CiLabeledField(
                      label: 'Date Range',
                      child: _CiDateFieldTile(
                        from:  _fmtDisplay(_fromDate),
                        to:    _fmtDisplay(_toDate),
                        onTap: _openDatePicker,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _CiPillButton(
                          label:   'Submit',
                          icon:    CupertinoIcons.checkmark_circle_fill,
                          color:   const Color(0xFF1B5E20),
                          loading: _loadingData,
                          onTap:   _loadingData ? null : _submit,
                        ),
                        const SizedBox(width: 8),
                        _CiPillButton(
                          label: 'Export',
                          icon:  CupertinoIcons.arrow_down_to_line,
                          color: const Color(0xFF00838F),
                          onTap: (!_hasSubmitted || _loadingData)
                              ? null
                              : _export,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExecsDropdown() {
    return DropdownSearch<_CiExecOption>.multiSelection(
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
              borderSide: const BorderSide(
                  color: AppColors.primary, width: 1.5)),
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
            _CiDropdownTile(
                label: item.name, sub: item.role, isSelected: isSel),
        selectionWidget: (_, __, isSel) =>
            _CiCheckBox(checked: isSel, onChanged: (_) {}),
      ),
    );
  }

  // ── Table card ────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    return _CiSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Show',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              _CiEntriesDropdown(
                value:     _pageSize,
                onChanged: (v) => setState(() { _pageSize = v; _page = 1; }),
              ),
              const SizedBox(width: 8),
              Text('entries',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary)),
              const Spacer(),
              SizedBox(
                width: 220,
                child: _CiSearchBox(controller: _searchCtrl),
              ),
            ],
          ),
          const SizedBox(height: 16),

          LayoutBuilder(builder: (_, bc) {
            final w = bc.maxWidth > _kCiTableWidth
                ? bc.maxWidth
                : _kCiTableWidth;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: w,
                child: _CiSummaryTable(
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

          _CiPagination(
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
            onPageTap:  (n) => setState(() => _page = n),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Table widget
// ─────────────────────────────────────────────────────────────────────────────

class _CiSummaryTable extends StatelessWidget {
  final List<_CiRecord> records;
  final bool            isLoading;
  final bool            hasSubmitted;
  final String?         error;
  final int             sortCol;
  final bool            sortAsc;
  final void Function(int) onSort;
  final VoidCallback    onRetry;

  const _CiSummaryTable({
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
    return Column(children: [_buildHeader(), _buildBody(context)]);
  }

  Widget _buildHeader() {
    return Container(
      color: AppColors.tableHeader,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _CiHCell('Sl.No',               _kCiSlNo,      0,  sortCol, sortAsc, onSort),
          _CiHCell('Executive',            _kCiExec,      1,  sortCol, sortAsc, onSort),
          _CiHCell('Date',                 _kCiDate,      2,  sortCol, sortAsc, onSort),
          _CiHCell('Check In',             _kCiCheckIn,   3,  sortCol, sortAsc, onSort),
          _CiHCell('Check Out',            _kCiCheckOut,  4,  sortCol, sortAsc, onSort),
          _CiHCell('Working Duration',     _kCiWorkDur,   5,  sortCol, sortAsc, onSort),
          _CiHCell('Total KM Travelled',   _kCiKm,        6,  sortCol, sortAsc, onSort),
          _CiHCell('Total Pings',          _kCiTotal,     7,  sortCol, sortAsc, onSort),
          _CiHCell('Reporting Pings',      _kCiReporting, 8,  sortCol, sortAsc, onSort),
          _CiHCell('Non-Reporting Pings',  _kCiNonReport, 9,  sortCol, sortAsc, onSort),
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

    return Column(
      children: List.generate(records.length, (i) {
        final r  = records[i];
        final bg = i.isEven ? Colors.white : AppColors.tableHeader;
        return Container(
          color:   bg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _CiDCell('${r.slNo}',         _kCiSlNo),
              _CiDCell(r.executive,          _kCiExec),
              _CiDCell(r.date,               _kCiDate),
              _CiDCell(r.checkIn,            _kCiCheckIn),
              _CiDCell(r.checkOut,           _kCiCheckOut),
              _CiDCell(r.workingDuration,    _kCiWorkDur),
              _CiDCell(r.totalKm,            _kCiKm),
              _CiNumCell(r.totalPings,       _kCiTotal),
              _CiNumCell(r.reportingPings,   _kCiReporting),
              _CiNumCell(r.nonReportingPings, _kCiNonReport),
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

class _CiHCell extends StatelessWidget {
  final String   label;
  final double   w;
  final int      colIdx;
  final int      sortCol;
  final bool     sortAsc;
  final void Function(int) onSort;

  const _CiHCell(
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
              size:  12,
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

class _CiDCell extends StatelessWidget {
  final String text;
  final double w;
  const _CiDCell(this.text, this.w);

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

class _CiNumCell extends StatelessWidget {
  final int    value;
  final double w;
  const _CiNumCell(this.value, this.w);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: w,
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          '$value',
          style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared small widgets
// ─────────────────────────────────────────────────────────────────────────────

class _CiSectionCard extends StatelessWidget {
  final Widget child;
  const _CiSectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _CiLabeledField extends StatelessWidget {
  final String label;
  final Widget child;
  const _CiLabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTypography.footnote.copyWith(
                color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

class _CiDateFieldTile extends StatelessWidget {
  final String       from;
  final String       to;
  final VoidCallback onTap;
  const _CiDateFieldTile(
      {required this.from, required this.to, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color:        Colors.white,
          border:       Border.all(color: AppColors.inputBorder),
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

class _CiPillButton extends StatelessWidget {
  final String      label;
  final IconData    icon;
  final Color       color;
  final bool        loading;
  final VoidCallback? onTap;

  const _CiPillButton({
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

class _CiEntriesDropdown extends StatelessWidget {
  final int              value;
  final void Function(int) onChanged;
  const _CiEntriesDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButton<int>(
      value:     value,
      isDense:   true,
      underline: const SizedBox(),
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      items: [10, 25, 50, 100]
          .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
          .toList(),
      onChanged: (v) { if (v != null) onChanged(v); },
    );
  }
}

class _CiSearchBox extends StatelessWidget {
  final TextEditingController controller;
  const _CiSearchBox({required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText:  'Search…',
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

// ─────────────────────────────────────────────────────────────────────────────
// Pagination with numbered page buttons
// ─────────────────────────────────────────────────────────────────────────────

class _CiPagination extends StatelessWidget {
  final int              page;
  final int              totalPages;
  final int              totalCount;
  final int              pageSize;
  final VoidCallback?    onPrev;
  final VoidCallback?    onNext;
  final void Function(int) onPageTap;

  const _CiPagination({
    required this.page,
    required this.totalPages,
    required this.totalCount,
    required this.pageSize,
    required this.onPrev,
    required this.onNext,
    required this.onPageTap,
  });

  List<int> _pageNumbers() {
    if (totalPages <= 7) {
      return List.generate(totalPages, (i) => i + 1);
    }
    // Windowed: always show first, last, and up to 5 around current
    final Set<int> nums = {1, totalPages};
    final s = (page - 2).clamp(1, totalPages);
    final e = (page + 2).clamp(1, totalPages);
    for (int i = s; i <= e; i++) nums.add(i);
    final sorted = nums.toList()..sort();
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final from = totalCount == 0 ? 0 : (page - 1) * pageSize + 1;
    final to   = (page * pageSize).clamp(0, totalCount);
    final nums = _pageNumbers();

    return Row(
      children: [
        Text(
          totalCount == 0
              ? 'No entries'
              : 'Showing $from to $to of $totalCount entries',
          style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
        ),
        const Spacer(),

        // Previous
        _CiPageBtn(
          label:    'Previous',
          enabled:  onPrev != null,
          isActive: false,
          onTap:    onPrev,
        ),

        // Page number buttons (with ellipsis gaps)
        for (int i = 0; i < nums.length; i++) ...[
          if (i > 0 && nums[i] - nums[i - 1] > 1) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text('…',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textTertiary)),
            ),
          ],
          _CiPageBtn(
            label:    '${nums[i]}',
            enabled:  true,
            isActive: nums[i] == page,
            onTap:    () => onPageTap(nums[i]),
          ),
        ],

        // Next
        _CiPageBtn(
          label:    'Next',
          enabled:  onNext != null,
          isActive: false,
          onTap:    onNext,
        ),
      ],
    );
  }
}

class _CiPageBtn extends StatelessWidget {
  final String      label;
  final bool        enabled;
  final bool        isActive;
  final VoidCallback? onTap;

  const _CiPageBtn({
    required this.label,
    required this.enabled,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        margin:  const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary
              : enabled
                  ? Colors.white
                  : AppColors.tableHeader,
          border: Border.all(
            color: isActive
                ? AppColors.primary
                : AppColors.inputBorder,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: AppTypography.caption.copyWith(
            color: isActive
                ? Colors.white
                : enabled
                    ? AppColors.textSecondary
                    : AppColors.textTertiary,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dropdown popup helpers
// ─────────────────────────────────────────────────────────────────────────────

class _CiDropdownTile extends StatelessWidget {
  final String label;
  final String sub;
  final bool   isSelected;
  const _CiDropdownTile(
      {required this.label, required this.sub, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label,
          style: AppTypography.footnote.copyWith(
              color:      AppColors.textPrimary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
      subtitle: sub.isNotEmpty
          ? Text(sub,
              style: AppTypography.caption
                  .copyWith(color: AppColors.textTertiary))
          : null,
    );
  }
}

class _CiCheckBox extends StatelessWidget {
  final bool                 checked;
  final void Function(bool?) onChanged;
  const _CiCheckBox({required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Checkbox(
      value:                    checked,
      onChanged:                onChanged,
      activeColor:              AppColors.primary,
      materialTapTargetSize:    MaterialTapTargetSize.shrinkWrap,
    );
  }
}
