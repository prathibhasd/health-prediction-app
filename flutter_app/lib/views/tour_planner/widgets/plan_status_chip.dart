import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/tour_plan_model.dart';

/// Apple-style capsule status chip — 10% opacity background, full-opacity text.
class PlanStatusChip extends StatelessWidget {
  final TourPlanStatus status;

  const PlanStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label(status),
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
          letterSpacing: 0.1,
        ),
      ),
    );
  }

  static String _label(TourPlanStatus s) {
    switch (s) {
      case TourPlanStatus.pending:
        return 'Pending';
      case TourPlanStatus.accepted:
        return 'Accepted';
      case TourPlanStatus.rejected:
        return 'Rejected';
      case TourPlanStatus.draft:
        return 'Draft';
      case TourPlanStatus.submitted:
        return 'Submitted';
      case TourPlanStatus.approved:
        return 'Approved';
      case TourPlanStatus.editRequested:
        return 'Edit Requested';
      case TourPlanStatus.cancelled:
        return 'Cancelled';
      case TourPlanStatus.collectionRequested:
        return 'Collection Req.';
    }
  }

  static Color _color(TourPlanStatus s) {
    switch (s) {
      case TourPlanStatus.pending:
        return AppColors.warning;
      case TourPlanStatus.accepted:
        return AppColors.success;
      case TourPlanStatus.rejected:
        return AppColors.danger;
      case TourPlanStatus.draft:
        return AppColors.textSecondary;
      case TourPlanStatus.submitted:
        return AppColors.primary;
      case TourPlanStatus.approved:
        return AppColors.success;
      case TourPlanStatus.editRequested:
        return AppColors.warning;
      case TourPlanStatus.cancelled:
        return AppColors.danger;
      case TourPlanStatus.collectionRequested:
        return AppColors.purple;
    }
  }

  /// Returns the status color — useful for calendar dot markers.
  static Color colorFor(TourPlanStatus s) => _color(s);
}
