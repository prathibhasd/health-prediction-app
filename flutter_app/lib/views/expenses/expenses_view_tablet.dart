// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/expense_model.dart';
import 'add_expense_form.dart';
import 'expense_detail_view.dart';
import 'widgets/expense_card.dart';
import 'widgets/expense_summary_cards.dart';

/// Tablet layout: 40% left list panel, 60% right add/detail panel.
class ExpensesViewTablet extends StatelessWidget {
  final List<TourPlanRef> tourPlans;
  final int? selectedTourPlanId;
  final String selectedMonth;
  final List<ExpenseCategoryModel> categories;
  final List<ExpenseModel> expenses;
  final ExpenseSummary summary;
  final ExpenseModel? selectedExpense;
  final bool isLoading;
  final String? error;

  // Form state (for the right add panel)
  final int? formCategoryId;
  final TextEditingController amountCtrl;
  final double gstRate;
  final DateTime formDate;
  final TextEditingController descriptionCtrl;
  final TextEditingController receiptUrlCtrl;
  final List<PlatformFile> selectedAttachments;
  final String? attachmentError;
  final bool isSaving;

  final ValueChanged<int?> onTourPlanChanged;
  final ValueChanged<String> onMonthChanged;
  final ValueChanged<ExpenseModel> onExpenseTap;
  final VoidCallback onDeselectExpense;
  final ValueChanged<ExpenseCategoryModel> onCategoryChanged;
  final ValueChanged<double> onGstRateChanged;
  final ValueChanged<DateTime> onFormDateChanged;
  final VoidCallback onAddAttachments;
  final ValueChanged<PlatformFile> onRemoveAttachment;
  final VoidCallback onSubmit;
  final VoidCallback onEditExpense;
  final VoidCallback onDeleteExpense;
  final Future<void> Function() onRefresh;

  const ExpensesViewTablet({
    super.key,
    required this.tourPlans,
    required this.selectedTourPlanId,
    required this.selectedMonth,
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
    required this.selectedAttachments,
    required this.attachmentError,
    required this.isSaving,
    required this.onTourPlanChanged,
    required this.onMonthChanged,
    required this.onExpenseTap,
    required this.onDeselectExpense,
    required this.onCategoryChanged,
    required this.onGstRateChanged,
    required this.onFormDateChanged,
    required this.onAddAttachments,
    required this.onRemoveAttachment,
    required this.onSubmit,
    required this.onEditExpense,
    required this.onDeleteExpense,
    required this.onRefresh,
  });

  static final _monthFmt = DateFormat('MMMM yyyy');
  static final _parseFmt = DateFormat('yyyy-MM');

