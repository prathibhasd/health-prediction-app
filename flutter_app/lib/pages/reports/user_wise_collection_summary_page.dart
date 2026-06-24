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
// Fixed column widths (px) — must sum + 32px h-padding = _kTableWidth
// ─────────────────────────────────────────────────────────────────────────────
const double _kSlNo        = 52;
const double _kExecutive   = 140;
const double _kBloodBank   = 170;
const double _kVisitDate   = 96;
const double _kQty         = 58;
const double _kAvailQty    = 76;
const double _kRemQty      = 76;
const double _kPrice       = 78;
const double _kPartA       = 96;
const double _kPartB       = 96;
const double _kPartC       = 96;
const double _kGst         = 68;
const double _kTotal       = 148;
const double _kTpStatus    = 96;
const double _kMgrStatus   = 96;
const double _kCaStatus    = 96;

// sum of all column widths
const double _kCellSum = _kSlNo + _kExecutive + _kBloodBank + _kVisitDate +
    _kQty + _kAvailQty + _kRemQty + _kPrice +
    _kPartA + _kPartB + _kPartC + _kGst + _kTotal +
    _kTpStatus + _kMgrStatus + _kCaStatus; // 1538

// table content width = cells + 16px left + 16px right padding
const double _kTableWidth = _kCellSum + 32; // 1570

// ─────────────────────────────────────────────────────────────────────────────
// Inline models
// ─────────────────────────────────────────────────────────────────────────────

class _UserOption {
  final int    id;
  final String name;
  final String role;
  _UserOption({required this.id, required this.name, required this.role});

