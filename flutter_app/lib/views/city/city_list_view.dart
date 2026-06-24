import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../models/reference_models.dart';
import 'city_list_view_mobile.dart';
import 'city_list_view_web.dart';

class CityListView extends StatelessWidget {
  final List<CityModel> cities;
  final bool            isLoading;
  final String?         error;
  final int             total;
  final VoidCallback             onRefresh;
  final VoidCallback             onAdd;
  final ValueChanged<CityModel>  onEdit;
  final ValueChanged<CityModel>  onDelete;
  final VoidCallback             onExport;

  const CityListView({
    super.key,
    required this.cities,
    required this.isLoading,
    required this.error,
    required this.total,
    required this.onRefresh,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context) || DeviceHelper.isTablet(context)) {
      return CityListViewWeb(
        cities: cities, isLoading: isLoading, error: error,
        total: total, onRefresh: onRefresh, onAdd: onAdd,
        onEdit: onEdit, onDelete: onDelete, onExport: onExport,
      );
    }
    return CityListViewMobile(
      cities: cities, isLoading: isLoading, error: error,
      total: total, onRefresh: onRefresh, onAdd: onAdd,
      onEdit: onEdit, onDelete: onDelete, onExport: onExport,
    );
  }
}
