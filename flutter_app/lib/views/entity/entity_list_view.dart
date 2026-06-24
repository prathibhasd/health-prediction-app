import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../models/entity_model.dart';
import 'entity_list_view_mobile.dart';
import 'entity_list_view_tablet.dart';
import 'entity_list_view_web.dart';

class EntityListView extends StatelessWidget {
  final List<EntityModel> items;
  final bool    isLoading;
  final String? error;
  final int     total;
  final Future<void> Function({bool reset}) onRefresh;
  final VoidCallback onAddEntity;
  final ValueChanged<EntityModel> onEditEntity;

  const EntityListView({
    super.key,
    required this.items,
    required this.isLoading,
    required this.error,
    required this.total,
    required this.onRefresh,
    required this.onAddEntity,
    required this.onEditEntity,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isMobile(context)) {
      return EntityListViewMobile(
        items:       items,
        isLoading:   isLoading,
        error:       error,
        onRefresh:   onRefresh,
        onAddEntity: onAddEntity,
        onEditEntity: onEditEntity,
      );
    }
    if (DeviceHelper.isTablet(context)) {
      return EntityListViewTablet(
        items:       items,
        isLoading:   isLoading,
        error:       error,
        onRefresh:   onRefresh,
        onAddEntity: onAddEntity,
        onEditEntity: onEditEntity,
      );
    }
    return EntityListViewWeb(
      items:       items,
      isLoading:   isLoading,
      error:       error,
      total:       total,
      onRefresh:   onRefresh,
      onAddEntity: onAddEntity,
      onEditEntity: onEditEntity,
    );
  }
}
