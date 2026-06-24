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
// Fixed column widths (px).  SUM + 32px h-padding = _kTableWidth.
// ─────────────────────────────────────────────────────────────────────────────
const double _kSlNo      = 52;
const double _kBBank     = 170;
const double _kPlanQty   = 96;
const double _kTotCol    = 108;
const double _kTotRem    = 108;
const double _kTotPrice  = 96;
const double _kPartA     = 116;
const double _kPartB     = 116;
const double _kPartC     = 116;
const double _kGstAmt    = 108;
const double _kInvoice   = 148;

const double _kCellSum =
    _kSlNo + _kBBank + _kPlanQty + _kTotCol + _kTotRem +
    _kTotPrice + _kPartA + _kPartB + _kPartC + _kGstAmt + _kInvoice; // 1234

const double _kTableWidth = _kCellSum + 32; // 1266

// ─────────────────────────────────────────────────────────────────────────────
// Inline models
// ─────────────────────────────────────────────────────────────────────────────

class _BloodBankOption {
  final int    id;
  final String name;
  final String city;
  _BloodBankOption({required this.id, required this.name, required this.city});

  factory _BloodBankOption.fromJson(Map<String, dynamic> j) => _BloodBankOption(
        id:   j['id'] is int ? j['id'] : int.tryParse(j['id'].toString()) ?? 0,
        name: (j['name'] ?? '').toString(),
        city: (j['city'] ?? '').toString(),
      );

  @override
  bool operator ==(Object other) => other is _BloodBankOption && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

class _SummaryRecord {
  final String slNo;
  final String bloodBank;
  final String plannedQty;
  final String totalCollected;
  final String totalRemaining;
  final String totalPrice;
  final String totalPartA;
  final String totalPartB;
  final String totalPartC;
  final String totalGstAmt;
  final String totalInvoice;

  const _SummaryRecord({
    required this.slNo,
    required this.bloodBank,
    required this.plannedQty,
    required this.totalCollected,
    required this.totalRemaining,
    required this.totalPrice,
    required this.totalPartA,
    required this.totalPartB,
    required this.totalPartC,
    required this.totalGstAmt,
    required this.totalInvoice,
  });

  factory _SummaryRecord.fromJson(Map<String, dynamic> j) {
    String n(String k1, [String k2 = '']) =>
        (j[k1] ?? (k2.isNotEmpty ? j[k2] : null) ?? 0).toString();
    return _SummaryRecord(
      slNo:           n('sl_no'),
      bloodBank:      (j['blood_bank'] ?? '').toString(),
      plannedQty:     n('planned_qty'),
      totalCollected: n('total_collected'),
      totalRemaining: n('total_remaining'),
      totalPrice:     n('total_price'),
      totalPartA:     n('total_part_a_price'),
      totalPartB:     n('total_part_b_price'),
      totalPartC:     n('total_part_c_price'),
      totalGstAmt:    n('total_gst_amt'),
      totalInvoice:   n('total_invoice_price'),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────────────────────

class BloodBankCityCollectionsPage extends StatefulWidget {
  const BloodBankCityCollectionsPage({super.key});

  @override
  State<BloodBankCityCollectionsPage> createState() =>
      _BloodBankCityCollectionsPageState();
}

class _BloodBankCityCollectionsPageState
    extends State<BloodBankCityCollectionsPage> {
  // ── Blood banks dropdown ─────────────────────────────────────────────────
  List<_BloodBankOption>       _allBanks      = [];
  final List<_BloodBankOption> _selectedBanks = [];
  bool                         _loadingBanks  = false;

  // ── States dropdown ──────────────────────────────────────────────────────
  List<StateModel>       _allStates      = [];
  final List<StateModel> _selectedStates = [];
  bool                   _loadingStates  = false;

  // ── Cities dropdown (fetched per selected state) ─────────────────────────
  List<CityModel>       _allCities      = [];
  final List<CityModel> _selectedCities = [];
  bool                  _loadingCities  = false;

  // ── Date range ────────────────────────────────────────────────────────────
  late DateTime _fromDate;
  late DateTime _toDate;

  // ── Table data ─────────────────────────────────────────────────────────────
  List<_SummaryRecord> _records      = [];
  bool                 _loadingData  = false;
  String?              _dataError;
  bool                 _hasSubmitted = false;

  // ── Table controls ────────────────────────────────────────────────────────
  final TextEditingController _searchCtrl = TextEditingController();
  int _pageSize = 10;
  int _page     = 1;

  // ── Validation ────────────────────────────────────────────────────────────
  String? _filterError;

  // ── Dropdown keys (allow programmatic clearing) ───────────────────────────
  Key _bankDdKey   = UniqueKey();
  Key _stateDdKey  = UniqueKey();
  Key _cityDdKey   = UniqueKey();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _toDate   = now;
    _fromDate = now.subtract(const Duration(days: 30));
    _loadBanks();
    _loadStates();
    _searchCtrl.addListener(() => setState(() => _page = 1));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Loaders ───────────────────────────────────────────────────────────────

  Future<void> _loadBanks() async {
    setState(() => _loadingBanks = true);
    final res = await ApiService.get(UrlApi.bloodBanksList);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _allBanks     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _BloodBankOption.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingBanks = false;
      });
    } else {
      setState(() => _loadingBanks = false);
    }
  }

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

