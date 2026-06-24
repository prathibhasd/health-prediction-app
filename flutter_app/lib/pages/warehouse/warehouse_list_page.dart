import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/network/api_service.dart';
import '../../models/warehouse_model.dart';
import '../../url_api.dart';
import '../../views/warehouse/warehouse_list_view.dart';
// ignore_for_file: use_build_context_synchronously

class WarehouseListPage extends StatefulWidget {
  const WarehouseListPage({super.key});
  @override
  State<WarehouseListPage> createState() => _WarehouseListPageState();
}

class _WarehouseListPageState extends State<WarehouseListPage> {
  List<WarehouseModel> _items = [];
  bool    _isLoading = false;
  String? _error;
  int     _total     = 0;
  int     _page      = 1;
  static const int _limit = 50;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load({bool reset = true}) async {
    if (reset) _page = 1;
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.get(UrlApi.warehouses, queryParams: {'page': '$_page', 'limit': '$_limit'});
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = (res['data'] as List<dynamic>? ?? [])
          .map((e) => WarehouseModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() { _items = rows; _total = (res['total'] as num?)?.toInt() ?? rows.length; _isLoading = false; });
    } else {
      setState(() { _error = res['error']?.toString() ?? 'Failed to load'; _isLoading = false; });
    }
  }

  Future<void> _goAdd() async {
    final ok = await context.push<bool>('/onboard/warehouses/add');
    if (ok == true) _load();
  }

  Future<void> _goEdit(WarehouseModel wh) async {
    final ok = await context.push<bool>('/onboard/warehouses/edit/${wh.id}', extra: wh);
    if (ok == true) _load();
  }

  Future<void> _delete(WarehouseModel wh) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Delete Warehouse'),
        content: Text('Delete "${wh.name}"? This cannot be undone.'),
        actions: [
          CupertinoDialogAction(onPressed: () => context.pop(false), child: const Text('Cancel')),
          CupertinoDialogAction(isDestructiveAction: true, onPressed: () => context.pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final res = await ApiService.delete(UrlApi.warehouse(wh.id));
    if (!mounted) return;
    if (res['success'] == true) { _load(); } else { _showError(res['error']?.toString() ?? 'Delete failed'); }
  }

  void _showError(String msg) => showCupertinoDialog<void>(
    context: context,
    builder: (_) => CupertinoAlertDialog(
      title: const Text('Error'),
      content: Text(msg),
      actions: [CupertinoDialogAction(onPressed: () => context.pop(), child: const Text('OK'))],
    ),
  );

  @override
  Widget build(BuildContext context) => WarehouseListView(
    items: _items, isLoading: _isLoading, error: _error,
    total: _total, onRefresh: _load, onAdd: _goAdd,
    onEdit: _goEdit, onDelete: _delete,
  );
}
