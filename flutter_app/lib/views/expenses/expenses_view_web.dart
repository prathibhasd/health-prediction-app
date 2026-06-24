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
import 'widgets/expense_card_compact.dart';
import 'widgets/expense_status_chip.dart';
import 'widgets/expense_summary_cards.dart';

/// Web layout: top bar + summary row + data table + slide-over panel + Add dialog.
class ExpensesViewWeb extends StatefulWidget {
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

  // Add dialog form state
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
  final ValueChanged<String?> onStatusFilterChanged;
  final ValueChanged<ExpenseModel?> onExpenseSelected;
  final ValueChanged<ExpenseCategoryModel> onCategoryChanged;
  final ValueChanged<double> onGstRateChanged;
  final ValueChanged<DateTime> onFormDateChanged;
  final VoidCallback onAddAttachments;
  final ValueChanged<PlatformFile> onRemoveAttachment;
  final VoidCallback onSubmit;
  final VoidCallback onEditExpense;
  final VoidCallback onDeleteExpense;
  final VoidCallback onExportCsv;
  final Future<void> Function() onRefresh;

  const ExpensesViewWeb({
    super.key,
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
    required this.selectedAttachments,
    required this.attachmentError,
    required this.isSaving,
    required this.onTourPlanChanged,
    required this.onMonthChanged,
    required this.onStatusFilterChanged,
    required this.onExpenseSelected,
    required this.onCategoryChanged,
    required this.onGstRateChanged,
    required this.onFormDateChanged,
    required this.onAddAttachments,
    required this.onRemoveAttachment,
    required this.onSubmit,
    required this.onEditExpense,
    required this.onDeleteExpense,
    required this.onExportCsv,
    required this.onRefresh,
  });

  @override
  State<ExpensesViewWeb> createState() => _ExpensesViewWebState();
}

class _ExpensesViewWebState extends State<ExpensesViewWeb> {
  bool _showAddDialog = false;

  static final _monthFmt = DateFormat('MMMM yyyy');
  static final _parseFmt = DateFormat('yyyy-MM');

  DateTime get _monthDate => _parseFmt.parse(widget.selectedMonth);

  void _prevMonth() {
    final d = _monthDate;
    widget.onMonthChanged(DateFormat('yyyy-MM').format(DateTime(d.year, d.month - 1)));
  }

