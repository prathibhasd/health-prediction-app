import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../models/reference_models.dart';
import '../../url_api.dart';
import '../../views/city/city_list_view.dart';
// ignore_for_file: use_build_context_synchronously

class CityListPage extends StatefulWidget {
  const CityListPage({super.key});

  @override
  State<CityListPage> createState() => _CityListPageState();
}

class _CityListPageState extends State<CityListPage> {
  List<CityModel> _cities    = [];
  bool    _isLoading         = false;
  String? _error;
  int     _total             = 0;
  int     _page              = 1;
  static const int _limit    = 50;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = true}) async {
    if (reset) _page = 1;
    setState(() { _isLoading = true; _error = null; });

    final res = await ApiService.get(
      UrlApi.cities,
      queryParams: {'page': '$_page', 'limit': '$_limit'},
    );
    if (!mounted) return;

    if (res['success'] == true) {
      final rows = (res['data'] as List<dynamic>? ?? [])
          .map((e) => CityModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _cities    = rows;
        _total     = (res['total'] as num?)?.toInt() ?? rows.length;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load cities';
        _isLoading = false;
      });
    }
  }

  Future<void> _goAdd() async {
    final ok = await context.push<bool>('/master/cities/add');
    if (ok == true) _load();
  }

  Future<void> _goEdit(CityModel city) async {
    final ok = await context.push<bool>(
      '/master/cities/edit/${city.id}',
      extra: city,
    );
    if (ok == true) _load();
  }

  Future<void> _deleteCity(CityModel city) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Delete City'),
        content: Text('Delete "${city.name}"? This cannot be undone.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => context.pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => context.pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final res = await ApiService.delete(UrlApi.cityById(city.id));
    if (!mounted) return;

    if (res['success'] == true) {
      _load();
    } else {
      _showError(res['error']?.toString() ?? 'Failed to delete city');
    }
  }

  void _exportCsv() {
    final header = 'ID,Name,State ID,State Name,Pin Code,Latitude,Longitude\n';
    final rows = _cities.map((c) =>
      '${c.id},"${c.name}",${c.stateId ?? ''},"${c.stateName ?? ''}","${c.pinCode ?? ''}","${c.latitude ?? ''}","${c.longitude ?? ''}"'
    ).join('\n');
    Clipboard.setData(ClipboardData(text: header + rows));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('City data copied to clipboard (CSV format)')),
    );
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            onPressed: () => context.pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CityListView(
      cities:      _cities,
      isLoading:   _isLoading,
      error:       _error,
      total:       _total,
      onRefresh:   _load,
      onAdd:       _goAdd,
      onEdit:      _goEdit,
      onDelete:    _deleteCity,
      onExport:    _exportCsv,
    );
  }
}
