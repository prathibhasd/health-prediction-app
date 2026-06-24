// ExpenseDashboardNotifier — ChangeNotifier that drives ExpenseDashboardScreen.
// Manages loading / loaded / error states, month navigation, and user context.

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../models/expense_month_summary.dart';

// ── State sealed class ────────────────────────────────────────────────────────

sealed class ExpenseDashboardState {
  const ExpenseDashboardState();
}

class ExpenseDashboardLoading extends ExpenseDashboardState {
  const ExpenseDashboardLoading();
}

class ExpenseDashboardLoaded extends ExpenseDashboardState {
  final ExpenseMonthSummary summary;
  const ExpenseDashboardLoaded(this.summary);
}

class ExpenseDashboardError extends ExpenseDashboardState {
  final String message;
  const ExpenseDashboardError(this.message);
}

// ── User context ──────────────────────────────────────────────────────────────

class ExpenseUserContext {
  final String userId;
  final int    roleId;
  final String userName;
  final String designation;
  final int?   companyId;
  final int?   employeeId;

  const ExpenseUserContext({
    required this.userId,
    required this.roleId,
    required this.userName,
    required this.designation,
    this.companyId,
    this.employeeId,
  });
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class ExpenseDashboardNotifier extends ChangeNotifier {
  ExpenseDashboardState _state    = const ExpenseDashboardLoading();
  DateTime              _month   = DateTime(DateTime.now().year, DateTime.now().month);
  ExpenseUserContext?   _user;
  bool                  _disposed = false;

  ExpenseDashboardState  get state => _state;
  DateTime               get month => _month;
  ExpenseUserContext?     get user  => _user;

  String get monthKey => DateFormat('yyyy-MM').format(_month);

  // ── Countdown logic ───────────────────────────────────────────────────────

  /// Days remaining until the 5th (submission deadline).
  /// Returns null if deadline has passed (today > 5th).
  int? get daysUntilDeadline {
    final today = DateTime.now();
    // Only show for the current calendar month
    if (_month.year != today.year || _month.month != today.month) return null;
    final remaining = 5 - today.day;
    return remaining >= 0 ? remaining : null;
  }

  /// True if today > 5th AND we are viewing the current month.
  bool get isMonthLocked {
    final today = DateTime.now();
    return _month.year == today.year &&
           _month.month == today.month &&
           today.day > 5;
  }

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> init() async {
    await _loadUser();
    await load();
  }

  Future<void> _loadUser() async {
    try {
      final prefs   = await SharedPreferences.getInstance();
      final userStr = prefs.getString('pg_user');
      if (userStr == null) return;
      final u = jsonDecode(userStr) as Map<String, dynamic>;
      _user = ExpenseUserContext(
        userId: (u['userId'] ?? u['id'] ?? u['user_id'] ?? '').toString(),
        roleId: int.tryParse(
                  (u['roleId'] ?? u['role_id'] ?? u['role'] ?? 0).toString()) ?? 0,
        userName: (u['userName'] ?? u['name'] ?? u['username'] ?? '').toString(),
        designation: (u['designation'] ?? u['designationName'] ?? '').toString(),
        companyId:  int.tryParse(
                      (u['companyId'] ?? u['company_id'] ?? '').toString()),
        employeeId: int.tryParse(
                      (u['employeeId'] ?? u['employee_id'] ?? '').toString()),
      );
    } catch (_) {
      // Non-fatal — proceed without user context
    }
  }

  // ── Data loading ──────────────────────────────────────────────────────────

  Future<void> load() async {
    _setState(const ExpenseDashboardLoading());
    try {
      final res = await ApiService.getExpenseMonthSummary(monthKey);
      if (!_disposed) {
        if (res['success'] == true) {
          final summary = ExpenseMonthSummary.fromJson(
              res['data'] as Map<String, dynamic>);
          _setState(ExpenseDashboardLoaded(summary));
        } else {
          _setState(ExpenseDashboardError(
              res['error']?.toString() ?? 'Failed to load expenses'));
        }
      }
    } catch (e) {
      if (!_disposed) {
        _setState(const ExpenseDashboardError(
            'Could not load expenses. Pull to refresh.'));
      }
    }
  }

  Future<void> refresh() => load();

  // ── Month navigation ──────────────────────────────────────────────────────

  void previousMonth() {
    _month = DateTime(_month.year, _month.month - 1);
    load();
  }

  void nextMonth() {
    // Don't navigate beyond current month
    final now = DateTime.now();
    final next = DateTime(_month.year, _month.month + 1);
    if (next.isAfter(DateTime(now.year, now.month))) return;
    _month = next;
    load();
  }

  bool get canGoNext {
    final now = DateTime.now();
    return _month.isBefore(DateTime(now.year, now.month));
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _setState(ExpenseDashboardState s) {
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
