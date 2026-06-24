// TP Expenses Page — flat expense schema (food/convention/tel_fax/lodging/sundry)
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tp_expense_model.dart';

class TpExpensesPage extends StatefulWidget {
  const TpExpensesPage({super.key});

  @override
  State<TpExpensesPage> createState() => _TpExpensesPageState();
}

class _TpExpensesPageState extends State<TpExpensesPage> {
  int _roleId = 8;
  List<TpExpenseModel> _expenses = [];
  bool _isLoading = false;
  String? _error;
  String? _statusFilter; // null = all
  int _page = 1;
  int _total = 0;
  static const _limit = 20;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _load();
  }

  Future<void> _loadUserRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userStr = prefs.getString('pg_user');
      if (userStr != null) {
        final u = jsonDecode(userStr) as Map<String, dynamic>;
        setState(() {
          _roleId = int.tryParse((u['roleId'] ?? u['role_id'] ?? u['role'] ?? 8).toString()) ?? 8;
        });
      }
    } catch (_) {}
  }

  bool get canReview => [1, 2, 6, 18, 19].contains(_roleId);

  Future<void> _load({bool reset = false}) async {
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
    try {
      final res = await ApiService.getTpExpenses(
        status: _statusFilter,
        page: _page,
        limit: _limit,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>;
        final rows = (data['expenses'] as List<dynamic>? ?? [])
            .map((e) => TpExpenseModel.fromJson(e as Map<String, dynamic>))
            .toList();
        final pag = data['pagination'] as Map<String, dynamic>? ?? {};
        setState(() {
          _expenses = rows;
          _total = (pag['total'] as num?)?.toInt() ?? 0;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Failed to load';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _approve(TpExpenseModel exp) async {
    final res = await ApiService.approveTpExpense(exp.id);
    if (!mounted) return;
    if (res['success'] == true) {
      _load(reset: true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to approve');
    }
  }

  Future<void> _reject(TpExpenseModel exp) async {
    String? remarks;
    await showCupertinoDialog<void>(
      context: context,
      builder: (_) {
        final ctrl = TextEditingController();
        return CupertinoAlertDialog(
          title: const Text('Reject Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: ctrl,
                placeholder: 'Enter rejection remarks',
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () {
                remarks = ctrl.text.trim();
                Navigator.pop(context);
              },
              child: const Text('Reject'),
            ),
          ],
        );
      },
    );
    if (remarks == null || remarks!.isEmpty) return;
    final res = await ApiService.rejectTpExpense(exp.id, remarks!);
    if (!mounted) return;
    if (res['success'] == true) {
      _load(reset: true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to reject');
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
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.primary, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text('T&E Expenses',
            style: AppTypography.headline.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.refresh, size: 20),
            color: AppColors.primary,
            onPressed: () => _load(reset: true),
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            current: _statusFilter,
            onChanged: (s) {
              setState(() => _statusFilter = s);
              _load(reset: true);
            },
          ),
          if (_total > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('$_total expense${_total == 1 ? '' : 's'} found',
                    style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
              ),
            ),
          Expanded(child: _buildList()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => context.pushNamed('addTpExpense').then((_) => _load(reset: true)),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading && _expenses.isEmpty) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: AppTypography.body.copyWith(color: AppColors.danger)),
      );
    }
    if (_expenses.isEmpty) {
      return Center(
        child: Text('No expenses found', style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _expenses.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _ExpenseCard(
          expense: _expenses[i],
          canApprove: canReview,
          onApprove: () => _approve(_expenses[i]),
          onReject: () => _reject(_expenses[i]),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String? current;
  final void Function(String?) onChanged;

  const _FilterBar({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final filters = [null, 'pending', 'approved', 'rejected'];
    final labels = ['All', 'Pending', 'Approved', 'Rejected'];
    return SizedBox(
      height: 50,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = current == filters[i];
          return GestureDetector(
            onTap: () => onChanged(filters[i]),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.appleGray6,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(labels[i],
                  style: AppTypography.footnote.copyWith(
                    color: selected ? Colors.white : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  )),
            ),
          );
        },
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  final TpExpenseModel expense;
  final bool canApprove;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _ExpenseCard({
    required this.expense,
    required this.canApprove,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.00', 'en_IN');
    final statusColor = switch (expense.status) {
      TpExpenseStatus.approved => AppColors.success,
      TpExpenseStatus.rejected => AppColors.danger,
      TpExpenseStatus.pending => AppColors.warning,
      TpExpenseStatus.flagged => AppColors.indigo,
      TpExpenseStatus.partially_approved => AppColors.purple,
      TpExpenseStatus.processed => AppColors.teal,
    };

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        expense.description ?? 'Expense Claim',
                        style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(expense.statusLabel,
                          style: AppTypography.caption
                              .copyWith(color: statusColor, fontWeight: FontWeight.bold, fontSize: 8)),
                    ),
                    const SizedBox(width: 8),
                    _StatusPill(prefix: 'MGR', status: expense.managerStatus),
                    const SizedBox(width: 4),
                    _StatusPill(prefix: 'CA', status: expense.caStatus),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(CupertinoIcons.calendar, size: 13, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(DateFormat('d MMM yyyy').format(expense.expenseDate),
                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
                    if (expense.travelMode != null) ...[
                      const SizedBox(width: 8),
                      Container(
                          width: 3,
                          height: 3,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.separator)),
                      const SizedBox(width: 8),
                      Text(expense.travelMode!,
                          style: AppTypography.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                if (expense.odometerStart != null && expense.odometerEnd != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${expense.odometerStart?.toStringAsFixed(0)} ➔ ${expense.odometerEnd?.toStringAsFixed(0)} KM (${(expense.odometerEnd! - expense.odometerStart!).toStringAsFixed(1)} KM Travelled)',
                    style: AppTypography.caption.copyWith(color: AppColors.textPrimary, fontSize: 10),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (expense.food > 0) _AmtChip('Food', expense.food, fmt),
                    if (expense.fuelAmount != null && expense.fuelAmount! > 0)
                      _AmtChip('Fuel', expense.fuelAmount!, fmt),
                    if (expense.convention > 0) _AmtChip('Conv.', expense.convention, fmt),
                    if (expense.telFax > 0) _AmtChip('T/F', expense.telFax, fmt),
                    if (expense.lodging > 0) _AmtChip('Lodg.', expense.lodging, fmt),
                    if (expense.sundry > 0) _AmtChip('Sun.', expense.sundry, fmt),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total Claim', style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
                        Text('₹${fmt.format(expense.totalPrice)}',
                            style:
                                AppTypography.title3.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ],
                    ),
                    if (expense.odometerStartPhotoUrl != null ||
                        expense.odometerEndPhotoUrl != null ||
                        expense.documents.any((d) => d.attachmentType == 6 || d.attachmentType == 7))
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (expense.odometerStartPhotoUrl != null)
                            _EvidenceThumb(url: expense.odometerStartPhotoUrl!, label: 'Start')
                          else if (expense.documents.any((d) => d.attachmentType == 6))
                            _EvidenceThumb(
                                url: expense.documents.firstWhere((d) => d.attachmentType == 6).attachmentUrl,
                                label: 'Odo'),
                          const SizedBox(width: 4),
                          if (expense.odometerEndPhotoUrl != null)
                            _EvidenceThumb(url: expense.odometerEndPhotoUrl!, label: 'End')
                          else if (expense.documents.where((d) => d.attachmentType == 6).length > 1)
                            _EvidenceThumb(
                                url: expense.documents.where((d) => d.attachmentType == 6).elementAt(1).attachmentUrl,
                                label: 'End'),
                          if (expense.travelTicketUrl != null) ...[
                            const SizedBox(width: 4),
                            _EvidenceThumb(url: expense.travelTicketUrl!, label: 'Ticket'),
                          ] else if (expense.documents.any((d) => d.attachmentType == 7)) ...[
                            const SizedBox(width: 4),
                            _EvidenceThumb(
                                url: expense.documents.firstWhere((d) => d.attachmentType == 7).attachmentUrl,
                                label: 'Ticket'),
                          ],
                          if (expense.lodging > 0 && expense.lodgingAttachmentUrl != null) ...[
                            const SizedBox(width: 4),
                            _EvidenceThumb(url: expense.lodgingAttachmentUrl!, label: 'Receipt'),
                          ],
                        ],
                      ),
                  ],
                ),
                if (expense.isPending && canApprove) ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          color: AppColors.danger.withOpacity(0.1),
                          onPressed: onReject,
                          child: Text('Reject',
                              style: TextStyle(color: AppColors.danger, fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CupertinoButton(
                          padding: EdgeInsets.zero,
                          color: AppColors.success,
                          onPressed: onApprove,
                          child: const Text('Approve',
                              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
                if (expense.isRejected && expense.rejectionRemarks != null) ...[
                  const SizedBox(height: 8),
                  Text('Remark: ${expense.rejectionRemarks}',
                      style: AppTypography.caption.copyWith(color: AppColors.danger, fontStyle: FontStyle.italic)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String prefix;
  final String? status;
  const _StatusPill({required this.prefix, required this.status});
  @override
  Widget build(BuildContext context) {
    final color = switch (status?.toLowerCase()) {
      'approved' => AppColors.success,
      'rejected' => AppColors.danger,
      'flagged' => AppColors.indigo,
      'partially_approved' => AppColors.purple,
      _ => AppColors.warning,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text('$prefix: ${status?.toUpperCase() ?? "PENDING"}',
          style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: color)),
    );
  }
}

class _AmtChip extends StatelessWidget {
  final String label;
  final double amount;
  final NumberFormat fmt;
  const _AmtChip(this.label, this.amount, this.fmt);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: AppColors.appleGray6, borderRadius: BorderRadius.circular(4)),
      child: Text('$label: ₹${fmt.format(amount)}', style: TextStyle(fontSize: 9, color: AppColors.textSecondary)),
    );
  }
}

class _EvidenceThumb extends StatelessWidget {
  final String url;
  final String label;
  const _EvidenceThumb({required this.url, required this.label});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration:
              BoxDecoration(borderRadius: BorderRadius.circular(4), border: Border.all(color: AppColors.separator)),
          clipBehavior: Clip.hardEdge,
          child: Image.network(ApiService.fullUrl(url), fit: BoxFit.cover),
        ),
        Text(label, style: const TextStyle(fontSize: 7, color: AppColors.textSecondary)),
      ],
    );
  }
}
