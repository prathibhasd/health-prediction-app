// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/expense_model.dart';

/// Horizontal row of four summary stat cards (Total | GST | Grand Total | Count).
class ExpenseSummaryCards extends StatelessWidget {
  final ExpenseSummary summary;
  final bool           isLoading;
  final bool           scrollable; // true on mobile (horizontal scroll)

  const ExpenseSummaryCards({
    super.key,
    required this.summary,
    this.isLoading = false,
    this.scrollable = false,
  });

  static final _currency = NumberFormat.currency(symbol: '₹', decimalDigits: 2, locale: 'en_IN');

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryCard(
        label:     'Total Expenses',
        value:     _currency.format(summary.totalAmount),
        icon:      CupertinoIcons.creditcard_fill,
        color:     AppColors.primary,
        isLoading: isLoading,
      ),
      _SummaryCard(
        label:     'Total GST',
        value:     _currency.format(summary.totalGst),
        icon:      CupertinoIcons.percent,
        color:     AppColors.appleOrange,
        isLoading: isLoading,
      ),
      _SummaryCard(
        label:     'Grand Total',
        value:     _currency.format(summary.grandTotal),
        icon:      CupertinoIcons.chart_bar_fill,
        color:     AppColors.success,
        isLoading: isLoading,
      ),
      _SummaryCard(
        label:     'Items',
        value:     '${summary.count}',
        icon:      CupertinoIcons.list_bullet,
        color:     AppColors.appleGray,
        isLoading: isLoading,
      ),
    ];

    if (scrollable) {
      return SizedBox(
        height: 82,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: cards.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) => SizedBox(width: 160, child: cards[i]),
        ),
      );
    }

    return Row(
      children: cards
          .map((c) => Expanded(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: c,
              )))
          .toList(),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String    label;
  final String    value;
  final IconData  icon;
  final Color     color;
  final bool      isLoading;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:        AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color:      CupertinoColors.systemGrey.withOpacity(0.08),
            blurRadius: 10,
            offset:     const Offset(0, 2),
          ),
        ],
      ),
      child: isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : Row(
              children: [
                Container(
                  width:  34,
                  height: 34,
                  decoration: BoxDecoration(
                    color:        color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        value,
                        style: AppTypography.subheadline.copyWith(
                          color:      AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize:   14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        label,
                        style: AppTypography.caption.copyWith(
                          color:   AppColors.textSecondary,
                          fontSize: 11,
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
