import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../models/user_model.dart';
import '../../url_api.dart';
import '../../views/user/user_list_view.dart';

class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  List<UserModel> _users     = [];
  bool            _isLoading = true;
  String?         _error;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.get(UrlApi.users);
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() {
        _users     = (res['data'] as List<dynamic>? ?? [])
            .map((e) => UserModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load users';
        _isLoading = false;
      });
    }
  }

  void _goAdd() async {
    final added = await context.push<bool>('/registration/users/add');
    if (added == true) _loadUsers();
  }

  void _goEdit(UserModel user) async {
    final updated = await context.push<bool>(
      '/registration/users/edit/${user.id}',
      extra: user,
    );
    if (updated == true) _loadUsers();
  }

  @override
  Widget build(BuildContext context) => UserListView(
        users:     _users,
        isLoading: _isLoading,
        error:     _error,
        onRefresh: _loadUsers,
        onAddUser: _goAdd,
        onEdit:    _goEdit,
      );
}
