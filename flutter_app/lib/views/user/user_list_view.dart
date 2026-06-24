import 'package:flutter/material.dart';
import '../../core/utils/device_helper.dart';
import '../../models/user_model.dart';
import 'user_list_view_mobile.dart';
import 'user_list_view_tablet.dart';
import 'user_list_view_web.dart';

/// Dispatcher — routes to platform-specific user list layout.
class UserListView extends StatelessWidget {
  final List<UserModel> users;
  final bool            isLoading;
  final String?         error;
  final VoidCallback    onRefresh;
  final VoidCallback    onAddUser;
  final ValueChanged<UserModel> onEdit;

  const UserListView({
    super.key,
    required this.users,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
    required this.onAddUser,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context)) {
      return UserListViewWeb(
        users: users, isLoading: isLoading, error: error,
        onRefresh: onRefresh, onAddUser: onAddUser, onEdit: onEdit,
      );
    }
    if (DeviceHelper.isTablet(context)) {
      return UserListViewTablet(
        users: users, isLoading: isLoading, error: error,
        onRefresh: onRefresh, onAddUser: onAddUser, onEdit: onEdit,
      );
    }
    return UserListViewMobile(
      users: users, isLoading: isLoading, error: error,
      onRefresh: onRefresh, onAddUser: onAddUser, onEdit: onEdit,
    );
  }
}
