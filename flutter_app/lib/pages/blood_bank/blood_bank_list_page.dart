import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/network/api_service.dart';
import '../../models/blood_bank_onboard_model.dart';
import '../../url_api.dart';
import '../../views/blood_bank/blood_bank_list_view.dart';
// ignore_for_file: use_build_context_synchronously

class BloodBankListPage extends StatefulWidget {
  const BloodBankListPage({super.key});
  @override
  State<BloodBankListPage> createState() => _BloodBankListPageState();
}

class _BloodBankListPageState extends State<BloodBankListPage> {
  List<BloodBankOnboardModel> _items = [];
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
    final res = await ApiService.get(UrlApi.bloodBanks, queryParams: {'page': '$_page', 'limit': '$_limit'});
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = (res['data'] as List<dynamic>? ?? [])
          .map((e) => BloodBankOnboardModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() { _items = rows; _total = (res['total'] as num?)?.toInt() ?? rows.length; _isLoading = false; });
    } else {
      setState(() { _error = res['error']?.toString() ?? 'Failed to load'; _isLoading = false; });
    }
  }

  Future<void> _goAdd() async {
    final ok = await context.push<bool>('/onboard/blood-banks/add');
    if (ok == true) _load();
  }

  Future<void> _goEdit(BloodBankOnboardModel bb) async {
    final ok = await context.push<bool>('/onboard/blood-banks/edit/${bb.id}', extra: bb);
    if (ok == true) _load();
  }

  Future<void> _delete(BloodBankOnboardModel bb) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Delete Blood Bank'),
        content: Text('Delete "${bb.name}"? This cannot be undone.'),
        actions: [
          CupertinoDialogAction(onPressed: () => context.pop(false), child: const Text('Cancel')),
          CupertinoDialogAction(isDestructiveAction: true, onPressed: () => context.pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final res = await ApiService.delete(UrlApi.bloodBank(bb.id));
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
  Widget build(BuildContext context) => BloodBankListView(
    items: _items, isLoading: _isLoading, error: _error,
    total: _total, onRefresh: _load, onAdd: _goAdd,
    onEdit: _goEdit, onDelete: _delete,
  );
}