  factory _UserOption.fromJson(Map<String, dynamic> j) => _UserOption(
        id:   j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['userName'] ?? j['name'] ?? j['username'] ?? '').toString(),
        role: (j['roleName'] ?? j['role'] ?? '').toString(),
      );

  @override
  bool operator ==(Object other) => other is _UserOption && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class _CollectionRecord {
  final String executive;
  final String bloodBank;
  final String visitDate;
  final String qty;
  final String availQty;
  final String remQty;
  final String price;
  final String partAPrice;
  final String partBPrice;
  final String partCPrice;
  final String gst;
  final String totalInvoice;
  final String tpStatus;
  final String mgrStatus;
  final String caStatus;

  const _CollectionRecord({
    required this.executive,
    required this.bloodBank,
    required this.visitDate,
    required this.qty,
    required this.availQty,
    required this.remQty,
    required this.price,
    required this.partAPrice,
    required this.partBPrice,
    required this.partCPrice,
    required this.gst,
    required this.totalInvoice,
    required this.tpStatus,
    required this.mgrStatus,
    required this.caStatus,
  });

  factory _CollectionRecord.fromJson(Map<String, dynamic> j) {
    String s(String k1, [String k2 = '', String k3 = '']) =>
        (j[k1] ?? (k2.isNotEmpty ? j[k2] : null) ?? (k3.isNotEmpty ? j[k3] : null) ?? '').toString();
    String n(String k1, [String k2 = '']) =>
        (j[k1] ?? (k2.isNotEmpty ? j[k2] : null) ?? 0).toString();

    return _CollectionRecord(
      executive:    s('executive', 'executiveName', 'executive_name'),
      bloodBank:    s('bloodBank', 'blood_bank', 'bloodBankName'),
      visitDate:    s('visitDate', 'visit_date'),
      qty:          n('qty', 'quantity'),
      availQty:     n('availQty', 'avail_qty'),
      remQty:       n('remQty', 'rem_qty'),
      price:        n('price'),
      partAPrice:   n('partAPrice', 'part_a_price'),
      partBPrice:   n('partBPrice', 'part_b_price'),
      partCPrice:   n('partCPrice', 'part_c_price'),
      gst:          n('gst', 'gstPercent'),
      totalInvoice: n('totalInvoicePrice', 'total_invoice_price'),
      tpStatus:     s('tpStatus', 'tp_status'),
      mgrStatus:    s('mgrStatus', 'mgr_status'),
      caStatus:     s('caStatus', 'ca_status'),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class UserWiseCollectionSummaryPage extends StatefulWidget {
  const UserWiseCollectionSummaryPage({super.key});

  @override
  State<UserWiseCollectionSummaryPage> createState() =>
      _UserWiseCollectionSummaryPageState();
}

class _UserWiseCollectionSummaryPageState
    extends State<UserWiseCollectionSummaryPage> {
  // ── Users ─────────────────────────────────────────────────────────────────
  List<_UserOption>       _allUsers         = [];
  final List<_UserOption> _selectedUsers    = [];
  bool                    _loadingUsers     = false;

  // ── Date range ────────────────────────────────────────────────────────────
  late DateTime _fromDate;
  late DateTime _toDate;

  // ── Table data ─────────────────────────────────────────────────────────────
  List<_CollectionRecord> _records      = [];
  bool                    _loadingData  = false;
  String?                 _dataError;
  bool                    _hasSubmitted = false;

  // ── Table controls ────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  int _pageSize = 10;
  int _page     = 1;

  // ── Validation ────────────────────────────────────────────────────────────
  String? _execError;

  // ── Dropdown key (for clearing) ───────────────────────────────────────────
  final GlobalKey<DropdownSearchState<_UserOption>> _ddKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate   = now;
    _fromDate = now.subtract(const Duration(days: 30));
    _loadUsers();
    _searchCtrl.addListener(() => setState(() => _page = 1));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── API ───────────────────────────────────────────────────────────────────

  Future<void> _loadUsers() async {
    setState(() => _loadingUsers = true);
    final res = await ApiService.get(UrlApi.users, queryParams: {'roleId': '1'});
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _allUsers     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _UserOption.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingUsers = false;
      });
    } else {
      setState(() => _loadingUsers = false);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _execError = _selectedUsers.isEmpty
          ? 'Please select at least one executive'
          : null;
    });
    if (_execError != null) return;

    setState(() {
      _loadingData  = true;
      _dataError    = null;
      _hasSubmitted = true;
      _page         = 1;
    });

    final res = await ApiService.post(
      UrlApi.userCollectionSummary,
      {
        'userIds':  _selectedUsers.map((u) => u.id).toList(),
        'fromDate': _fmtApi(_fromDate),
        'toDate':   _fmtApi(_toDate),
        'roleId':   1,
      },
      auth: true,
    );

    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _records     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _CollectionRecord.fromJson(e as Map<String, dynamic>))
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
        _dataError   = isNoData ? null : (res['error']?.toString() ?? 'Failed to fetch data');
        _loadingData = false;
      });
    }
  }

  // ── Export ────────────────────────────────────────────────────────────────

  void _export() {
    if (_records.isEmpty) return;

    final wb    = Excel.createExcel();
    final sheet = wb['Collections'];
    if (wb.sheets.containsKey('Sheet1')) wb.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('Sl.No.'),
      TextCellValue('Executive'),
      TextCellValue('Blood Bank'),
      TextCellValue('Visit Date'),
      TextCellValue('Qty'),
      TextCellValue('Avail Qty'),
      TextCellValue('Rem Qty'),
      TextCellValue('Price'),
      TextCellValue('Part A Price'),
      TextCellValue('Part B Price'),
      TextCellValue('Part C Price'),
      TextCellValue('GST (%)'),
      TextCellValue('Total Invoice Price'),
      TextCellValue('TP Status'),
      TextCellValue('Mgr Status'),
      TextCellValue('CA Status'),
    ]);

    for (int i = 0; i < _records.length; i++) {
      final r = _records[i];
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(r.executive),
        TextCellValue(r.bloodBank),
        TextCellValue(r.visitDate),
        TextCellValue(r.qty),
        TextCellValue(r.availQty),
        TextCellValue(r.remQty),
        TextCellValue(r.price),
        TextCellValue(r.partAPrice),
        TextCellValue(r.partBPrice),
        TextCellValue(r.partCPrice),
        TextCellValue(r.gst),
        TextCellValue(r.totalInvoice),
        TextCellValue(r.tpStatus),
        TextCellValue(r.mgrStatus),
        TextCellValue(r.caStatus),
      ]);
    }

    final bytes = wb.save();
    if (bytes != null) {
      downloadXlsx(bytes, 'user_collection_summary.xlsx');
    }
  }

  // ── Date picker dialog ────────────────────────────────────────────────────

  void _openDatePicker() async {
    final result = await showDialog<_DateRange>(
      context: context,
      builder: (_) => _DateRangeDialog(from: _fromDate, to: _toDate),
    );
    if (result != null) {
      setState(() {
        _fromDate = result.from;
        _toDate   = result.to;
      });
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _fmtApi(DateTime d)     => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
  String _fmtDisplay(DateTime d) => '${_p2(d.day)}/${_p2(d.month)}/${d.year}';
  String _p2(int v)              => v.toString().padLeft(2, '0');

  List<_CollectionRecord> get _filtered {
    final q = _searchCtrl.text.toLowerCase().trim();
    if (q.isEmpty) return _records;
    return _records.where((r) =>
        r.executive.toLowerCase().contains(q) ||
        r.bloodBank.toLowerCase().contains(q) ||
        r.visitDate.toLowerCase().contains(q)).toList();
  }

  List<_CollectionRecord> get _paged {
    final f = _filtered;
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
                'User Wise Collection Summary',
                style: AppTypography.title1.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Executive-wise blood collection details',
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        if (_hasSubmitted && _records.isNotEmpty)
          _PillButton(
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
    return _SectionCard(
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
              // ── Executives multi-select ─────────────────────────
              Expanded(
                flex: 5,
                child: _LabeledField(
                  label:    'Executives',
                  errorMsg: _execError,
                  child:    _buildExecDropdown(),
                ),
              ),
              const SizedBox(width: 16),
              // ── Date range ──────────────────────────────────────
              Expanded(
                flex: 4,
                child: _LabeledField(
                  label: 'Date Range',
                  child: _DateFieldTile(
                    from:  _fmtDisplay(_fromDate),
                    to:    _fmtDisplay(_toDate),
                    onTap: _openDatePicker,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // ── Submit ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: _PillButton(
                  label:   'Submit',
                  icon:    CupertinoIcons.checkmark_circle_fill,
                  color:   const Color(0xFF1560BD),
                  loading: _loadingData,
                  onTap:   _loadingData ? null : _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExecDropdown() {
    return DropdownSearch<_UserOption>.multiSelection(
      key:          _ddKey,
      items:        _allUsers,
      filterFn:     (item, filter) =>
          item.name.toLowerCase().contains(filter.toLowerCase()) ||
          item.role.toLowerCase().contains(filter.toLowerCase()),
      selectedItems: _selectedUsers,
      onChanged: (vals) => setState(() {
        _selectedUsers
          ..clear()
          ..addAll(vals);
        _execError = null;
      }),
      compareFn:    (a, b) => a.id == b.id,
      itemAsString: (item) => item.name,
      enabled:      !_loadingUsers,
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: InputDecoration(
          hintText: _loadingUsers
              ? 'Loading executives…'
              : 'Select executives…',
          hintStyle: AppTypography.footnote
              .copyWith(color: AppColors.textTertiary),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.inputBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: _execError != null
                  ? AppColors.danger
                  : AppColors.inputBorder,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: Color(0xFF1560BD), width: 1.5),
          ),
          filled:    true,
          fillColor: Colors.white,
        ),
      ),
      popupProps: PopupPropsMultiSelection.menu(
        showSearchBox:    true,
        showSelectedItems: true,
        fit:              FlexFit.loose,
        constraints:      const BoxConstraints(maxHeight: 360),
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
        itemBuilder: (ctx, item, isSelected) =>
            _ExecListTile(item: item, isSelected: isSelected),
        selectionWidget: (ctx, item, isSelected) =>
            _CheckBox(checked: isSelected, onChanged: (_) {}),
      ),
    );
  }

  // ── Table card ────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Controls row ──────────────────────────────────────
          Row(
            children: [
              Text('Show',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              _EntriesDropdown(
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
                child: _SearchBox(controller: _searchCtrl),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Horizontally scrollable table ─────────────────────
          // Use LayoutBuilder so the table always has a finite width
          // from its parent; the horizontal scroll view then allows
          // overflow beyond that if the table is wider.
          LayoutBuilder(builder: (_, boxConstraints) {
            final outerW = boxConstraints.maxWidth;
            final tableW = outerW > _kTableWidth ? outerW : _kTableWidth;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: tableW,
                child: _CollectionTable(
                  records:      _paged,
                  pageStart:    (_page - 1) * _pageSize,
                  isLoading:    _loadingData,
                  error:        _dataError,
                  hasSubmitted: _hasSubmitted,
                  onRetry:      _submit,
                ),
              ),
            );
          }),

          // ── Pagination ────────────────────────────────────────
          if (_hasSubmitted &&
              !_loadingData &&
              _dataError == null &&
              _filtered.isNotEmpty) ...[
            const SizedBox(height: 16),
            _PaginationRow(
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
// _ExecListTile  (popup item for multi-select dropdown)
// ─────────────────────────────────────────────────────────────────────────────

class _ExecListTile extends StatelessWidget {
  final _UserOption item;
  final bool        isSelected;
  const _ExecListTile({required this.item, required this.isSelected});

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
                Text(
                  item.name,
                  style: AppTypography.subheadline.copyWith(
                    color:      isSelected
                        ? const Color(0xFF1560BD)
                        : AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (item.role.isNotEmpty)
                  Text(item.role,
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
// _CollectionTable — fixed-width cells, NO CrossAxisAlignment.stretch
// (CrossAxisAlignment.stretch inside a horizontal SingleChildScrollView
//  causes "Cannot hit test a render box that has never been laid out"
//  because it requests unbounded width from the Column)
// ─────────────────────────────────────────────────────────────────────────────

class _CollectionTable extends StatelessWidget {
  final List<_CollectionRecord> records;
  final int                     pageStart;
  final bool                    isLoading;
  final String?                 error;
  final bool                    hasSubmitted;
  final VoidCallback            onRetry;

  const _CollectionTable({
    required this.records,
    required this.pageStart,
    required this.isLoading,
    required this.error,
    required this.hasSubmitted,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      // ⚠ Do NOT use crossAxisAlignment: stretch here — the Column is inside
      //   a horizontally-scrolling SizedBox, so its cross-axis (width) is
      //   already bounded by the SizedBox.  Stretch is both unnecessary and
      //   safe to omit; start keeps children at their natural widths.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row — always visible ──────────────────────
          Container(
            width:   double.infinity,
            color:   AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: const Row(
              children: [
                _HCell('Sl.No.',              w: _kSlNo),
                _HCell('Executive',           w: _kExecutive),
                _HCell('Blood Bank',          w: _kBloodBank),
                _HCell('Visit Date',          w: _kVisitDate),
                _HCell('Qty',                w: _kQty,     align: TextAlign.right),
                _HCell('Avail Qty',           w: _kAvailQty, align: TextAlign.right),
                _HCell('Rem Qty',             w: _kRemQty,   align: TextAlign.right),
                _HCell('Price',              w: _kPrice,    align: TextAlign.right),
                _HCell('Part A Price',        w: _kPartA,    align: TextAlign.right),
                _HCell('Part B Price',        w: _kPartB,    align: TextAlign.right),
                _HCell('Part C Price',        w: _kPartC,    align: TextAlign.right),
                _HCell('GST (%)',             w: _kGst,      align: TextAlign.right),
                _HCell('Total Invoice Price', w: _kTotal,     align: TextAlign.right),
                _HCell('TP Status',           w: _kTpStatus,  align: TextAlign.center),
                _HCell('Mgr Status',          w: _kMgrStatus, align: TextAlign.center),
                _HCell('CA Status',           w: _kCaStatus,  align: TextAlign.center, last: true),
              ],
            ),
          ),
          // Separator — width: double.infinity works here because the
          // parent Column is bounded by the outer SizedBox.
          Container(width: double.infinity, height: 1, color: AppColors.separator),

          // ── Body ─────────────────────────────────────────────
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child:   Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF1560BD), strokeWidth: 2.5),
              ),
            )
          else if (error != null)
            _StatusMsg(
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
            const _StatusMsg(
              icon:  CupertinoIcons.arrow_right_circle,
              color: AppColors.textTertiary,
              text:  'Select executives and date range, then click Submit',
            )
          else if (records.isEmpty)
            const _StatusMsg(
              icon:  CupertinoIcons.doc_text,
              color: AppColors.textTertiary,
              text:  'No data found',
            )
          else
            ...records.asMap().entries.map((e) => _DataRow(
                  sno:    pageStart + e.key + 1,
                  record: e.value,
                  isEven: e.key.isEven,
                )),
        ],
      ),
    );
  }
}

// ── Fixed-width header cell ───────────────────────────────────────────────────

class _HCell extends StatelessWidget {
  final String    label;
  final double    w;
  final bool      last;
  final TextAlign align;
  const _HCell(this.label,
      {required this.w, this.last = false, this.align = TextAlign.left});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: w,
        child: Padding(
          padding: EdgeInsets.only(right: last ? 0 : 8),
          child: Text(
            label,
            textAlign: align,
            style: AppTypography.caption.copyWith(
              color:      AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

// ── Data row ──────────────────────────────────────────────────────────────────

class _DataRow extends StatefulWidget {
  final int               sno;
  final _CollectionRecord record;
  final bool              isEven;
  const _DataRow(
      {required this.sno, required this.record, required this.isEven});

  @override
  State<_DataRow> createState() => _DataRowState();
}

class _DataRowState extends State<_DataRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width:    double.infinity,
        color: _hovered
            ? AppColors.tableRowHover
            : widget.isEven
                ? Colors.white
                : const Color(0xFFFAFCFD),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        child: Row(
          children: [
            _DCell('${widget.sno}', w: _kSlNo),
            _DCell(r.executive,     w: _kExecutive, bold: true),
            _DCell(r.bloodBank,     w: _kBloodBank),
            _DCell(r.visitDate,     w: _kVisitDate),
            _DCell(r.qty,           w: _kQty,      align: TextAlign.right),
            _DCell(r.availQty,      w: _kAvailQty, align: TextAlign.right),
            _DCell(r.remQty,        w: _kRemQty,   align: TextAlign.right),
            _DCell(r.price,         w: _kPrice,    align: TextAlign.right),
            _DCell(r.partAPrice,    w: _kPartA,    align: TextAlign.right),
            _DCell(r.partBPrice,    w: _kPartB,    align: TextAlign.right),
            _DCell(r.partCPrice,    w: _kPartC,    align: TextAlign.right),
            _DCell(r.gst,           w: _kGst,      align: TextAlign.right),
            _DCell(r.totalInvoice,  w: _kTotal,     align: TextAlign.right),
            _StatusCell(r.tpStatus,  w: _kTpStatus),
            _StatusCell(r.mgrStatus, w: _kMgrStatus),
            _StatusCell(r.caStatus,  w: _kCaStatus, last: true),
          ],
        ),
      ),
    );
  }
}

class _DCell extends StatelessWidget {
  final String    text;
  final double    w;
  final bool      bold;
  final bool      last;
  final TextAlign align;
  const _DCell(this.text, {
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
// _StatusCell — coloured badge for TP / Mgr / CA status columns
// ─────────────────────────────────────────────────────────────────────────────

class _StatusCell extends StatelessWidget {
  final String text;
  final double w;
  final bool   last;
  const _StatusCell(this.text, {required this.w, this.last = false});

  Color _bg(String v) {
    switch (v.toLowerCase()) {
      case 'approved': return const Color(0xFFE6F9ED);
      case 'rejected': return const Color(0xFFFFEDEC);
      case 'pending':  return const Color(0xFFFFF4E5);
      default:         return AppColors.tableHeader;
    }
  }

  Color _fg(String v) {
    switch (v.toLowerCase()) {
      case 'approved': return const Color(0xFF1A7F45);
      case 'rejected': return AppColors.danger;
      case 'pending':  return const Color(0xFF995C00);
      default:         return AppColors.textTertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = text.isEmpty ? '—' : text;
    final isEmpty = text.isEmpty;
    return SizedBox(
      width: w,
      child: Padding(
        padding: EdgeInsets.only(right: last ? 0 : 8),
        child: Center(
          child: isEmpty
              ? Text('—',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textTertiary))
              : Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color:        _bg(text),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color:      _fg(text),
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _DateFieldTile
// ─────────────────────────────────────────────────────────────────────────────

class _DateFieldTile extends StatelessWidget {
  final String       from;
  final String       to;
  final VoidCallback onTap;
  const _DateFieldTile(
      {required this.from, required this.to, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height:  48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(10),
          border:       Border.all(color: AppColors.inputBorder, width: 1.0),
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
}

// ─────────────────────────────────────────────────────────────────────────────
// _DateRange + _DateRangeDialog  (2-month side-by-side calendar)
// ─────────────────────────────────────────────────────────────────────────────

class _DateRange {
  final DateTime from;
  final DateTime to;
  const _DateRange(this.from, this.to);
}

class _DateRangeDialog extends StatefulWidget {
  final DateTime from;
  final DateTime to;
  const _DateRangeDialog({required this.from, required this.to});

  @override
  State<_DateRangeDialog> createState() => _DateRangeDialogState();
}

class _DateRangeDialogState extends State<_DateRangeDialog> {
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

  void _prevMonth() => setState(() =>
      _leftMonth = DateTime(_leftMonth.year, _leftMonth.month - 1));
  void _nextMonth() => setState(() =>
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
      d.year  == _tempFrom!.year &&
      d.month == _tempFrom!.month &&
      d.day   == _tempFrom!.day;

  bool _isEnd(DateTime d) =>
      _tempTo != null &&
      d.year  == _tempTo!.year &&
      d.month == _tempTo!.month &&
      d.day   == _tempTo!.day;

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
            final inRng   = _inRange(d);
            final now     = DateTime.now();
            final isToday = d.year == now.year &&
                d.month == now.month &&
                d.day   == now.day;

            row.add(Expanded(
              child: GestureDetector(
                onTap: () => _selectDay(d),
                child: Container(
                  height: 36,
                  margin: isStart || isEnd
                      ? const EdgeInsets.symmetric(vertical: 2)
                      : inRng
                          ? const EdgeInsets.symmetric(vertical: 3)
                          : EdgeInsets.zero,
                  decoration: BoxDecoration(
                    color: isStart || isEnd
                        ? _blue
                        : inRng
                            ? _blue.withOpacity(0.12)
                            : Colors.transparent,
                    borderRadius: isStart || isEnd
                        ? BorderRadius.circular(10)
                        : inRng
                            ? BorderRadius.circular(4)
                            : null,
                    border: isToday && !isStart && !isEnd
                        ? Border.all(color: _blue.withOpacity(0.5), width: 1)
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      '$day',
                      style: AppTypography.footnote.copyWith(
                        color: isStart || isEnd
                            ? Colors.white
                            : isToday
                                ? _blue
                                : AppColors.textPrimary,
                        fontWeight: isStart || isEnd || isToday
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ),
            ));
            cell++;

            if (cell % 7 == 0) {
              cells.add(Row(children: row));
              cells.add(const SizedBox(height: 2));
              row = [];
            }
          }

          if (row.isNotEmpty) {
            while (row.length < 7) {
              row.add(const Expanded(child: SizedBox(height: 36)));
            }
            cells.add(Row(children: row));
          }
          return cells;
        }(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final canApply = _tempFrom != null && _tempTo != null;
    String p2(int v)         => v.toString().padLeft(2, '0');
    String fmtD(DateTime? d) =>
        d == null ? '—' : '${p2(d.day)}/${p2(d.month)}/${d.year}';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 48, vertical: 48),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Title + nav ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Select Date Range',
                            style: AppTypography.title3.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('${fmtD(_tempFrom)}  →  ${fmtD(_tempTo)}',
                            style: AppTypography.subheadline.copyWith(
                                color:      _blue,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  _CalNavBtn(
                      icon: CupertinoIcons.chevron_left, onTap: _prevMonth),
                  const SizedBox(width: 8),
                  _CalNavBtn(
                      icon: CupertinoIcons.chevron_right, onTap: _nextMonth),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 20),
            // ── Two calendars ─────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(_monthLabel(_leftMonth),
                            style: AppTypography.subheadline.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        _buildCalendar(_leftMonth),
                      ],
                    ),
                  ),
                  Container(
                    width: 1, height: 260,
                    color:  AppColors.separator,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(_monthLabel(_rightMonth),
                            style: AppTypography.subheadline.copyWith(
                                color:      AppColors.textPrimary,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        _buildCalendar(_rightMonth),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            // ── Actions ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel',
                        style: AppTypography.subheadline
                            .copyWith(color: AppColors.textSecondary)),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: canApply
                        ? () => Navigator.of(context)
                            .pop(_DateRange(_tempFrom!, _tempTo!))
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:        _blue,
                      foregroundColor:        Colors.white,
                      disabledBackgroundColor: AppColors.separator,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      elevation: 0,
                    ),
                    child: Text('Apply',
                        style: AppTypography.subheadline.copyWith(
                            color:      Colors.white,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared small helpers
// ─────────────────────────────────────────────────────────────────────────────

class _StatusMsg extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   text;
  final Widget?  action;
  const _StatusMsg({
    required this.icon,
    required this.color,
    required this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: color.withOpacity(0.5)),
            const SizedBox(height: 12),
            Text(text,
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 8), action!],
          ],
        ),
      );
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        padding:    const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(16),
          border:       Border.all(color: AppColors.separator),
          boxShadow: [
            BoxShadow(
              color:      Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset:     const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );
}

class _LabeledField extends StatelessWidget {
  final String  label;
  final String? errorMsg;
  final Widget  child;
  const _LabeledField(
      {required this.label, required this.child, this.errorMsg});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize:       MainAxisSize.min,
        children: [
          Text(label,
              style: AppTypography.footnote.copyWith(
                  color:      AppColors.textSecondary,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          child,
          if (errorMsg != null) ...[
            const SizedBox(height: 5),
            Text(errorMsg!,
                style: AppTypography.caption.copyWith(
                    color: AppColors.danger)),
          ],
        ],
      );
}

class _PillButton extends StatelessWidget {
  final String        label;
  final IconData      icon;
  final Color         color;
  final bool          loading;
  final VoidCallback? onTap;
  const _PillButton({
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: enabled ? color : color.withOpacity(0.4),
          borderRadius: BorderRadius.circular(12),
          boxShadow: enabled
              ? [
                  BoxShadow(
                      color:      color.withOpacity(0.25),
                      blurRadius: 8,
                      offset:     const Offset(0, 3))
                ]
              : null,
        ),
        child: loading
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(label,
                      style: AppTypography.subheadline.copyWith(
                          color:      Colors.white,
                          fontWeight: FontWeight.w600)),
                ],
              ),
      ),
    );
  }
}

class _CheckBox extends StatelessWidget {
  final bool               checked;
  final ValueChanged<bool> onChanged;
  const _CheckBox({required this.checked, required this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onChanged(!checked),
        child: Container(
          width:  18, height: 18,
          decoration: BoxDecoration(
            color:        checked
                ? const Color(0xFF1560BD)
                : Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: checked
                  ? const Color(0xFF1560BD)
                  : AppColors.inputBorder,
              width: 1.5,
            ),
          ),
          child: checked
              ? const Icon(Icons.check, size: 12, color: Colors.white)
              : null,
        ),
      );
}

class _CalNavBtn extends StatelessWidget {
  final IconData     icon;
  final VoidCallback onTap;
  const _CalNavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width:  32, height: 32,
          decoration: BoxDecoration(
            color:        AppColors.tableHeader,
            borderRadius: BorderRadius.circular(8),
            border:       Border.all(color: AppColors.separator),
          ),
          child: Icon(icon, size: 14, color: AppColors.textSecondary),
        ),
      );
}

class _EntriesDropdown extends StatelessWidget {
  final int               value;
  final ValueChanged<int> onChanged;
  const _EntriesDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Container(
        height:  36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: AppColors.inputBorder),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            value:            value,
            isDense:          true,
            style:            AppTypography.footnote
                .copyWith(color: AppColors.textPrimary),
            iconSize:         16,
            iconEnabledColor: AppColors.textTertiary,
            items: [10, 25, 50, 100]
                .map((n) => DropdownMenuItem(
                      value: n,
                      child: Text('$n',
                          style: AppTypography.footnote
                              .copyWith(color: AppColors.textPrimary)),
                    ))
                .toList(),
            onChanged: (v) { if (v != null) onChanged(v); },
          ),
        ),
      );
}

class _SearchBox extends StatelessWidget {
  final TextEditingController controller;
  const _SearchBox({required this.controller});

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        style: AppTypography.subheadline
            .copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText:       'Search…',
          hintStyle:      AppTypography.subheadline
              .copyWith(color: AppColors.textTertiary),
          prefixIcon:     const Icon(CupertinoIcons.search,
              size: 16, color: AppColors.textTertiary),
          isDense:        true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          fillColor:      Colors.white,
          filled:         true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: AppColors.inputBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:   const BorderSide(color: AppColors.inputBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide:
                const BorderSide(color: Color(0xFF1560BD), width: 1.5),
          ),
        ),
      );
}

class _PaginationRow extends StatelessWidget {
  final int           page;
  final int           totalPages;
  final int           totalItems;
  final int           pageSize;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _PaginationRow({
    required this.page,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final start = (page - 1) * pageSize + 1;
    final end   = (page * pageSize).clamp(0, totalItems);
    return Row(
      children: [
        Text('Showing $start–$end of $totalItems entries',
            style: AppTypography.footnote
                .copyWith(color: AppColors.textSecondary)),
        const Spacer(),
        _PageBtn(label: 'Previous', enabled: onPrev != null, onTap: onPrev),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color:        const Color(0xFF1560BD),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$page',
              style: AppTypography.footnote.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 6),
        _PageBtn(label: 'Next', enabled: onNext != null, onTap: onNext),
      ],
    );
  }
}

class _PageBtn extends StatelessWidget {
  final String        label;
  final bool          enabled;
  final VoidCallback? onTap;
  const _PageBtn(
      {required this.label, required this.enabled, this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color:        enabled ? Colors.white : AppColors.tableHeader,
            borderRadius: BorderRadius.circular(8),
            border:       Border.all(color: AppColors.separator),
          ),
          child: Text(label,
              style: AppTypography.footnote.copyWith(
                  color:      enabled
                      ? AppColors.textPrimary
                      : AppColors.textTertiary,
                  fontWeight: FontWeight.w500)),
        ),
      );
}