  Future<void> _loadCitiesForStates(List<StateModel> states) async {
    if (states.isEmpty) {
      setState(() {
        _allCities = [];
        _selectedCities.clear();
        _cityDdKey = UniqueKey();
      });
      return;
    }
    setState(() => _loadingCities = true);

    // Fetch cities for each selected state in parallel
    final results = await Future.wait(
      states.map((s) => ApiService.get(UrlApi.stateCities(s.id))),
    );

    if (!mounted) return;
    final cities = <CityModel>[];
    for (final res in results) {
      if (res['success'] == true) {
        cities.addAll((res['data'] as List<dynamic>? ?? [])
            .map((e) => CityModel.fromJson(e as Map<String, dynamic>)));
      }
    }
    // Deduplicate by id
    final seen  = <int>{};
    final dedup = cities.where((c) => seen.add(c.id)).toList();

    setState(() {
      _allCities = dedup;
      // Remove selected cities that no longer belong to any selected state
      _selectedCities.removeWhere((c) => !dedup.any((d) => d.id == c.id));
      _cityDdKey   = UniqueKey();
      _loadingCities = false;
    });
  }

  // ── Mutual-exclusion helpers ─────────────────────────────────────────────

  void _onBanksChanged(List<_BloodBankOption> vals) {
    setState(() {
      _selectedBanks
        ..clear()
        ..addAll(vals);
      // Clear state+city group
      if (vals.isNotEmpty) {
        _selectedStates.clear();
        _selectedCities.clear();
        _allCities = [];
        _stateDdKey = UniqueKey();
        _cityDdKey  = UniqueKey();
      }
      _filterError = null;
    });
  }

  void _onStatesChanged(List<StateModel> vals) {
    setState(() {
      _selectedStates
        ..clear()
        ..addAll(vals);
      // Clear blood-bank group
      if (vals.isNotEmpty) {
        _selectedBanks.clear();
        _bankDdKey = UniqueKey();
      }
      _filterError = null;
    });
    _loadCitiesForStates(vals);
  }

