import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Model ─────────────────────────────────────────────────────────────────────

class _WhRow {
  final int slNo;
  final int id;
  final String warehouseName;
  final String city;
  final String state;
  final String pincode;
  final String mobile;
  final String email;
  final int totalBoxes;
  final int totalUnits;
  final double totalLitres;

  const _WhRow({
    required this.slNo,
    required this.id,
    required this.warehouseName,
    required this.city,
    required this.state,
    required this.pincode,
    required this.mobile,
    required this.email,
    required this.totalBoxes,
    required this.totalUnits,
    required this.totalLitres,
  });

  factory _WhRow.fromJson(Map<String, dynamic> j) => _WhRow(
        slNo: int.tryParse(j['sl_no']?.toString() ?? '') ?? 0,
        id: int.tryParse(j['id']?.toString() ?? '') ?? 0,
        warehouseName: j['warehouse_name']?.toString() ?? '-',
        city: j['city']?.toString() ?? '-',
        state: j['state']?.toString() ?? '-',
        pincode: j['pincode']?.toString() ?? '-',
        mobile: j['mobile']?.toString() ?? '-',
        email: j['email']?.toString() ?? '-',
        totalBoxes: int.tryParse(j['total_boxes']?.toString() ?? '') ?? 0,
        totalUnits: int.tryParse(j['total_units']?.toString() ?? '') ?? 0,
        totalLitres:
            double.tryParse(j['total_litres']?.toString() ?? '') ?? 0.0,
      );

