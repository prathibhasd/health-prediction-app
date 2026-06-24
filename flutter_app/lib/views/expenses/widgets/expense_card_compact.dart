// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/expense_model.dart';
import 'expense_status_chip.dart';

/// Hover-aware web table row for the expenses data table.
class ExpenseCardCompact extends StatefulWidget {
  final ExpenseModel expense;
  final bool         isSelected;
  final VoidCallback onTap;

  const ExpenseCardCompact({
    super.key,
    required this.expense,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<ExpenseCardCompact> createState() => _ExpenseCardCompactState();
}

class _ExpenseCardCompactState extends State<ExpenseCardCompact> {
  bool _hovered = false;

  static final _currency = NumberFormat.currency(symbol: '₹', decimalDigits: 2, locale: 'en_IN');
  static final _date     = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final e     = widget.expense;
    final color = e.categoryColor;
    final bg    = widget.isSelected
        ? AppColors.primary.withOpacity(0.06)
        : _hovered
            ? AppColors.systemBackground
            : Colors.transparent;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          color: bg,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: [
              // Color dot + category
              Container(
                width:  8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 130,
                child: Text(
                  e.categoryName,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.textPrimary, fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Date
              SizedBox(
                width: 100,
                child: Text(
                  _date.format(e.expenseDate),
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                ),
              ),
              // Description
              Expanded(
                child: Text(
                  e.description ?? '—',
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Amount
              SizedBox(
                width: 90,
                child: Text(
                  _currency.format(e.amount),
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.textPrimary, fontSize: 13,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
              // GST
              SizedBox(
                width: 80,
                child: Text(
                  e.gstRate > 0 ? '${e.gstRate.toInt()}%' : '—',
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.right,
                ),
              ),
              // Total
              SizedBox(
                width: 100,
                child: Text(
                  _currency.format(e.totalAmount),
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize:   13,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
              // Status
              SizedBox(
                width: 90,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ExpenseStatusChip(status: e.status, small: true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
