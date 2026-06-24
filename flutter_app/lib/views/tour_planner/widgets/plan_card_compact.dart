import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/tour_plan_model.dart';
import 'plan_status_chip.dart';
import 'plan_type_badge.dart';

/// Single-line compact card — used in the web right sidebar.
class PlanCardCompact extends StatefulWidget {
  final TourPlanModel plan;
  final VoidCallback? onTap;

  const PlanCardCompact({super.key, required this.plan, this.onTap});

  @override
  State<PlanCardCompact> createState() => _PlanCardCompactState();
}

class _PlanCardCompactState extends State<PlanCardCompact> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _hovered
                ? AppColors.primary.withOpacity(0.04)
                : AppColors.cardBackground,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 6,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              PlanTypeDot(type: widget.plan.type, size: 7),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.plan.bloodBankName,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                widget.plan.city,
                style: AppTypography.caption.copyWith(
                    color: AppColors.textTertiary, fontSize: 11),
              ),
              const SizedBox(width: 8),
              PlanStatusChip(status: widget.plan.status),
            ],
          ),
        ),
      ),
    );
  }
}
