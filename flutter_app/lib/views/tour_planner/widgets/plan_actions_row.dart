import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/tour_plan_model.dart';

typedef OnPlanAction = void Function(TourPlanModel plan, PlanAction action);

/// Icon-button action row for tablet/web plan cards.
/// Shows only actions valid for the plan's current status.
class PlanActionsRow extends StatelessWidget {
  final TourPlanModel plan;
  final OnPlanAction onAction;

  const PlanActionsRow({super.key, required this.plan, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final actions = plan.availableActions;
    if (actions.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: actions
          .map((a) => _ActionIconButton(
                action: a,
                onTap: () => onAction(plan, a),
              ))
          .toList(),
    );
  }
}

class _ActionIconButton extends StatefulWidget {
  final PlanAction action;
  final VoidCallback onTap;
  const _ActionIconButton({required this.action, required this.onTap});

  @override
  State<_ActionIconButton> createState() => _ActionIconButtonState();
}

class _ActionIconButtonState extends State<_ActionIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = _color(widget.action);
    return Tooltip(
      message: _label(widget.action),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(left: 4),
            decoration: BoxDecoration(
              color: _hovered ? color.withOpacity(0.12) : color.withOpacity(0.06),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_icon(widget.action), size: 15, color: color),
          ),
        ),
      ),
    );
  }

  static IconData _icon(PlanAction a) {
    switch (a) {
      case PlanAction.submitMonthly:
        return CupertinoIcons.checkmark_circle;
      case PlanAction.requestEdit:
        return CupertinoIcons.pencil;
      case PlanAction.requestCollection:
        return CupertinoIcons.arrow_right_circle;
      case PlanAction.accept:
        return CupertinoIcons.checkmark_circle_fill;
      case PlanAction.reject:
        return CupertinoIcons.xmark_circle_fill;
      case PlanAction.cancel:
        return CupertinoIcons.xmark_circle;
      case PlanAction.delete:
        return CupertinoIcons.trash;
    }
  }

  static String _label(PlanAction a) {
    switch (a) {
      case PlanAction.submitMonthly:
        return 'Submit';
      case PlanAction.requestEdit:
        return 'Request Edit';
      case PlanAction.requestCollection:
        return 'Request Collection';
      case PlanAction.accept:
        return 'Accept';
      case PlanAction.reject:
        return 'Reject';
      case PlanAction.cancel:
        return 'Cancel';
      case PlanAction.delete:
        return 'Delete';
    }
  }

  static Color _color(PlanAction a) {
    switch (a) {
      case PlanAction.submitMonthly:
        return AppColors.primary;
      case PlanAction.requestEdit:
        return AppColors.warning;
      case PlanAction.requestCollection:
        return AppColors.purple;
      case PlanAction.accept:
        return AppColors.success;
      case PlanAction.reject:
        return AppColors.danger;
      case PlanAction.cancel:
        return AppColors.warning;
      case PlanAction.delete:
        return AppColors.danger;
    }
  }
}
