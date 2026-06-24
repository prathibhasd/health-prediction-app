import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../models/tp_expense_model.dart';
import '../../views/tp_expenses/expense_approvals_view.dart';

class ExpenseApprovalsPage extends StatefulWidget {
  const ExpenseApprovalsPage({super.key});

  @override
  State<ExpenseApprovalsPage> createState() => _ExpenseApprovalsPageState();
}

class _ExpenseApprovalsPageState extends State<ExpenseApprovalsPage> {
  // ── Filter state ─────────────────────────────────────────────────
  String? _statusFilter; // null = all
  String _dateFrom = DateFormat('yyyy-MM-dd').format(DateTime(DateTime.now().year, DateTime.now().month, 1));
  String _dateTo = DateFormat('yyyy-MM-dd').format(DateTime.now());
  String _search = '';

  // ── Data ─────────────────────────────────────────────────────────
  List<TpExpenseModel> _expenses = [];
  int _page = 1;
  int _pageSize = 20;

  bool _hasMore = false;

  // ── Selection ────────────────────────────────────────────────────
  TpExpenseModel? _selected;
  final Set<int> _checkedIds = {};

  // ── Loading ──────────────────────────────────────────────────────
  bool _isLoading = false;
  bool _isLoadMore = false;
  String? _error;

  // ── Action state ─────────────────────────────────────────────────
  bool _isActing = false;

  // ── Role ─────────────────────────────────────────────────────────
  int _roleId = 8;

  @override
  void initState() {
    super.initState();
    _loadRoleAndData();
  }

  Future<void> _loadRoleAndData() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('pg_user');
    int roleId = 8;
    if (userStr != null) {
      final user = jsonDecode(userStr) as Map<String, dynamic>;
      roleId = int.tryParse(
            (user['roleId'] ?? user['role_id'] ?? user['role'] ?? 8).toString(),
          ) ??
          8;
    }
    if (mounted) setState(() => _roleId = roleId);
    await _loadExpenses(reset: true);
  }

  bool get isManager => [1, 2, 6, 18, 19].contains(_roleId);
  bool get isManagerLevel => [1, 6, 18, 19].contains(_roleId);
  bool get isCaLevel => _roleId == 1 || _roleId == 2;

  // ── Data loading ─────────────────────────────────────────────────

  Future<void> _loadExpenses({bool reset = false}) async {
    if (_isLoading) return;

    if (reset) {
      setState(() {
        _page = 1;
        _expenses = [];
      });
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final res = await ApiService.getTpExpenses(
      status: _statusFilter,
      page: _page,
      limit: _pageSize,
      // tourPlanId: ... (if needed)
    );

    if (!mounted) return;

    if (res['success'] == true) {
      final data = res['data'] as Map<String, dynamic>;
      final rows = (data['expenses'] as List<dynamic>? ?? [])
          .map((e) => TpExpenseModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

      setState(() {
        if (reset) {
          _expenses = rows;
        } else {
          _expenses = [..._expenses, ...rows];
        }

        final totalPages = (pagination['pages'] as num?)?.toInt() ?? 1;
        _hasMore = _page < totalPages;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Failed to load expenses';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadMore || !_hasMore) return;
    setState(() {
      _isLoadMore = true;
      _page++;
    });
    await _loadExpenses();
    if (mounted) setState(() => _isLoadMore = false);
  }

  Future<void> _refreshSingle(int id) async {
    final res = await ApiService.getTpExpense(id);
    if (!mounted) return;
    if (res['success'] == true) {
      final updated = TpExpenseModel.fromJson(res['data'] as Map<String, dynamic>);
      setState(() {
        _expenses = _expenses.map((e) => e.id == id ? updated : e).toList();
        if (_selected?.id == id) _selected = updated;
      });
    }
  }

  // ── Actions ──────────────────────────────────────────────────────

  Future<void> _submitReview({
    required int id,
    required String status,
    String? remarks,
    Map<String, dynamic>? lineItemStatuses,
  }) async {
    setState(() => _isActing = true);
    final res = await ApiService.reviewTpExpense(
      id,
      status: status,
      remarks: remarks,
      lineItemStatuses: lineItemStatuses,
    );
    if (!mounted) return;
    setState(() => _isActing = false);
    if (res['success'] == true) {
      await _refreshSingle(id);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to submit review');
    }
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExpenseApprovalsView(
      expenses: _expenses,
      statusFilter: _statusFilter,
      dateFrom: _dateFrom,
      dateTo: _dateTo,
      search: _search,
      selected: _selected,
      checkedIds: _checkedIds,
      isLoading: _isLoading,
      isLoadMore: _isLoadMore,
      isActing: _isActing,
      hasMore: _hasMore,
      error: _error,
      isManager: isManager,
      roleId: _roleId,
      onStatusChanged: (s) {
        setState(() {
          _statusFilter = s;
          _selected = null;
          _checkedIds.clear();
        });
        _loadExpenses(reset: true);
      },
      onSearchChanged: (q) {
        setState(() => _search = q);
        // Implement server-side search if needed, or local
      },
      onSelect: (exp) => setState(() => _selected = exp),
      onClosePanel: () => setState(() => _selected = null),
      onSubmitReview: _submitReview,
      onLoadMore: _loadMore,
      onRefresh: () => _loadExpenses(reset: true),
    );
  }
}