  bool matchesSearch(String q) {
    if (q.isEmpty) return true;
    final lq = q.toLowerCase();
    return warehouseName.toLowerCase().contains(lq) ||
        city.toLowerCase().contains(lq) ||
        state.toLowerCase().contains(lq) ||
        pincode.toLowerCase().contains(lq) ||
        mobile.toLowerCase().contains(lq) ||
        email.toLowerCase().contains(lq);
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────

class CollectionWarehousesPage extends StatefulWidget {
  const CollectionWarehousesPage({super.key});

  @override
  State<CollectionWarehousesPage> createState() =>
      _CollectionWarehousesPageState();
}

class _CollectionWarehousesPageState
    extends State<CollectionWarehousesPage> {
  List<_WhRow> _allRows = [];
  bool _loading = true;
  String? _error;

  final _searchCtrl = TextEditingController();
  String _search = '';
  int _page = 1;
  int _pageSize = 10;

  String _sortCol = 'slNo';
  bool _sortAsc = true;

  @override
  void initState() {
    super.initState();
    _loadList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadList() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.get(UrlApi.collectionWarehousesList);
      if (!mounted) return;
      if (res['success'] == true) {
        final list = (res['data'] as List? ?? []);
        setState(() {
          _allRows = list
              .map((j) => _WhRow.fromJson(j as Map<String, dynamic>))
              .toList();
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

  // ── Sorted & filtered ─────────────────────────────────────────────────────

  List<_WhRow> get _filtered =>
      _allRows.where((r) => r.matchesSearch(_search)).toList()
        ..sort((a, b) {
          int cmp;
          switch (_sortCol) {
            case 'slNo':
              cmp = a.slNo.compareTo(b.slNo);
              break;
            case 'warehouseName':
              cmp = a.warehouseName.compareTo(b.warehouseName);
              break;
            case 'city':
              cmp = a.city.compareTo(b.city);
              break;
            case 'state':
              cmp = a.state.compareTo(b.state);
              break;
            case 'totalBoxes':
              cmp = a.totalBoxes.compareTo(b.totalBoxes);
              break;
            case 'totalUnits':
              cmp = a.totalUnits.compareTo(b.totalUnits);
              break;
            case 'totalLitres':
              cmp = a.totalLitres.compareTo(b.totalLitres);
              break;
            default:
              cmp = 0;
          }
          return _sortAsc ? cmp : -cmp;
        });

  List<_WhRow> get _paginated {
    final src = _filtered;
    final start = (_page - 1) * _pageSize;
    final end = (start + _pageSize).clamp(0, src.length);
    if (start >= src.length) return [];
    return src.sublist(start, end);
  }

  int get _totalPages =>
      (_filtered.isEmpty ? 1 : (_filtered.length / _pageSize).ceil());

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

  // ── Actions ───────────────────────────────────────────────────────────────

  void _openView(_WhRow row) {
    showDialog(
      context: context,
      builder: (ctx) => _TourPlanDetailsDialog(
        warehouseId: row.id,
        warehouseName: row.warehouseName,
      ),
    );
  }

  void _openTransfer(_WhRow row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _TransferDialog(
        warehouseId: row.id,
        warehouseName: row.warehouseName,
      ),
    );
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transfer completed successfully')),
      );
      _loadList();
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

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
              Expanded(child: _buildTableCard()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Collection Warehouses',
            style: AppTypography.title1.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Warehouses',
            style: AppTypography.subheadline
                .copyWith(color: AppColors.textSecondary),
          ),
        ],
      );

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
          _buildCardTitle(),
          const Divider(height: 1, color: AppColors.separator),
          _buildToolbar(),
          const Divider(height: 1, color: AppColors.separator),
          Expanded(child: _buildBody()),
          const Divider(height: 1, color: AppColors.separator),
          _buildPagination(),
        ],
      ),
    );
  }

  Widget _buildCardTitle() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Text(
          'Warehouse List',
          style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
      );

  Widget _buildToolbar() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            const Text('Show',
                style:
                    TextStyle(fontSize: 13, color: AppColors.textSecondary)),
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
                    if (v != null) {
                      setState(() {
                        _pageSize = v;
                        _page = 1;
                      });
                    }
                  },
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text('entries',
                style:
                    TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const Spacer(),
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
                            setState(() {
                              _search = '';
                              _page = 1;
                            });
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 0, horizontal: 8),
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
                onChanged: (v) => setState(() {
                  _search = v;
                  _page = 1;
                }),
              ),
            ),
          ],
        ),
      );

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle,
                size: 40, color: AppColors.danger),
            const SizedBox(height: 10),
            Text(_error!,
                style: const TextStyle(color: AppColors.danger)),
            const SizedBox(height: 10),
            TextButton(
                onPressed: _loadList, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_filtered.isEmpty) {
      return const Center(
        child: Text('No data available in table',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: _buildTable(),
      ),
    );
  }

  Widget _buildTable() {
    final rows = _paginated;
    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      border: TableBorder(
        horizontalInside: BorderSide(
            color: AppColors.separator.withOpacity(0.6), width: 0.5),
      ),
      children: [
        _headerRow(),
        ...rows.asMap().entries.map((e) => _dataRow(e.value, e.key)),
      ],
    );
  }

  TableRow _headerRow() {
    final cols = [
      ('slNo', 'SL. NO', false),
      ('warehouseName', 'WAREHOUSE NAME', true),
      ('city', 'CITY', true),
      ('state', 'STATE', true),
      ('pincode', 'PINCODE', false),
      ('mobile', 'MOBILE', false),
      ('email', 'EMAIL', false),
      ('totalBoxes', 'TOTAL BOXES', true),
      ('totalUnits', 'TOTAL UNITS', true),
      ('totalLitres', 'TOTAL LITRES', true),
      ('actions', 'ACTION', false),
    ];
    return TableRow(
      decoration: const BoxDecoration(color: AppColors.tableHeader),
      children: cols.map((c) {
        return GestureDetector(
          onTap: c.$3 ? () => _setSort(c.$1) : null,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(c.$2,
                    style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4)),
                if (c.$3) ...[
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

  TableRow _dataRow(_WhRow row, int index) {
    final bg = index.isEven ? Colors.white : AppColors.tableHeader;
    return TableRow(
      decoration: BoxDecoration(color: bg),
      children: [
        _cell('${row.slNo}'),
        _wideCell(row.warehouseName, width: 180),
        _cell(row.city),
        _cell(row.state),
        _cell(row.pincode),
        _cell(row.mobile),
        _wideCell(row.email, width: 160),
        _numCell(row.totalBoxes.toString()),
        _numCell(row.totalUnits.toString()),
        _numCell(row.totalLitres.toStringAsFixed(2)),
        // Action: stacked View + Transfer buttons
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 88,
                height: 30,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _openView(row),
                  child: const Text('View',
                      style:
                          TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: 88,
                height: 30,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6)),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _openTransfer(row),
                  child: const Text('Transfer',
                      style:
                          TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _cell(String text) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textPrimary)),
      );

  Widget _wideCell(String text, {double width = 140}) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: SizedBox(
          width: width,
          child: Text(text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textPrimary)),
        ),
      );

  Widget _numCell(String text) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(text,
            textAlign: TextAlign.right,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600)),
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
          _pageBtn('Previous',
              _page > 1 ? () => setState(() => _page--) : null),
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
          _pageBtn('Next',
              _page < _totalPages ? () => setState(() => _page++) : null),
        ],
      ),
    );
  }

  Widget _pageBtn(String label, VoidCallback? onTap) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(
              color: enabled
                  ? AppColors.inputBorder
                  : AppColors.separator),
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
}

// ── Tour Plan Details Dialog ──────────────────────────────────────────────────

class _TourPlanDetailsDialog extends StatefulWidget {
  final int warehouseId;
  final String warehouseName;

