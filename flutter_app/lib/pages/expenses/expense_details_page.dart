// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/expense_model.dart';
import '../../url_api.dart';
import '../../views/expenses/expense_detail_view.dart';

/// Mobile full-screen page showing a single expense with edit/delete actions.
/// Receives an [ExpenseModel] via GoRouter extra.
class ExpenseDetailsPage extends StatefulWidget {
  final ExpenseModel expense;

  const ExpenseDetailsPage({super.key, required this.expense});

  @override
  State<ExpenseDetailsPage> createState() => _ExpenseDetailsPageState();
}

class _ExpenseDetailsPageState extends State<ExpenseDetailsPage> {
  late ExpenseModel _expense;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _expense = widget.expense;
  }

  Future<void> _delete() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title:   const Text('Delete Expense'),
        content: const Text(
            'This expense will be permanently deleted. This cannot be undone.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child:     const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    final res = await ApiService.delete(UrlApi.expense(_expense.id));
    if (!mounted) return;
    setState(() => _isDeleting = false);

    if (res['success'] == true) {
      debugPrint('[Phase6] Expense deleted: ${_expense.id}');
      if (context.mounted) context.pop(true);
    } else {
      _showError(res['error']?.toString() ?? 'Failed to delete expense');
    }
  }

  void _navigateToEdit() {
    context.pushNamed(
      'editExpense',
      extra: _expense,
    );
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title:   const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child:     const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(
            bottom: BorderSide(color: AppColors.separator, width: 0.5)),
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.chevron_left,
              color: AppColors.primary, size: 20),
        ),
        middle: Text(
          'Expense Detail',
          style: AppTypography.headline
              .copyWith(fontWeight: FontWeight.w600),
        ),
        trailing: _isDeleting
            ? const CupertinoActivityIndicator()
            : GestureDetector(
                onTap: _navigateToEdit,
                child: Text(
                  'Edit',
                  style: AppTypography.headline.copyWith(
                    color:      AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
      child: SafeArea(
        child: ExpenseDetailView(
          expense:  _expense,
          onEdit:   _navigateToEdit,
          onDelete: _delete,
        ),
      ),
    );
  }
}
