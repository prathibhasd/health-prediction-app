import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../models/warehouse_model.dart';
import 'warehouse_list_view_mobile.dart';
import 'warehouse_list_view_web.dart';

class WarehouseListView extends StatelessWidget {
  final List<WarehouseModel>          items;
  final bool                          isLoading;
  final String?                       error;
  final int                           total;
  final VoidCallback                  onRefresh;
  final VoidCallback                  onAdd;
  final ValueChanged<WarehouseModel>  onEdit;
  final ValueChanged<WarehouseModel>  onDelete;

  const WarehouseListView({
    super.key,
    required this.items, required this.isLoading, required this.error,
    required this.total, required this.onRefresh, required this.onAdd,
    required this.onEdit, required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context) || DeviceHelper.isTablet(context)) {
      return WarehouseListViewWeb(items: items, isLoading: isLoading, error: error,
          total: total, onRefresh: onRefresh, onAdd: onAdd, onEdit: onEdit, onDelete: onDelete);
    }
    return WarehouseListViewMobile(items: items, isLoading: isLoading, error: error,
        total: total, onRefresh: onRefresh, onAdd: onAdd, onEdit: onEdit, onDelete: onDelete);
  }
}
