import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../models/entity_model.dart';
import '../../url_api.dart';
import '../../views/entity/entity_list_view.dart';
// ignore_for_file: use_build_context_synchronously

class EntityListPage extends StatefulWidget {
  const EntityListPage({super.key});

  @override
  State<EntityListPage> createState() => _EntityListPageState();
}

class _EntityListPageState extends State<EntityListPage> {
  List<EntityModel> _items     = [];
  bool    _isLoading           = false;
  String? _error;
  int     _total               = 0;
  int     _page                = 1;
  static const int _limit      = 50;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = true}) async {
    if (reset) _page = 1;
    setState(() { _isLoading = true; _error = null; });

    final res = await ApiService.get(
      UrlApi.entities,
      queryParams: {'page': '$_page', 'limit': '$_limit'},
    );
    if (!mounted) return;

    if (res['success'] == true) {
      final rows = (res['data'] as List<dynamic>? ?? [])
          .map((e) => EntityModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _items     = rows;
        _total     = (res['total'] as num?)?.toInt() ?? rows.length;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load entities';
        _isLoading = false;
      });
    }
  }

  void _onAddEntity() async {
    final ok = await context.push<bool>('/registration/entities/add');
    if (ok == true) _load();
  }

  void _onEditEntity(EntityModel entity) async {
    final ok = await context.push<bool>(
      '/registration/entities/edit/${entity.id}',
      extra: entity,
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return EntityListView(
      items:          _items,
      isLoading:      _isLoading,
      error:          _error,
      total:          _total,
      onRefresh:      _load,
      onAddEntity:    _onAddEntity,
      onEditEntity:   _onEditEntity,
    );
  }
}