  const _TourPlanDetailsDialog({
    required this.warehouseId,
    required this.warehouseName,
  });

  @override
  State<_TourPlanDetailsDialog> createState() =>
      _TourPlanDetailsDialogState();
}

class _TourPlanDetailsDialogState extends State<_TourPlanDetailsDialog> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiService.get(
          UrlApi.collectionWarehouseTourPlanDetails(widget.warehouseId));
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _rows = (res['data'] as List? ?? [])
              .map((e) => e as Map<String, dynamic>)
              .toList();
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

  static const _headers = [
    'VISIT DATE',
    'EMPLOYEE NAME',
    'BLOOD BANK',
    'NO. OF BOXES',
    'NO. OF UNITS',
    'NO. OF LITRES',
    'DATE',
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 700,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogTitle('Tour Plan Details'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13),
                    children: [
                      const TextSpan(text: 'Warehouse: '),
                      TextSpan(
                        text: widget.warehouseName,
                        style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.separator),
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
                  scrollDirection: Axis.vertical,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _buildInnerTable(),
                  ),
                ),
              ),
            const Divider(height: 1, color: AppColors.separator),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 12),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Close',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInnerTable() {
    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      border: TableBorder(
        horizontalInside: BorderSide(
            color: AppColors.separator.withOpacity(0.6), width: 0.5),
        top: const BorderSide(color: AppColors.separator, width: 0.5),
      ),
      children: [
        // Header
        TableRow(
          decoration: const BoxDecoration(color: AppColors.tableHeader),
          children: _headers
              .map((h) => Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    child: Text(h,
                        style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4)),
                  ))
              .toList(),
        ),
        if (_rows.isEmpty)
          TableRow(children: [
            TableCell(
              child: Container(
                color: Colors.white,
                child: const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No records found',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13)),
                  ),
                ),
              ),
            ),
            // Empty cells for other columns
            ...List.generate(
                6, (_) => const TableCell(child: SizedBox.shrink())),
          ])
        else
          ..._rows.asMap().entries.map((e) {
            final row = e.value;
            final bg = e.key.isEven ? Colors.white : AppColors.tableHeader;
            return TableRow(
              decoration: BoxDecoration(color: bg),
              children: [
                _tc(row['visit_date']?.toString() ?? '-'),
                _tc(row['employee_name']?.toString() ?? '-'),
                _tcWide(row['blood_bank']?.toString() ?? '-'),
                _tcNum(row['no_of_boxes']?.toString() ?? '0'),
                _tcNum(row['no_of_units']?.toString() ?? '0'),
                _tcNum(row['no_of_litres']?.toString() ?? '0'),
                _tc(row['date']?.toString() ?? '-'),
              ],
            );
          }),
      ],
    );
  }

  Widget _tc(String v) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(v,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textPrimary)),
      );

  Widget _tcWide(String v) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: SizedBox(
          width: 160,
          child: Text(v,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textPrimary)),
        ),
      );

  Widget _tcNum(String v) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(v,
            textAlign: TextAlign.right,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600)),
      );
}

// ── Transfer Dialog ───────────────────────────────────────────────────────────

class _PlantWhOption {
  final int id;
  final String name;
  const _PlantWhOption({required this.id, required this.name});
}

class _TransferDialog extends StatefulWidget {
  final int warehouseId;
  final String warehouseName;

  const _TransferDialog({
    required this.warehouseId,
    required this.warehouseName,
  });

