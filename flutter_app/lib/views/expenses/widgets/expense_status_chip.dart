// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/expense_model.dart';

/// Capsule status badge matching the DCR status chip pattern from Phase 4.
class ExpenseStatusChip extends StatelessWidget {
  final ExpenseStatus status;
  final bool small;

  const ExpenseStatusChip({super.key, required this.status, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color  = status.color;
    final fs     = small ? 11.0 : 12.0;
    final px     = small ? 7.0  : 9.0;
    final py     = small ? 2.0  : 4.0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: px, vertical: py),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: AppTypography.caption.copyWith(
          fontSize:   fs,
          color:      color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