  void _nextMonth() {
    final d = _monthDate;
    widget.onMonthChanged(DateFormat('yyyy-MM').format(DateTime(d.year, d.month + 1)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Stack(
        children: [
          Column(
            children: [
              _buildTopBar(),
              // Summary row
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: ExpenseSummaryCards(summary: widget.summary, isLoading: widget.isLoading),
              ),
              // Filter toolbar
              _buildFilterToolbar(),
              // Table
              Expanded(child: _buildTable()),
            ],
          ),
          // Slide-over detail panel
          if (widget.selectedExpense != null)
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 380,
              child: _SlideOverPanel(
                expense: widget.selectedExpense!,
                onClose: () => widget.onExpenseSelected(null),
                onEdit: widget.onEditExpense,
                onDelete: widget.onDeleteExpense,
              ),
            ),
          // Add expense dialog overlay
          if (_showAddDialog)
            _AddExpenseDialog(
              categories: widget.categories,
              selectedCategoryId: widget.formCategoryId,
              amountCtrl: widget.amountCtrl,
              gstRate: widget.gstRate,
              expenseDate: widget.formDate,
              descriptionCtrl: widget.descriptionCtrl,
              receiptUrlCtrl: widget.receiptUrlCtrl,
              selectedAttachments: widget.selectedAttachments,
              attachmentError: widget.attachmentError,
              isSaving: widget.isSaving,
              onCategoryChanged: widget.onCategoryChanged,
              onGstRateChanged: widget.onGstRateChanged,
              onDateChanged: widget.onFormDateChanged,
              onAddAttachments: widget.onAddAttachments,
              onRemoveAttachment: widget.onRemoveAttachment,
              onCancel: () => setState(() => _showAddDialog = false),
              onSubmit: () {
                widget.onSubmit();
                setState(() => _showAddDialog = false);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 58,
      color: AppColors.cardBackground,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: const Icon(CupertinoIcons.chevron_left, size: 17, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Text('Expenses',
              style: AppTypography.headline.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              )),
          // Tour plan selector
          if (widget.tourPlans.isNotEmpty) ...[
            const SizedBox(width: 20),
            _TourPlanDropdown(
              tourPlans: widget.tourPlans,
              selectedId: widget.selectedTourPlanId,
              onChanged: widget.onTourPlanChanged,
            ),
          ],
          const Spacer(),
          // Month nav
          GestureDetector(
              onTap: _prevMonth, child: const Icon(CupertinoIcons.chevron_left, size: 14, color: AppColors.primary)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(_monthFmt.format(_monthDate),
                style: AppTypography.subheadline.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                )),
          ),
          GestureDetector(
              onTap: _nextMonth, child: const Icon(CupertinoIcons.chevron_right, size: 14, color: AppColors.primary)),
          const SizedBox(width: 16),
          // Export CSV
          _ToolbarButton(
            icon: CupertinoIcons.arrow_down_doc,
            label: 'Export CSV',
            onPressed: widget.onExportCsv,
          ),
          const SizedBox(width: 8),
          // Add Expense
          _ToolbarButton(
            icon: CupertinoIcons.plus,
            label: 'Add Expense',
            onPressed: () => setState(() => _showAddDialog = true),
            primary: true,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterToolbar() {
    const statuses = ['All', 'Pending', 'Approved', 'Rejected'];
    return Container(
      color: AppColors.cardBackground,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: Row(
        children: statuses.map((s) {
          final value = s == 'All' ? null : s.toLowerCase();
          final selected = widget.statusFilter == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => widget.onStatusFilterChanged(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.systemBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.separator,
                  ),
                ),
                child: Text(
                  s,
                  style: AppTypography.caption.copyWith(
                    color: selected ? CupertinoColors.white : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTable() {
    if (widget.isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (widget.error != null) {
      return Center(
        child: Text(widget.error!, style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
      );
    }
    if (widget.selectedTourPlanId == null) {
      return const Center(
        child: Text('Select a tour plan to view expenses.',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 14,
              color: AppColors.textSecondary,
            )),
      );
    }
    if (widget.expenses.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.creditcard, size: 48, color: AppColors.textTertiary),
            const SizedBox(height: 16),
            Text('No expenses yet. Add your first expense.',
                style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            _ToolbarButton(
              icon: CupertinoIcons.plus,
              label: 'Add Expense',
              onPressed: () => setState(() => _showAddDialog = true),
              primary: true,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Table header
        Container(
          color: AppColors.cardBackground,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: const [
              SizedBox(width: 18), // dot space
              SizedBox(width: 10),
              SizedBox(width: 130, child: _HeaderCell(label: 'Category')),
              SizedBox(width: 100, child: _HeaderCell(label: 'Date')),
              Expanded(child: _HeaderCell(label: 'Description')),
              SizedBox(width: 90, child: _HeaderCell(label: 'Amount', right: true)),
              SizedBox(width: 80, child: _HeaderCell(label: 'GST', right: true)),
              SizedBox(width: 100, child: _HeaderCell(label: 'Total', right: true)),
              SizedBox(width: 90, child: _HeaderCell(label: 'Status', right: true)),
            ],
          ),
        ),
        Container(height: 0.5, color: AppColors.separator),
        Expanded(
          child: ListView.builder(
            itemCount: widget.expenses.length,
            itemBuilder: (_, i) => ExpenseCardCompact(
              expense: widget.expenses[i],
              isSelected: widget.selectedExpense?.id == widget.expenses[i].id,
              onTap: () => widget.onExpenseSelected(
                widget.selectedExpense?.id == widget.expenses[i].id ? null : widget.expenses[i],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Private widgets ───────────────────────────────────────────────────────────

class _HeaderCell extends StatelessWidget {
  final String label;
  final bool right;
  const _HeaderCell({required this.label, this.right = false});

  @override
  Widget build(BuildContext context) => Text(
        label,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: AppTypography.caption.copyWith(
          color: AppColors.textTertiary,
          fontWeight: FontWeight.w600,
          fontSize: 11,
          letterSpacing: 0.4,
        ),
      );
}

class _ToolbarButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool primary;

  const _ToolbarButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  @override
  State<_ToolbarButton> createState() => _ToolbarButtonState();
}

class _ToolbarButtonState extends State<_ToolbarButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: widget.primary
                ? (_hovered ? AppColors.primary.withOpacity(0.85) : AppColors.primary)
                : (_hovered ? AppColors.systemBackground : AppColors.cardBackground),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: widget.primary ? AppColors.primary : AppColors.separator,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 14, color: widget.primary ? CupertinoColors.white : AppColors.textPrimary),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: AppTypography.caption.copyWith(
                  color: widget.primary ? CupertinoColors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TourPlanDropdown extends StatelessWidget {
  final List<TourPlanRef> tourPlans;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  const _TourPlanDropdown({
    required this.tourPlans,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = selectedId != null ? tourPlans.where((t) => t.id == selectedId).firstOrNull : null;

    return GestureDetector(
      onTap: () => _showMenu(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.systemBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.separator),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selected?.label ?? 'Select Tour Plan',
              style: AppTypography.caption.copyWith(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(CupertinoIcons.chevron_down, size: 11, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 300,
        color: AppColors.cardBackground,
        child: CupertinoPicker(
          itemExtent: 44,
          onSelectedItemChanged: (i) => onChanged(i == 0 ? null : tourPlans[i - 1].id),
          children: [
            const Center(
              child: Text('All Tour Plans',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  )),
            ),
            ...tourPlans.map((tp) => Center(
                  child: Text(tp.label,
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      )),
                )),
          ],
        ),
      ),
    );
  }
}

class _SlideOverPanel extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback onClose;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SlideOverPanel({
    required this.expense,
    required this.onClose,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        boxShadow: [
          BoxShadow(
            color: CupertinoColors.systemGrey.withOpacity(0.15),
            blurRadius: 30,
            offset: const Offset(-4, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('Expense Detail',
                    style: AppTypography.headline.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    )),
                const Spacer(),
                GestureDetector(
                  onTap: onClose,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppColors.systemBackground,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(CupertinoIcons.xmark, size: 13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          Container(height: 0.5, color: AppColors.separator),
          // Status chip row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                ExpenseStatusChip(status: expense.status),
              ],
            ),
          ),
          Expanded(
            child: ExpenseDetailView(
              expense: expense,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddExpenseDialog extends StatelessWidget {
  final List<ExpenseCategoryModel> categories;
  final int? selectedCategoryId;
  final TextEditingController amountCtrl;
  final double gstRate;
  final DateTime expenseDate;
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
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  const _AddExpenseDialog({
    required this.categories,
    required this.selectedCategoryId,
    required this.amountCtrl,
    required this.gstRate,
    required this.expenseDate,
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
    required this.onCancel,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Backdrop
        GestureDetector(
          onTap: onCancel,
          child: Container(color: const Color(0x66000000)),
        ),
        // Dialog card
        Center(
          child: Container(
            width: 480,
            height: MediaQuery.of(context).size.height * 0.85,
            margin: const EdgeInsets.symmetric(vertical: 24),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: CupertinoColors.systemGrey.withOpacity(0.20),
                  blurRadius: 40,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                // Dialog header
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
                  child: Row(
                    children: [
                      Text('Add Expense',
                          style: AppTypography.headline.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          )),
                      const Spacer(),
                      GestureDetector(
                        onTap: onCancel,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.systemBackground,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(CupertinoIcons.xmark, size: 13, color: AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(height: 0.5, color: AppColors.separator),
                Expanded(
                  child: AddExpenseForm(
                    categories: categories,
                    selectedCategoryId: selectedCategoryId,
                    amountCtrl: amountCtrl,
                    gstRate: gstRate,
                    expenseDate: expenseDate,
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
                ),
                // Footer buttons
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.separator, width: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: onCancel,
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.systemBackground,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.separator),
                            ),
                            child: Center(
                              child: Text('Cancel',
                                  style: AppTypography.subheadline.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 15,
                                  )),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: isSaving ? null : onSubmit,
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: isSaving
                                  ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                                  : Text('Add Expense',
                                      style: AppTypography.subheadline.copyWith(
                                        color: CupertinoColors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      )),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
