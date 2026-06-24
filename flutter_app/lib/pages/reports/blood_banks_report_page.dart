// ignore_for_file: use_build_context_synchronously
import 'package:dropdown_search/dropdown_search.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/xlsx_downloader.dart';
import '../../models/reference_models.dart';
import '../../url_api.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Inline model
// ─────────────────────────────────────────────────────────────────────────────

class _BBRecord {
  final String name;
  final String city;
  final String state;
  final String contact;

  const _BBRecord({
    required this.name,
    required this.city,
    required this.state,
    required this.contact,
  });

  factory _BBRecord.fromJson(Map<String, dynamic> j) => _BBRecord(
        name: j['name']?.toString() ?? '',
        city: j['city_name']?.toString() ??
            j['cityName']?.toString() ??
            j['city']?.toString() ??
            '',
        state: j['state_name']?.toString() ??
            j['stateName']?.toString() ??
            j['state']?.toString() ??
            '',
        contact: j['mobile_no']?.toString() ??
            j['mobileNo']?.toString() ??
            j['entity_contact_person']?.toString() ??
            j['contact']?.toString() ??
            '',
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class BloodBanksReportPage extends StatefulWidget {
  const BloodBanksReportPage({super.key});

  @override
  State<BloodBanksReportPage> createState() => _BloodBanksReportPageState();
}

class _BloodBanksReportPageState extends State<BloodBanksReportPage> {
  // ── State dropdown ─────────────────────────────────────────────────────────
  List<StateModel> _allStates    = [];
  StateModel?      _selectedState;
  bool             _loadingStates = false;
  String?          _stateError;

  // ── Table data ─────────────────────────────────────────────────────────────
  List<_BBRecord> _records      = [];
  bool            _loadingData  = false;
  String?         _dataError;
  bool            _hasSubmitted = false;

  // ── Table controls ─────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  int _pageSize = 10;
  int _page     = 1;

  @override
  void initState() {
    super.initState();
    _loadStates();
    _searchCtrl.addListener(() => setState(() => _page = 1));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── API calls ─────────────────────────────────────────────────────────────

  Future<void> _loadStates() async {
    setState(() => _loadingStates = true);
    final res = await ApiService.get(UrlApi.states);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _allStates     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => StateModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingStates = false;
      });
    } else {
      setState(() => _loadingStates = false);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _stateError = _selectedState == null ? 'Please select a state' : null;
    });
    if (_stateError != null) return;

    setState(() {
      _loadingData  = true;
      _dataError    = null;
      _hasSubmitted = true;
      _page         = 1;
    });