  void _onCitiesChanged(List<CityModel> vals) {
    setState(() {
      _selectedCities
        ..clear()
        ..addAll(vals);
      // Clear blood-bank group
      if (vals.isNotEmpty) {
        _selectedBanks.clear();
        _bankDdKey = UniqueKey();
      }
      _filterError = null;
    });
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final hasFilter = _selectedBanks.isNotEmpty ||
        _selectedStates.isNotEmpty ||
        _selectedCities.isNotEmpty;
    setState(() {
      _filterError = hasFilter
          ? null
          : 'Choose either Blood Banks or States & Cities to filter';
    });
    if (!hasFilter) return;

    setState(() {
      _loadingData  = true;
      _dataError    = null;
      _hasSubmitted = true;
      _page         = 1;
    });

    final res = await ApiService.post(
      UrlApi.bbCityCollectionsSummary,
      {
        'blood_bank_ids': _selectedBanks.map((b) => b.id).toList(),
        'state_ids':      _selectedStates.map((s) => s.id).toList(),
        'city_ids':       _selectedCities.map((c) => c.id).toList(),
        'start_date':     _fmtApi(_fromDate),
        'end_date':       _fmtApi(_toDate),
      },
      auth: true,
    );

    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _records     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => _SummaryRecord.fromJson(e as Map<String, dynamic>))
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
    final sheet = wb['BB City Collections'];
    if (wb.sheets.containsKey('Sheet1')) wb.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('Sl.No.'),
      TextCellValue('Blood Bank'),
      TextCellValue('Planned Qty.'),
      TextCellValue('Total Collected'),
      TextCellValue('Total Remaining'),
      TextCellValue('Total Price'),
      TextCellValue('Total Part-A Price'),
      TextCellValue('Total Part-B Price'),
      TextCellValue('Total Part-C Price'),
      TextCellValue('Total GST Amt.'),
      TextCellValue('Total Invoice Price'),
    ]);

    for (final r in _records) {
      sheet.appendRow([
        TextCellValue(r.slNo),
        TextCellValue(r.bloodBank),
        TextCellValue(r.plannedQty),
        TextCellValue(r.totalCollected),
        TextCellValue(r.totalRemaining),
        TextCellValue(r.totalPrice),
        TextCellValue(r.totalPartA),
        TextCellValue(r.totalPartB),
        TextCellValue(r.totalPartC),
        TextCellValue(r.totalGstAmt),
        TextCellValue(r.totalInvoice),
      ]);
    }

    final bytes = wb.save();
    if (bytes != null) {
      final from = _fmtApi(_fromDate);
      final to   = _fmtApi(_toDate);
      downloadXlsx(bytes, 'blood_bank_city_collections_${from}_$to.xlsx');
    }
  }

  // ── Date dialog ───────────────────────────────────────────────────────────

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

  List<_SummaryRecord> get _filtered {
    final q = _searchCtrl.text.toLowerCase().trim();
    if (q.isEmpty) return _records;
    return _records
        .where((r) => r.bloodBank.toLowerCase().contains(q))
        .toList();
  }

  List<_SummaryRecord> get _paged {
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
                'Blood Bank / City Collections',
                style: AppTypography.title1.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Blood-bank-wise aggregated collection summary',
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

          // Row 1: Blood Banks | States
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'Blood Banks',
                  child: _buildBankDropdown(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _LabeledField(
                  label: 'States',
                  child: _buildStateDropdown(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Row 2: Cities | Date Range
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _LabeledField(
                  label: 'Cities',
                  child: _buildCityDropdown(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _LabeledField(
                  label: 'Date Range',
                  child: _DateFieldTile(
                    from:  _fmtDisplay(_fromDate),
                    to:    _fmtDisplay(_toDate),
                    onTap: _openDatePicker,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Note
          Row(
            children: [
              const Icon(CupertinoIcons.info_circle,
                  size: 13, color: AppColors.textTertiary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Note: Choose either Blood Banks or States & Cities to filter the data',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textTertiary),
                ),
              ),
            ],
          ),

          // Validation error
          if (_filterError != null) ...[
            const SizedBox(height: 8),
            Text(_filterError!,
                style: AppTypography.caption
                    .copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: 16),

          // Submit button aligned right
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _PillButton(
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

  Widget _buildBankDropdown() {
    return DropdownSearch<_BloodBankOption>.multiSelection(
      key:          _bankDdKey,
      items:        _allBanks,
      filterFn:     (item, filter) =>
          item.name.toLowerCase().contains(filter.toLowerCase()) ||
          item.city.toLowerCase().contains(filter.toLowerCase()),
      selectedItems: _selectedBanks,
      onChanged:    _onBanksChanged,
      compareFn:    (a, b) => a.id == b.id,
      itemAsString: (item) => item.name,
      enabled:      !_loadingBanks,
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: InputDecoration(
          hintText: _loadingBanks ? 'Loading…' : 'Select blood banks…',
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
                  color: Color(0xFF1560BD), width: 1.5)),
          filled: true, fillColor: Colors.white,
        ),
      ),
      popupProps: PopupPropsMultiSelection.menu(
        showSearchBox:    true,
        showSelectedItems: true,
        fit:              FlexFit.loose,
        constraints:      const BoxConstraints(maxHeight: 340),
        searchFieldProps: const TextFieldProps(
          decoration: InputDecoration(
            hintText:       'Search blood banks…',
            prefixIcon:     Icon(CupertinoIcons.search,
                size: 15, color: AppColors.textTertiary),
            isDense:        true,
            contentPadding: EdgeInsets.symmetric(vertical: 10),
            border:         OutlineInputBorder(),
          ),
        ),
        itemBuilder: (ctx, item, isSel) =>
            _DropdownTile(label: item.name, sub: item.city, isSelected: isSel),
        selectionWidget: (_, __, isSel) =>
            _CheckBox(checked: isSel, onChanged: (_) {}),
      ),
    );
  }

  Widget _buildStateDropdown() {
    return DropdownSearch<StateModel>.multiSelection(
      key:           _stateDdKey,
      items:         _allStates,
      filterFn:      (item, f) =>
          item.stateName.toLowerCase().contains(f.toLowerCase()),
      selectedItems: _selectedStates,
      onChanged:     _onStatesChanged,
      compareFn:     (a, b) => a.id == b.id,
      itemAsString:  (item) => item.stateName,
      enabled:       !_loadingStates,
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: InputDecoration(
          hintText: _loadingStates ? 'Loading…' : 'Select states…',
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
                  color: Color(0xFF1560BD), width: 1.5)),
          filled: true, fillColor: Colors.white,
        ),
      ),
      popupProps: PopupPropsMultiSelection.menu(
        showSearchBox:    true,
        showSelectedItems: true,
        fit:              FlexFit.loose,
        constraints:      const BoxConstraints(maxHeight: 340),
        searchFieldProps: const TextFieldProps(
          decoration: InputDecoration(
            hintText:       'Search states…',
            prefixIcon:     Icon(CupertinoIcons.search,
                size: 15, color: AppColors.textTertiary),
            isDense:        true,
            contentPadding: EdgeInsets.symmetric(vertical: 10),
            border:         OutlineInputBorder(),
          ),
        ),
        itemBuilder: (ctx, item, isSel) =>
            _DropdownTile(label: item.stateName, isSelected: isSel),
        selectionWidget: (_, __, isSel) =>
            _CheckBox(checked: isSel, onChanged: (_) {}),
      ),
    );
  }

  Widget _buildCityDropdown() {
    final enabled = _selectedStates.isNotEmpty && !_loadingCities;
    return DropdownSearch<CityModel>.multiSelection(
      key:           _cityDdKey,
      items:         _allCities,
      filterFn:      (item, f) =>
          item.name.toLowerCase().contains(f.toLowerCase()),
      selectedItems: _selectedCities,
      onChanged:     enabled ? _onCitiesChanged : (_) {},
      compareFn:     (a, b) => a.id == b.id,
      itemAsString:  (item) => item.name,
      enabled:       enabled,
      dropdownDecoratorProps: DropDownDecoratorProps(
        dropdownSearchDecoration: InputDecoration(
          hintText: _loadingCities
              ? 'Loading cities…'
              : _selectedStates.isEmpty
                  ? 'Select a state first…'
                  : 'Select cities…',
          hintStyle: AppTypography.footnote
              .copyWith(color: AppColors.textTertiary),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.inputBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                  color: enabled
                      ? AppColors.inputBorder
                      : AppColors.inputBorder.withOpacity(0.5))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                  color: Color(0xFF1560BD), width: 1.5)),
          filled:    true,
          fillColor: enabled ? Colors.white : AppColors.tableHeader,
        ),
      ),
      popupProps: PopupPropsMultiSelection.menu(
        showSearchBox:    true,
        showSelectedItems: true,
        fit:              FlexFit.loose,
        constraints:      const BoxConstraints(maxHeight: 340),
        searchFieldProps: const TextFieldProps(
          decoration: InputDecoration(
            hintText:       'Search cities…',
            prefixIcon:     Icon(CupertinoIcons.search,
                size: 15, color: AppColors.textTertiary),
            isDense:        true,
            contentPadding: EdgeInsets.symmetric(vertical: 10),
            border:         OutlineInputBorder(),
          ),
        ),
        itemBuilder: (ctx, item, isSel) =>
            _DropdownTile(
              label:      item.name,
              sub:        item.stateName ?? '',
              isSelected: isSel,
            ),
        selectionWidget: (_, __, isSel) =>
            _CheckBox(checked: isSel, onChanged: (_) {}),
      ),
    );
  }

  // ── Table card ────────────────────────────────────────────────────────────

  Widget _buildTableCard() {
    return _SectionCard(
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

          // Table — bounded by LayoutBuilder to prevent CrossAxisAlignment.stretch crash
          LayoutBuilder(builder: (_, bc) {
            final w = bc.maxWidth > _kTableWidth ? bc.maxWidth : _kTableWidth;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: w,
                child: _SummaryTable(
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

          // Pagination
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
// _DropdownTile — popup list item (used by all three dropdowns)
// ─────────────────────────────────────────────────────────────────────────────

class _DropdownTile extends StatelessWidget {
  final String  label;
  final String  sub;
  final bool    isSelected;
  const _DropdownTile(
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
                Text(
                  label,
                  style: AppTypography.subheadline.copyWith(
                    color:      isSelected
                        ? const Color(0xFF1560BD)
                        : AppColors.textPrimary,
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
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
// _SummaryTable — 11-column fixed-width table
// ─────────────────────────────────────────────────────────────────────────────

class _SummaryTable extends StatelessWidget {
  final List<_SummaryRecord> records;
  final int                  pageStart;
  final bool                 isLoading;
  final String?              error;
  final bool                 hasSubmitted;
  final VoidCallback         onRetry;

  const _SummaryTable({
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header — always visible
          Container(
            width:   double.infinity,
            color:   AppColors.tableHeader,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: const Row(
              children: [
                _HCell('Sl.No.',              w: _kSlNo),
                _HCell('Blood Bank',          w: _kBBank),
                _HCell('Planned Qty.',        w: _kPlanQty,  align: TextAlign.right),
                _HCell('Total Collected',     w: _kTotCol,   align: TextAlign.right),
                _HCell('Total Remaining',     w: _kTotRem,   align: TextAlign.right),
                _HCell('Total Price',         w: _kTotPrice, align: TextAlign.right),
                _HCell('Total Part-A Price',  w: _kPartA,    align: TextAlign.right),
                _HCell('Total Part-B Price',  w: _kPartB,    align: TextAlign.right),
                _HCell('Total Part-C Price',  w: _kPartC,    align: TextAlign.right),
                _HCell('Total GST Amt.',      w: _kGstAmt,   align: TextAlign.right),
                _HCell('Total Invoice Price', w: _kInvoice,  align: TextAlign.right, last: true),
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
              text:  'Select filters and click Submit',
            )
          else if (records.isEmpty)
            const _StatusMsg(
              icon:  CupertinoIcons.doc_text,
              color: AppColors.textTertiary,
              text:  'No records found',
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

// ── Header cell ───────────────────────────────────────────────────────────────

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
          child: Text(label,
              textAlign: align,
              style: AppTypography.caption.copyWith(
                color:      AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              )),
        ),
      );
}

// ── Data row ──────────────────────────────────────────────────────────────────

class _DataRow extends StatefulWidget {
  final int            sno;
  final _SummaryRecord record;
  final bool           isEven;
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
            _DCell('${widget.sno}',  w: _kSlNo),
            _DCell(r.bloodBank,      w: _kBBank,     bold: true),
            _DCell(r.plannedQty,     w: _kPlanQty,   align: TextAlign.right),
            _DCell(r.totalCollected, w: _kTotCol,    align: TextAlign.right),
            _DCell(r.totalRemaining, w: _kTotRem,    align: TextAlign.right),
            _DCell(r.totalPrice,     w: _kTotPrice,  align: TextAlign.right),
            _DCell(r.totalPartA,     w: _kPartA,     align: TextAlign.right),
            _DCell(r.totalPartB,     w: _kPartB,     align: TextAlign.right),
            _DCell(r.totalPartC,     w: _kPartC,     align: TextAlign.right),
            _DCell(r.totalGstAmt,    w: _kGstAmt,    align: TextAlign.right),
            _DCell(r.totalInvoice,   w: _kInvoice,   align: TextAlign.right, last: true),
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
// _DateFieldTile
// ─────────────────────────────────────────────────────────────────────────────

class _DateFieldTile extends StatelessWidget {
  final String       from;
  final String       to;
  final VoidCallback onTap;
  const _DateFieldTile(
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
      d.year == _tempFrom!.year &&
      d.month == _tempFrom!.month &&
      d.day == _tempFrom!.day;

  bool _isEnd(DateTime d) =>
      _tempTo != null &&
      d.year == _tempTo!.year &&
      d.month == _tempTo!.month &&
      d.day == _tempTo!.day;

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
            final inRng   = _inRange(d);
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
                        ? Border.all(
                            color: _blue.withOpacity(0.5), width: 1)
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
                  _CalNavBtn(icon: CupertinoIcons.chevron_left,  onTap: _prev),
                  const SizedBox(width: 8),
                  _CalNavBtn(icon: CupertinoIcons.chevron_right, onTap: _next),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(children: [
                      Text(_monthLabel(_leftMonth),
                          style: AppTypography.subheadline.copyWith(
                              color:      AppColors.textPrimary,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      _buildCalendar(_leftMonth),
                    ]),
                  ),
                  Container(
                    width: 1, height: 260,
                    color:  AppColors.separator,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                  Expanded(
                    child: Column(children: [
                      Text(_monthLabel(_rightMonth),
                          style: AppTypography.subheadline.copyWith(
                              color:      AppColors.textPrimary,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      _buildCalendar(_rightMonth),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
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
  final String label;
  final Widget child;
  const _LabeledField({required this.label, required this.child});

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
                    color: Colors.white, strokeWidth: 2))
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
              borderSide: const BorderSide(color: AppColors.inputBorder)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.inputBorder)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                  color: Color(0xFF1560BD), width: 1.5)),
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
