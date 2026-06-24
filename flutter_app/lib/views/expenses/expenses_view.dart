// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/widgets.dart';
import '../../models/expense_model.dart';
import '../../models/tour_plan_model.dart';
import 'expenses_view_mobile.dart';

/// Dispatches to the correct platform-specific expenses view based on screen width.
class ExpensesView extends StatelessWidget {
  // ── Mobile: full TourPlanModel list with month nav ────────────────
  final List<TourPlanModel> tourPlanModels;
  final DateTime plansMonth;
  final bool plansLoading;
  final VoidCallback onPrevPlansMonth;
  final VoidCallback onNextPlansMonth;
  final ValueChanged<TourPlanModel> onTourPlanModelTap;

  // ── Tablet/web: lightweight selector ─────────────────────────────
  final List<TourPlanRef> tourPlans;
  final int? selectedTourPlanId;
  final String selectedMonth;
  final String? statusFilter;
  final List<ExpenseCategoryModel> categories;
  final List<ExpenseModel> expenses;
  final ExpenseSummary summary;
  final ExpenseModel? selectedExpense;
  final bool isLoading;
  final String? error;

  // Add-form state (drives web dialog + tablet right panel)
  final int? formCategoryId;
  final TextEditingController amountCtrl;
  final double gstRate;
  final DateTime formDate;
  final TextEditingController descriptionCtrl;
  final TextEditingController receiptUrlCtrl;
  final bool isSaving;

  // Callbacks
  final ValueChanged<int?> onTourPlanChanged;
  final ValueChanged<String> onMonthChanged;
  final ValueChanged<String?> onStatusFilterChanged;
  final ValueChanged<ExpenseModel> onExpenseTap;
  final ValueChanged<ExpenseModel?> onExpenseSelected;
  final VoidCallback onAddTap;
  final ValueChanged<ExpenseCategoryModel> onCategoryChanged;
  final ValueChanged<double> onGstRateChanged;
  final ValueChanged<DateTime> onFormDateChanged;
  final VoidCallback onSubmit;
  final VoidCallback onEditExpense;
  final VoidCallback onDeleteExpense;
  final VoidCallback onExportCsv;
  final Future<void> Function() onRefresh;

  // Deadline warning banner
  final bool shouldShowDeadlineWarning;
  final int daysUntilDeadline;
  final String? monthlySubmissionStatus;

  const ExpensesView({
    super.key,
    required this.tourPlanModels,
    required this.plansMonth,
    required this.plansLoading,
    required this.onPrevPlansMonth,
    required this.onNextPlansMonth,
    required this.onTourPlanModelTap,
    required this.tourPlans,
    required this.selectedTourPlanId,
    required this.selectedMonth,
    required this.statusFilter,
    required this.categories,
    required this.expenses,
    required this.summary,
    required this.selectedExpense,
    required this.isLoading,
    required this.error,
    required this.formCategoryId,
    required this.amountCtrl,
    required this.gstRate,
    required this.formDate,
    required this.descriptionCtrl,
    required this.receiptUrlCtrl,
    required this.isSaving,
    required this.onTourPlanChanged,
    required this.onMonthChanged,
    required this.onStatusFilterChanged,
    required this.onExpenseTap,
    required this.onExpenseSelected,
    required this.onAddTap,
    required this.onCategoryChanged,
    required this.onGstRateChanged,
    required this.onFormDateChanged,
    required this.onSubmit,
    required this.onEditExpense,
    required this.onDeleteExpense,
    required this.onExportCsv,
    required this.onRefresh,
    required this.shouldShowDeadlineWarning,
    required this.daysUntilDeadline,
    required this.monthlySubmissionStatus,
  });

  @override
  Widget build(BuildContext context) {
    // All screen sizes use the new tour plan list view.
    // Tablet/web-specific layouts will be added in a later phase.
    return ExpensesViewMobile(
      tourPlanModels: tourPlanModels,
      plansMonth: plansMonth,
      plansLoading: plansLoading,
      onPrevPlansMonth: onPrevPlansMonth,
      onNextPlansMonth: onNextPlansMonth,
      onTourPlanModelTap: onTourPlanModelTap,
      onRefresh: _refreshPlans,
      shouldShowDeadlineWarning: shouldShowDeadlineWarning,
      daysUntilDeadline: daysUntilDeadline,
      monthlySubmissionStatus: monthlySubmissionStatus,
    );
  }

  Future<void> _refreshPlans() async => onRefresh();
}