    final res = await ApiService.get(
      UrlApi.bloodBanks,
      queryParams: {
        'stateId': _selectedState!.id.toString(),
        'roleId':  '1',
      },
    );

    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _records     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _BBRecord.fromJson(e as Map<String, dynamic>))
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
    if (_records.isEmpty) return;

    final wb    = Excel.createExcel();
    final sheet = wb['Blood Banks'];
    if (wb.sheets.containsKey('Sheet1')) wb.delete('Sheet1');

    // Header row
    sheet.appendRow([
      TextCellValue('S.No.'),
      TextCellValue('Blood Bank Name'),
      TextCellValue('City'),
      TextCellValue('State'),
      TextCellValue('Contact'),
    ]);

    // Data rows
    for (int i = 0; i < _records.length; i++) {
      final r = _records[i];
      sheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(r.name),
        TextCellValue(r.city),
        TextCellValue(r.state),
        TextCellValue(r.contact),
      ]);
    }

    final bytes = wb.save();
    if (bytes != null) {
      final stateName = _selectedState?.stateName
              .replaceAll(' ', '_')
              .toLowerCase() ??
          'report';
      downloadXlsx(bytes, 'blood_banks_$stateName.xlsx');
    }
  }

  // ── Computed ──────────────────────────────────────────────────────────────

  List<_BBRecord> get _filtered {
    final q = _searchCtrl.text.toLowerCase().trim();
    if (q.isEmpty) return _records;
    return _records
        .where((r) =>
            r.name.toLowerCase().contains(q) ||
            r.city.toLowerCase().contains(q) ||
            r.state.toLowerCase().contains(q) ||
            r.contact.toLowerCase().contains(q))
        .toList();
  }

  List<_BBRecord> get _paged {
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
                'Blood Banks',
                style: AppTypography.title1.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'State-wise blood bank directory',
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
          Text(
            'Filters',
            style: AppTypography.headline
                .copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── State dropdown ──────────────────────────────────
              Expanded(
                flex: 5,
                child: _LabeledField(
                  label:    'State',
                  errorMsg: _stateError,
                  child:    _buildStateDropdown(),
                ),
              ),
              const SizedBox(width: 16),
              // ── Submit ─────────────────────────────────────────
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

  Widget _buildStateDropdown() {
    return DropdownSearch<StateModel>(
      items:        _allStates,
      filterFn:     (item, filter) =>
          item.stateName.toLowerCase().contains(filter.toLowerCase()),
      selectedItem: _selectedState,
      onChanged: (val) => setState(() {
        _selectedState = val;
        _stateError    = null;
      }),
      compareFn:    (a, b) => a.id == b.id,
      itemAsString: (item) => item.stateName,
      enabled:      !_loadingStates,
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: InputDecoration(
          hintText: _loadingStates ? 'Loading states…' : 'Select state…',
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
              color: _stateError != null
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
      popupProps: PopupProps.menu(
        showSearchBox: true,
        fit:           FlexFit.loose,
        constraints:   const BoxConstraints(maxHeight: 320),
        searchFieldProps: const TextFieldProps(
          decoration: InputDecoration(
            hintText:       'Search state…',
            prefixIcon:     Icon(CupertinoIcons.search,
                size: 15, color: AppColors.textTertiary),
            isDense:        true,
            contentPadding: EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(),
          ),
        ),
        itemBuilder: (ctx, item, isSelected) =>
            _StateListTile(item: item, isSelected: isSelected),
      ),
    );
  }

  // ── Table card ────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Controls row ────────────────────────────────────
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

          // ── Table ───────────────────────────────────────────
          _BBTable(
            records:      _paged,
            pageStart:    (_page - 1) * _pageSize,
            isLoading:    _loadingData,
            error:        _dataError,
            hasSubmitted: _hasSubmitted,
            onRetry:      _submit,
          ),

          // ── Pagination ──────────────────────────────────────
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
// _StateListTile  (custom popup item for the dropdown)
// ─────────────────────────────────────────────────────────────────────────────

class _StateListTile extends StatelessWidget {
  final StateModel item;
  final bool       isSelected;
  const _StateListTile({required this.item, required this.isSelected});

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
            child: Text(
              item.stateName,
              style: AppTypography.footnote.copyWith(
                color:      isSelected
                    ? const Color(0xFF1560BD)
                    : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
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
// _BBTable
// ─────────────────────────────────────────────────────────────────────────────

class _BBTable extends StatelessWidget {
  final List<_BBRecord> records;
  final int             pageStart;
  final bool            isLoading;
  final String?         error;
  final bool            hasSubmitted;
  final VoidCallback    onRetry;

  const _BBTable({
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
      child: Column(
        children: [
          // ── Header row — always visible ──────────────────────
          Container(
            color:   AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              children: [
                _HeaderCell('#',               flex: 1),
                _HeaderCell('Blood Bank Name', flex: 5),
                _HeaderCell('City',            flex: 3),
                _HeaderCell('State',           flex: 3),
                _HeaderCell('Contact',         flex: 3),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.separator),

          // ── Body ─────────────────────────────────────────────
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF1560BD), strokeWidth: 2.5),
              ),
            )
          else if (error != null)
            _StatusMessage(
              icon:  CupertinoIcons.exclamationmark_circle,
              color: AppColors.danger,
              text:  error!,
              action: TextButton(
                onPressed: onRetry,
                child: Text('Retry',
                    style: TextStyle(color: const Color(0xFF1560BD))),
              ),
            )
          else if (!hasSubmitted)
            const _StatusMessage(
              icon:  CupertinoIcons.arrow_right_circle,
              color: AppColors.textTertiary,
              text:  'Select a state and click Submit',
            )
          else if (records.isEmpty)
            const _StatusMessage(
              icon:  CupertinoIcons.doc_text,
              color: AppColors.textTertiary,
              text:  'No data found',
            )
          else
            ...records.asMap().entries.map((e) => _DataRow(
                  sno:     pageStart + e.key + 1,
                  name:    e.value.name,
                  city:    e.value.city,
                  state:   e.value.state,
                  contact: e.value.contact,
                  isEven:  e.key.isEven,
                )),
        ],
      ),
    );
  }
}

// ── Table sub-widgets ─────────────────────────────────────────────────────────

class _HeaderCell extends StatelessWidget {
  final String label;
  final int    flex;
  const _HeaderCell(this.label, {required this.flex});

  @override
  Widget build(BuildContext context) => Expanded(
        flex: flex,
        child: Text(
          label,
          style: AppTypography.footnote.copyWith(
            color:      AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _DataRow extends StatefulWidget {
  final int    sno;
  final String name;
  final String city;
  final String state;
  final String contact;
  final bool   isEven;

  const _DataRow({
    required this.sno,
    required this.name,
    required this.city,
    required this.state,
    required this.contact,
    required this.isEven,
  });

  @override
  State<_DataRow> createState() => _DataRowState();
}

class _DataRowState extends State<_DataRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: _hovered
            ? AppColors.tableRowHover
            : widget.isEven
                ? Colors.white
                : const Color(0xFFFAFCFD),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 16),
        child: Row(
          children: [
            Expanded(flex: 1, child: _Cell('${widget.sno}')),
            Expanded(flex: 5, child: _Cell(widget.name, bold: true)),
            Expanded(flex: 3, child: _Cell(widget.city)),
            Expanded(flex: 3, child: _Cell(widget.state)),
            Expanded(flex: 3, child: _Cell(widget.contact)),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final bool   bold;
  const _Cell(this.text, {this.bold = false});

  @override
  Widget build(BuildContext context) => Text(
        text.isEmpty ? '—' : text,
        style: AppTypography.footnote.copyWith(
          color: text.isEmpty
              ? AppColors.textTertiary
              : AppColors.textPrimary,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
        overflow: TextOverflow.ellipsis,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared small helpers  (mirrors periodic_work_summary_page.dart exactly)
// ─────────────────────────────────────────────────────────────────────────────

class _StatusMessage extends StatelessWidget {
  final IconData icon;
  final Color    color;
  final String   text;
  final Widget?  action;
  const _StatusMessage({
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
        mainAxisSize:        MainAxisSize.min,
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
                style:
                    AppTypography.caption.copyWith(color: AppColors.danger)),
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
                width:  20,
                height: 20,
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
            value:   value,
            isDense: true,
            style:
                AppTypography.footnote.copyWith(color: AppColors.textPrimary),
            iconSize:          16,
            iconEnabledColor:  AppColors.textTertiary,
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
                  color: enabled
                      ? AppColors.textPrimary
                      : AppColors.textTertiary,
                  fontWeight: FontWeight.w500)),
        ),
      );
}