  @override
  State<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends State<_TransferDialog> {
  bool _loading = true;
  int _totalBoxes = 0;
  int _totalUnits = 0;
  double _totalLitres = 0.0;

  List<_PlantWhOption> _plantWarehouses = [];
  _PlantWhOption? _selectedPlant;
  final _plantSearchCtrl = TextEditingController();
  String _plantSearch = '';
  bool _dropdownOpen = false;

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _plantSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        ApiService.get(
            UrlApi.collectionWarehouseTransferStats(widget.warehouseId)),
        ApiService.get(UrlApi.plantWarehousesList),
      ]);
      if (!mounted) return;
      final stats = results[0];
      final plants = results[1];
      setState(() {
        _totalBoxes =
            int.tryParse(stats['total_boxes']?.toString() ?? '') ?? 0;
        _totalUnits =
            int.tryParse(stats['total_units']?.toString() ?? '') ?? 0;
        _totalLitres =
            double.tryParse(stats['total_litres']?.toString() ?? '') ?? 0.0;
        _plantWarehouses = (plants['data'] as List? ?? [])
            .map((p) => _PlantWhOption(
                  id: int.tryParse(p['id']?.toString() ?? '') ?? 0,
                  name: p['warehouse_name']?.toString() ?? '',
                ))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<_PlantWhOption> get _filteredPlants {
    if (_plantSearch.isEmpty) return _plantWarehouses;
    return _plantWarehouses
        .where((p) =>
            p.name.toLowerCase().contains(_plantSearch.toLowerCase()))
        .toList();
  }

  Future<void> _submit() async {
    if (_selectedPlant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a plant warehouse')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final body = {
        'collection_warehouse_id': widget.warehouseId,
        'plant_warehouse_id': _selectedPlant!.id,
        'total_boxes': _totalBoxes,
        'total_units': _totalUnits,
        'total_litres': _totalLitres,
      };
      final res = await ApiService.post(
          UrlApi.collectionWarehouseTransfer, body,
          auth: true);
      if (!mounted) return;
      if (res['success'] == true) {
        Navigator.pop(context, true);
      } else {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(res['error']?.toString() ?? 'Transfer failed')));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogTitle('Add Transfer Details'),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _loading
                    ? const Center(
                        child: Padding(
                        padding: EdgeInsets.all(40),
                        child: CircularProgressIndicator(),
                      ))
                    : _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Warehouse label
        RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 13),
            children: [
              const TextSpan(
                  text: 'Warehouse: ',
                  style: TextStyle(color: AppColors.textSecondary)),
              TextSpan(
                text: widget.warehouseName,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // 3 stat cards
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Total Boxes',
                value: '$_totalBoxes',
                color: const Color(0xFF2196F3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Total Units',
                value: '$_totalUnits',
                color: const Color(0xFF4CAF50),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'Total Litres',
                value: _totalLitres.toStringAsFixed(2),
                color: const Color(0xFFF9A825),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        // Plant warehouse searchable dropdown
        const Text('Select Plant Warehouse',
            style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        _buildPlantDropdown(),
        const SizedBox(height: 24),
        // Buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 12),
              ),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Submit',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF757575),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 12),
              ),
              onPressed:
                  _submitting ? null : () => Navigator.pop(context),
              child: const Text('Close',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlantDropdown() {
    return Column(
      children: [
        // Selected value / trigger
        GestureDetector(
          onTap: () => setState(() => _dropdownOpen = !_dropdownOpen),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: _dropdownOpen
                  ? const BorderRadius.vertical(top: Radius.circular(8))
                  : BorderRadius.circular(8),
              border: Border.all(color: AppColors.inputBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedPlant?.name ?? 'Select Plant Warehouse',
                    style: TextStyle(
                        color: _selectedPlant != null
                            ? AppColors.textPrimary
                            : AppColors.textTertiary,
                        fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  _dropdownOpen
                      ? CupertinoIcons.chevron_up
                      : CupertinoIcons.chevron_down,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        // Dropdown list with inline search
        if (_dropdownOpen)
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: Colors.white,
              border: const Border(
                left: BorderSide(color: AppColors.inputBorder),
                right: BorderSide(color: AppColors.inputBorder),
                bottom: BorderSide(color: AppColors.inputBorder),
              ),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(8)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              children: [
                // Inline search
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: TextField(
                    controller: _plantSearchCtrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      hintStyle: const TextStyle(
                          fontSize: 12, color: AppColors.textTertiary),
                      prefixIcon: const Icon(CupertinoIcons.search,
                          size: 14, color: AppColors.textSecondary),
                      contentPadding: const EdgeInsets.symmetric(
                          vertical: 6, horizontal: 8),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(
                              color: AppColors.inputBorder)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(
                              color: AppColors.inputBorder)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(
                              color: AppColors.primary)),
                      isDense: true,
                    ),
                    style: const TextStyle(fontSize: 12),
                    onChanged: (v) => setState(() => _plantSearch = v),
                  ),
                ),
                const Divider(height: 1, color: AppColors.separator),
                // Options list
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _filteredPlants.length,
                    itemBuilder: (_, i) {
                      final opt = _filteredPlants[i];
                      final isSelected = _selectedPlant?.id == opt.id;
                      return InkWell(
                        onTap: () => setState(() {
                          _selectedPlant = opt;
                          _dropdownOpen = false;
                          _plantSearch = '';
                          _plantSearchCtrl.clear();
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          color: isSelected
                              ? AppColors.primary.withOpacity(0.08)
                              : null,
                          child: Text(
                            opt.name,
                            style: TextStyle(
                              fontSize: 13,
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Stat Card ─────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

// ── Shared dialog title builder ───────────────────────────────────────────────

Widget _dialogTitle(String title) {
  return Builder(builder: (context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          const Icon(CupertinoIcons.building_2_fill,
              color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                style: const TextStyle(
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
    );
  });
}
