import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../url_api.dart';

// ── Model ──────────────────────────────────────────────────────────────────────

class _PlantWhRow {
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

  const _PlantWhRow({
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

  factory _PlantWhRow.fromJson(Map<String, dynamic> j) => _PlantWhRow(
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

// ── Page ───────────────────────────────────────────────────────────────────────

class PlantWarehousesPage extends StatefulWidget {
  const PlantWarehousesPage({super.key});

  @override
  State<PlantWarehousesPage> createState() => _PlantWarehousesPageState();
}

class _PlantWarehousesPageState extends State<PlantWarehousesPage> {
  List<_PlantWhRow> _allRows = [];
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
      final res = await ApiService.get(UrlApi.plantWarehousesList);
      if (!mounted) return;
      if (res['success'] == true) {
        final list = (res['data'] as List? ?? []);
        setState(() {
          _allRows = list
              .map((j) => _PlantWhRow.fromJson(j as Map<String, dynamic>))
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

  // ── Sorted & filtered ──────────────────────────────────────────────────────

  List<_PlantWhRow> get _filtered =>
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

  List<_PlantWhRow> get _paginated {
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

  void _openView(_PlantWhRow row) {
    showDialog(
      context: context,
      builder: (ctx) => _TransferDetailsDialog(
        warehouseId: row.id,
        warehouseName: row.warehouseName,
        onDataChanged: _loadList,
      ),
    );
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
            'Plant Warehouses',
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
          'Transferred Plant Warehouses',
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
                      .map((n) =>
                          DropdownMenuItem(value: n, child: Text('$n')))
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
            TextButton(onPressed: _loadList, child: const Text('Retry')),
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

  TableRow _dataRow(_PlantWhRow row, int index) {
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
        // Action: View only
        Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: SizedBox(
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

// ── Transfer Details Dialog ────────────────────────────────────────────────────

class _TransferDetailsDialog extends StatefulWidget {
  final int warehouseId;
  final String warehouseName;
  final VoidCallback onDataChanged;

  const _TransferDetailsDialog({
    required this.warehouseId,
    required this.warehouseName,
    required this.onDataChanged,
  });

  @override
  State<_TransferDetailsDialog> createState() =>
      _TransferDetailsDialogState();
}

class _TransferDetailsDialogState extends State<_TransferDetailsDialog> {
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
          UrlApi.plantWarehouseTransferDetails(widget.warehouseId));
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

  void _confirmDelete(Map<String, dynamic> row) async {
    final transferId =
        int.tryParse(row['transfer_id']?.toString() ?? '') ?? 0;
    final collectionWarehouse =
        row['collection_warehouse']?.toString() ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Transfer',
            style:
                TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        content: Text(
          'Are you sure you want to delete this transfer from $collectionWarehouse?',
          style: const TextStyle(
              fontSize: 14, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _deleteTransfer(transferId, row);
    }
  }

  Future<void> _deleteTransfer(
      int transferId, Map<String, dynamic> row) async {
    try {
      final res = await ApiService.delete(
          UrlApi.plantWarehouseDeleteTransfer(transferId));
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() => _rows.remove(row));
        widget.onDataChanged();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Transfer deleted successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                res['error']?.toString() ?? 'Delete failed')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  static const _headers = [
    'COLLECTION WAREHOUSE',
    'BOXES',
    'UNITS',
    'LITRES',
    'TRANSFER DATE',
    'ACTION',
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 700,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dialogTitle('Transfer Details'),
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
                    style:
                        const TextStyle(color: AppColors.danger)),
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
        // Header row
        TableRow(
          decoration:
              const BoxDecoration(color: AppColors.tableHeader),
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
                            color: AppColors.textSecondary,
                            fontSize: 13)),
                  ),
                ),
              ),
            ),
            // Empty cells for remaining 5 columns
            ...List.generate(
                5, (_) => const TableCell(child: SizedBox.shrink())),
          ])
        else
          ..._rows.asMap().entries.map((e) {
            final row = e.value;
            final bg =
                e.key.isEven ? Colors.white : AppColors.tableHeader;
            return TableRow(
              decoration: BoxDecoration(color: bg),
              children: [
                _tcWide(
                    row['collection_warehouse']?.toString() ?? '-'),
                _tcNum(row['boxes']?.toString() ?? '0'),
                _tcNum(row['units']?.toString() ?? '0'),
                _tcNum(row['litres']?.toString() ?? '0'),
                _tc(row['transfer_date']?.toString() ?? '-'),
                // Delete action
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.danger, size: 20),
                    onPressed: () => _confirmDelete(row),
                    tooltip: 'Delete transfer',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ),
              ],
            );
          }),
      ],
    );
  }

  Widget _tc(String v) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(v,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textPrimary)),
      );

  Widget _tcWide(String v) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: SizedBox(
          width: 160,
          child: Text(v,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textPrimary)),
        ),
      );

  Widget _tcNum(String v) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(v,
            textAlign: TextAlign.right,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600)),
      );
}

// ── Shared dialog title builder ───────────────────────────────────────────────

Widget _dialogTitle(String title) {
  return Builder(builder: (context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(16)),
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
