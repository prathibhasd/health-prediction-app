// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/expense_model.dart';

/// Live GST calculation preview card shown below the amount/rate fields.
class GstPreviewCard extends StatelessWidget {
  final double amount;
  final double gstRate;

  const GstPreviewCard({super.key, required this.amount, required this.gstRate});

  static final _currency = NumberFormat.currency(symbol: '₹', decimalDigits: 2, locale: 'en_IN');

  @override
  Widget build(BuildContext context) {
    final gst   = ExpenseModel.computeGst(amount, gstRate);
    final total = ExpenseModel.computeTotal(amount, gstRate);

    return Container(
      padding:    const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          _Row(label: 'Base amount', value: _currency.format(amount),
              color: AppColors.textSecondary),
          const SizedBox(height: 6),
          _Row(
            label: 'GST (${gstRate.toInt()}%)',
            value: _currency.format(gst),
            color: AppColors.appleOrange,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Container(height: 0.5, color: AppColors.separator),
          ),
          _Row(
            label: 'Total payable',
            value: _currency.format(total),
            color: AppColors.primary,
            bold:  true,
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color  color;
  final bool   bold;

  const _Row({
    required this.label,
    required this.value,
    required this.color,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.subheadline.copyWith(
            color:    color,
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: AppTypography.subheadline.copyWith(
            color:      color,
            fontSize:   13,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
