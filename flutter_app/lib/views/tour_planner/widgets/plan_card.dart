import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/tour_plan_model.dart';
import 'plan_actions_row.dart';
import 'plan_status_chip.dart';
import 'plan_type_badge.dart';

/// Full plan card — used on mobile list and tablet right panel.
/// On mobile: shows chevron (tap to open detail / action sheet).
/// On tablet/web: shows inline action buttons via [showActions].
class PlanCard extends StatelessWidget {
  final TourPlanModel plan;
  final VoidCallback? onTap;
  final OnPlanAction? onAction;
  final bool showActions; // tablet/web mode

  const PlanCard({
    super.key,
    required this.plan,
    this.onTap,
    this.onAction,
    this.showActions = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Colored left-bar type badge
                PlanTypeBadge(type: plan.type),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top row: name + status chip
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                plan.bloodBankName,
                                style: AppTypography.subheadline.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            PlanStatusChip(status: plan.status),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // City
                        Text(
                          plan.city,
                          style: AppTypography.footnote.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Date + actions row
                        Row(
                          children: [
                            Text(
                              DateFormat('EEE, d MMM yyyy').format(plan.date),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textTertiary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (showActions && onAction != null) ...[
                              const Spacer(),
                              PlanActionsRow(plan: plan, onAction: onAction!),
                            ],
                          ],
                        ),
                        // Accept/Reject buttons for pending plans (mobile calendar view)
                        if (!showActions &&
                            onAction != null &&
                            plan.status == TourPlanStatus.pending &&
                            plan.agentRoleId == 8) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _ActionButton(
                                  label: 'Accept',
                                  color: AppColors.success,
                                  icon: CupertinoIcons.checkmark_circle_fill,
                                  onTap: () => onAction!(plan, PlanAction.accept),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ActionButton(
                                  label: 'Reject',
                                  color: AppColors.danger,
                                  icon: CupertinoIcons.xmark_circle_fill,
                                  onTap: () => onAction!(plan, PlanAction.reject),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                // Chevron (mobile only)
                if (!showActions)
                  const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: Icon(CupertinoIcons.chevron_right, size: 14, color: AppColors.textTertiary),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Action button for accept/reject on pending tour plans.
class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.25), width: 0.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
                fontFamily: '.SF Pro Text',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
