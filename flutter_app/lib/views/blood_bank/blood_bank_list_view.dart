import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../models/blood_bank_onboard_model.dart';
import 'blood_bank_list_view_mobile.dart';
import 'blood_bank_list_view_web.dart';

class BloodBankListView extends StatelessWidget {
  final List<BloodBankOnboardModel>          items;
  final bool                                 isLoading;
  final String?                              error;
  final int                                  total;
  final VoidCallback                         onRefresh;
  final VoidCallback                         onAdd;
  final ValueChanged<BloodBankOnboardModel>  onEdit;
  final ValueChanged<BloodBankOnboardModel>  onDelete;

  const BloodBankListView({
    super.key,
    required this.items, required this.isLoading, required this.error,
    required this.total, required this.onRefresh, required this.onAdd,
    required this.onEdit, required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context) || DeviceHelper.isTablet(context)) {
      return BloodBankListViewWeb(items: items, isLoading: isLoading, error: error,
          total: total, onRefresh: onRefresh, onAdd: onAdd, onEdit: onEdit, onDelete: onDelete);
    }
    return BloodBankListViewMobile(items: items, isLoading: isLoading, error: error,
        total: total, onRefresh: onRefresh, onAdd: onAdd, onEdit: onEdit, onDelete: onDelete);
  }
}
