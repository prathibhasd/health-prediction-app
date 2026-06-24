// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/expense_model.dart';
import 'widgets/expense_status_chip.dart';

/// Shared detail view used inside the mobile ExpenseDetailsPage and
/// the web/tablet slide-over panel. Stateless — parent supplies callbacks.
class ExpenseDetailView extends StatelessWidget {
  final ExpenseModel expense;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ExpenseDetailView({
    super.key,
    required this.expense,
    required this.onEdit,
    required this.onDelete,
  });

  static final _currency = NumberFormat.currency(symbol: '₹', decimalDigits: 2, locale: 'en_IN');
  static final _date     = DateFormat('d MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    final color = expense.categoryColor;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // ── Hero card ────────────────────────────────────────────────
        Container(
          padding:    const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
              begin:  Alignment.topLeft,
              end:    Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width:  44,
                    height: 44,
                    decoration: BoxDecoration(
                      color:        color.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(CupertinoIcons.creditcard_fill,
                        size: 20, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.categoryName,
                          style: AppTypography.headline.copyWith(
                            color:      AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        ExpenseStatusChip(status: expense.status),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _currency.format(expense.totalAmount),
                style: AppTypography.title1.copyWith(
                  color: AppColors.textPrimary, fontWeight: FontWeight.w800,
                ),
              ),
              if (expense.gstRate > 0)
                Text(
                  'incl. GST ${expense.gstRate.toInt()}% (${_currency.format(expense.gstAmount)})',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary, fontSize: 12,
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // ── Detail rows ──────────────────────────────────────────────
        _Card(children: [
          _DetailRow(
            label: 'Date',
            value: _date.format(expense.expenseDate),
            icon:  CupertinoIcons.calendar,
          ),
          _Separator(),
          _DetailRow(
            label: 'Base Amount',
            value: _currency.format(expense.amount),
            icon:  CupertinoIcons.money_dollar_circle,
          ),
          _Separator(),
          _DetailRow(
            label: 'GST Rate',
            value: '${expense.gstRate.toInt()}%',
            icon:  CupertinoIcons.percent,
          ),
          _Separator(),
          _DetailRow(
            label: 'GST Amount',
            value: _currency.format(expense.gstAmount),
            icon:  CupertinoIcons.arrow_right_circle,
          ),
          _Separator(),
          _DetailRow(
            label: 'Grand Total',
            value: _currency.format(expense.totalAmount),
            icon:  CupertinoIcons.checkmark_circle_fill,
            valueColor: AppColors.primary,
            bold: true,
          ),
        ]),

        if (expense.description != null && expense.description!.isNotEmpty) ...[
          const SizedBox(height: 16),
          _Card(children: [
            _DetailRow(
              label: 'Description',
              value: expense.description!,
              icon:  CupertinoIcons.text_alignleft,
              multiline: true,
            ),
          ]),
        ],

        if (expense.tourPlanName != null && expense.tourPlanName!.isNotEmpty) ...[
          const SizedBox(height: 16),
          _Card(children: [
            _DetailRow(
              label: 'Tour Plan',
              value: expense.tourPlanName!,
              icon:  CupertinoIcons.map_fill,
            ),
          ]),
        ],

        if (expense.receiptUrl != null && expense.receiptUrl!.isNotEmpty) ...[
          const SizedBox(height: 16),
          _Card(children: [
            _DetailRow(
              label: 'Receipt',
              value: expense.receiptUrl!,
              icon:  CupertinoIcons.doc_fill,
            ),
          ]),
        ],

        const SizedBox(height: 24),

        // ── Actions ──────────────────────────────────────────────────
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label:     'Edit',
                icon:      CupertinoIcons.pencil,
                color:     AppColors.primary,
                onPressed: onEdit,
              ),
            ),
            const SizedBox(width: 12),
            if (expense.status == ExpenseStatus.pending)
              Expanded(
                child: _ActionButton(
                  label:     'Delete',
                  icon:      CupertinoIcons.trash,
                  color:     AppColors.danger,
                  onPressed: onDelete,
                  outlined:  true,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ── Private helpers ───────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final List<Widget> children;
  const _Card({required this.children});

  @override
  Widget build(BuildContext context) => Container(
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
        child: Column(children: children),
      );
}

class _Separator extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 52),
        child: Container(height: 0.5, color: AppColors.separator),
      );
}

class _DetailRow extends StatelessWidget {
  final String  label;
  final String  value;
  final IconData icon;
  final Color?  valueColor;
  final bool    bold;
  final bool    multiline;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
    this.bold      = false,
    this.multiline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        crossAxisAlignment: multiline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppColors.textTertiary),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: AppTypography.subheadline.copyWith(
                color:   AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.subheadline.copyWith(
                color:      valueColor ?? AppColors.textPrimary,
                fontSize:   14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
              maxLines:  multiline ? null : 1,
              overflow:  multiline ? null : TextOverflow.ellipsis,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String     label;
  final IconData   icon;
  final Color      color;
  final VoidCallback onPressed;
  final bool       outlined;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: outlined ? const Color(0x00000000) : color,
          borderRadius: BorderRadius.circular(12),
          border: outlined ? Border.all(color: color) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16,
                color: outlined ? color : CupertinoColors.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.subheadline.copyWith(
                color:      outlined ? color : CupertinoColors.white,
                fontWeight: FontWeight.w600,
                fontSize:   15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