  DateTime get _monthDate => _parseFmt.parse(selectedMonth);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Column(
        children: [
          _TopBar(
            tourPlans: tourPlans,
            selectedId: selectedTourPlanId,
            monthLabel: _monthFmt.format(_monthDate),
            summary: summary,
            isLoading: isLoading,
            onTourPlanChanged: onTourPlanChanged,
            onPrev: () {
              final d = _monthDate;
              onMonthChanged(DateFormat('yyyy-MM').format(DateTime(d.year, d.month - 1)));
            },
            onNext: () {
              final d = _monthDate;
              onMonthChanged(DateFormat('yyyy-MM').format(DateTime(d.year, d.month + 1)));
            },
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left: expense list (40%)
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.40,
                  child: _LeftPanel(
                    expenses: expenses,
                    selected: selectedExpense,
                    isLoading: isLoading,
                    error: error,
                    onTap: onExpenseTap,
                    onRefresh: onRefresh,
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 0.5, color: AppColors.separator),
                // Right: add form or detail (60%)
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: selectedExpense != null
                        ? ExpenseDetailView(
                            key: ValueKey(selectedExpense!.id),
                            expense: selectedExpense!,
                            onEdit: onEditExpense,
                            onDelete: onDeleteExpense,
                          )
                        : _AddPanel(
                            key: const ValueKey('add'),
                            categories: categories,
                            selectedCategory: formCategoryId,
                            amountCtrl: amountCtrl,
                            gstRate: gstRate,
                            formDate: formDate,
                            descriptionCtrl: descriptionCtrl,
                            receiptUrlCtrl: receiptUrlCtrl,
                            selectedAttachments: selectedAttachments,
                            attachmentError: attachmentError,
                            isSaving: isSaving,
                            onCategoryChanged: onCategoryChanged,
                            onGstRateChanged: onGstRateChanged,
                            onDateChanged: onFormDateChanged,
                            onAddAttachments: onAddAttachments,
                            onRemoveAttachment: onRemoveAttachment,
                            onSubmit: onSubmit,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Private widgets ───────────────────────────────────────────────────────────

class _TopBar extends StatelessWidget {
  final List<TourPlanRef> tourPlans;
  final int? selectedId;
  final String monthLabel;
  final ExpenseSummary summary;
  final bool isLoading;
  final ValueChanged<int?> onTourPlanChanged;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _TopBar({
    required this.tourPlans,
    required this.selectedId,
    required this.monthLabel,
    required this.summary,
    required this.isLoading,
    required this.onTourPlanChanged,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.cardBackground,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).maybePop(),
                child: const Icon(CupertinoIcons.chevron_left, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Text('Expenses',
                  style: AppTypography.headline.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  )),
              const Spacer(),
              // Month nav
              GestureDetector(
                onTap: onPrev,
                child: const Icon(CupertinoIcons.chevron_left, size: 15, color: AppColors.primary),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(monthLabel,
                    style: AppTypography.subheadline.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    )),
              ),
              GestureDetector(
                onTap: onNext,
                child: const Icon(CupertinoIcons.chevron_right, size: 15, color: AppColors.primary),
              ),
            ],
          ),
          if (tourPlans.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tourPlans.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final tp = tourPlans[i];
                  final selected = tp.id == selectedId;
                  return GestureDetector(
                    onTap: () => onTourPlanChanged(tp.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : AppColors.systemBackground,
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.separator,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          tp.label,
                          style: AppTypography.caption.copyWith(
                            color: selected ? CupertinoColors.white : AppColors.textPrimary,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 10),
          ExpenseSummaryCards(summary: summary, isLoading: isLoading),
        ],
      ),
    );
  }
}

class _LeftPanel extends StatelessWidget {
  final List<ExpenseModel> expenses;
  final ExpenseModel? selected;
  final bool isLoading;
  final String? error;
  final ValueChanged<ExpenseModel> onTap;
  final Future<void> Function() onRefresh;

  const _LeftPanel({
    required this.expenses,
    required this.selected,
    required this.isLoading,
    required this.error,
    required this.onTap,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null) {
      return Center(
        child: Text(error!, style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
      );
    }
    if (expenses.isEmpty) {
      return const Center(
        child: Text('No expenses.\nUse the form to add one.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 14,
              color: AppColors.textSecondary,
            )),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        itemCount: expenses.length,
        itemBuilder: (_, i) => ExpenseCard(
          expense: expenses[i],
          onTap: () => onTap(expenses[i]),
        ),
      ),
    );
  }
}

class _AddPanel extends StatelessWidget {
  final List<ExpenseCategoryModel> categories;
  final int? selectedCategory;
  final TextEditingController amountCtrl;
  final double gstRate;
  final DateTime formDate;
  final TextEditingController descriptionCtrl;
  final TextEditingController receiptUrlCtrl;
  final List<PlatformFile> selectedAttachments;
  final String? attachmentError;
  final bool isSaving;

  final ValueChanged<ExpenseCategoryModel> onCategoryChanged;
  final ValueChanged<double> onGstRateChanged;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onAddAttachments;
  final ValueChanged<PlatformFile> onRemoveAttachment;
  final VoidCallback onSubmit;

  const _AddPanel({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.amountCtrl,
    required this.gstRate,
    required this.formDate,
    required this.descriptionCtrl,
    required this.receiptUrlCtrl,
    required this.selectedAttachments,
    required this.attachmentError,
    required this.isSaving,
    required this.onCategoryChanged,
    required this.onGstRateChanged,
    required this.onDateChanged,
    required this.onAddAttachments,
    required this.onRemoveAttachment,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        AddExpenseForm(
          categories: categories,
          selectedCategoryId: selectedCategory,
          amountCtrl: amountCtrl,
          gstRate: gstRate,
          expenseDate: formDate,
          descriptionCtrl: descriptionCtrl,
          receiptUrlCtrl: receiptUrlCtrl,
          selectedAttachments: selectedAttachments,
          attachmentError: attachmentError,
          onCategoryChanged: onCategoryChanged,
          onGstRateChanged: onGstRateChanged,
          onDateChanged: onDateChanged,
          onAddAttachments: onAddAttachments,
          onRemoveAttachment: onRemoveAttachment,
          useMobilePicker: false,
        ),
        // Sticky submit button
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              boxShadow: [
                BoxShadow(
                  color: CupertinoColors.systemGrey.withOpacity(0.12),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: GestureDetector(
              onTap: isSaving ? null : onSubmit,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.gradientBlueIndigo,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: isSaving
                      ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                      : Text(
                          'Add Expense',
                          style: AppTypography.headline.copyWith(
                            color: CupertinoColors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
