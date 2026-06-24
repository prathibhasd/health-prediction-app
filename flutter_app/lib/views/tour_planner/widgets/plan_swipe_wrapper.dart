import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/tour_plan_model.dart';
import 'plan_actions_row.dart';

/// iOS-style swipe-to-action wrapper for mobile plan cards.
/// Swipe LEFT  → Cancel (orange) + Delete (red) when applicable.
/// Swipe RIGHT → Submit (blue) when status = draft.
/// Role-gating: actions shown based on plan.availableActions.
class PlanSwipeWrapper extends StatelessWidget {
  final TourPlanModel plan;
  final OnPlanAction onAction;
  final Widget child;

  const PlanSwipeWrapper({
    super.key,
    required this.plan,
    required this.onAction,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final actions = plan.availableActions;

    return Slidable(
      key: ValueKey(plan.id),
      // Swipe right → Submit (draft only)
      startActionPane: actions.contains(PlanAction.submitMonthly)
          ? ActionPane(
              motion: const DrawerMotion(),
              extentRatio: 0.25,
              children: [
                _SwipeAction(
                  label: 'Submit',
                  color: AppColors.primary,
                  icon: Icons.check_circle_outline_rounded,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    onAction(plan, PlanAction.submitMonthly);
                  },
                ),
              ],
            )
          : null,
      // Swipe left → Cancel / Delete
      endActionPane: _hasEndActions(actions)
          ? ActionPane(
              motion: const DrawerMotion(),
              extentRatio: _endExtent(actions),
              children: [
                if (actions.contains(PlanAction.cancel))
                  _SwipeAction(
                    label: 'Cancel',
                    color: AppColors.warning,
                    icon: Icons.cancel_outlined,
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      onAction(plan, PlanAction.cancel);
                    },
                  ),
                if (actions.contains(PlanAction.delete))
                  _SwipeAction(
                    label: 'Delete',
                    color: AppColors.danger,
                    icon: Icons.delete_outline_rounded,
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      onAction(plan, PlanAction.delete);
                    },
                  ),
              ],
            )
          : null,
      child: child,
    );
  }

  bool _hasEndActions(List<PlanAction> a) =>
      a.contains(PlanAction.cancel) || a.contains(PlanAction.delete);

  double _endExtent(List<PlanAction> a) {
    int count = 0;
    if (a.contains(PlanAction.cancel)) count++;
    if (a.contains(PlanAction.delete)) count++;
    return count * 0.22;
  }
}

class _SwipeAction extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _SwipeAction({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CustomSlidableAction(
      onPressed: (_) => onTap(),
      backgroundColor: color,
      foregroundColor: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: Colors.white),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
