import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/tour_plan_model.dart';

/// Vertical left-bar colored badge for plan cards.
class PlanTypeBadge extends StatelessWidget {
  final TourPlanType type;

  const PlanTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      decoration: BoxDecoration(
        color: _color(type),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(4),
          bottomLeft: Radius.circular(4),
        ),
      ),
    );
  }

  static Color _color(TourPlanType t) =>
      t == TourPlanType.sourcing ? AppColors.warning : AppColors.primary;

  static Color colorFor(TourPlanType t) => _color(t);
}

/// Small colored dot — used in calendar markers and compact cards.
class PlanTypeDot extends StatelessWidget {
  final TourPlanType type;
  final double size;

  const PlanTypeDot({super.key, required this.type, this.size = 6});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: PlanTypeBadge.colorFor(type),
        shape: BoxShape.circle,
      ),
    );
  }
}
