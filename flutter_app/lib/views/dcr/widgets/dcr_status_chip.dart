// Phase 7 — DCR Approvals | Manager workflow
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/dcr_model.dart';

class DcrStatusChip extends StatelessWidget {
  final DcrStatus status;
  final bool      small;

  const DcrStatusChip({super.key, required this.status, this.small = false});

  @override
  Widget build(BuildContext context) {
    final color   = status.color;
    final padding = small
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3)
        : const EdgeInsets.symmetric(horizontal: 10, vertical: 5);
    final fontSize = small ? 11.0 : 12.0;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color:        color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(small ? 6 : 8),
        border:       Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        status.label,
        style: AppTypography.caption.copyWith(
          color:      color,
          fontWeight: FontWeight.w600,
          fontSize:   fontSize,
        ),
      ),
    );
  }
}
