// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/expense_model.dart';
import 'expense_status_chip.dart';

/// Mobile expense card — left color bar, category, description, date, amount.
class ExpenseCard extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback onTap;

  const ExpenseCard({super.key, required this.expense, required this.onTap});

  static final _currency = NumberFormat.currency(symbol: '₹', decimalDigits: 2, locale: 'en_IN');
  static final _date     = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final color = expense.categoryColor;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color:        AppColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color:       CupertinoColors.systemGrey.withOpacity(0.10),
              blurRadius:  10,
              offset:      const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Color accent bar
            Container(
              width:  4,
              height: 70,
              decoration: BoxDecoration(
                color:        color,
                borderRadius: const BorderRadius.only(
                  topLeft:    Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Category icon circle
            Container(
              width:  38,
              height: 38,
              decoration: BoxDecoration(
                color:        color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(CupertinoIcons.creditcard, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            // Center: name + description + date
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.categoryName,
                      style: AppTypography.subheadline.copyWith(
                        color:      AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize:   14,
                      ),
                    ),
                    if (expense.description != null && expense.description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        expense.description!,
                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      _date.format(expense.expenseDate),
                      style: AppTypography.caption.copyWith(
                        color:    AppColors.textTertiary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Right: amount + GST badge + status
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _currency.format(expense.totalAmount),
                    style: AppTypography.subheadline.copyWith(
                      color:      AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize:   15,
                    ),
                  ),
                  if (expense.gstRate > 0) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color:        AppColors.appleOrange.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        'GST ${expense.gstRate.toInt()}%',
                        style: AppTypography.caption.copyWith(
                          color:    AppColors.appleOrange,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  ExpenseStatusChip(status: expense.status, small: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
