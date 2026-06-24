import 'package:flutter/material.dart';
import '../../core/utils/device_helper.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/plan_actions_row.dart';
import 'tour_planner_view_mobile.dart';
import 'tour_planner_view_tablet.dart';
import 'tour_planner_view_web.dart';

/// Dispatcher: routes to the correct platform view based on screen width.
class TourPlannerView extends StatelessWidget {
  final List<TourPlanModel> plans;
  final List<TourPlanModel> allPlans;
  final List<TourPlanModel> dayPlans;
  final TourPlanFilterType filter;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final TourPlanModel? selectedPlan;
  final bool isLoading;
  final String? error;
  final bool isRbe;

  final ValueChanged<TourPlanFilterType> onFilterChanged;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final ValueChanged<TourPlanModel?> onPlanSelected;
  final OnPlanAction onAction;
  final VoidCallback onRefresh;

  const TourPlannerView({
    super.key,
    required this.plans,
    required this.allPlans,
    required this.dayPlans,
    required this.filter,
    required this.focusedDay,
    required this.selectedDay,
    required this.selectedPlan,
    required this.isLoading,
    required this.error,
    required this.isRbe,
    required this.onFilterChanged,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onPlanSelected,
    required this.onAction,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context)) {
      return TourPlannerViewWeb(
        plans: plans,
        allPlans: allPlans,
        dayPlans: dayPlans,
        filter: filter,
        focusedDay: focusedDay,
        selectedDay: selectedDay,
        selectedPlan: selectedPlan,
        isLoading: isLoading,
        error: error,
        isRbe: isRbe,
        onFilterChanged: onFilterChanged,
        onDaySelected: onDaySelected,
        onPageChanged: onPageChanged,
        onPlanSelected: onPlanSelected,
        onAction: onAction,
        onRefresh: onRefresh,
      );
    }
    if (DeviceHelper.isTablet(context)) {
      return TourPlannerViewTablet(
        plans: plans,
        allPlans: allPlans,
        dayPlans: dayPlans,
        filter: filter,
        focusedDay: focusedDay,
        selectedDay: selectedDay,
        selectedPlan: selectedPlan,
        isLoading: isLoading,
        error: error,
        isRbe: isRbe,
        onFilterChanged: onFilterChanged,
        onDaySelected: onDaySelected,
        onPageChanged: onPageChanged,
        onPlanSelected: onPlanSelected,
        onAction: onAction,
        onRefresh: onRefresh,
      );
    }
    return TourPlannerViewMobile(
      plans: plans,
      allPlans: allPlans,
      dayPlans: dayPlans,
      filter: filter,
      focusedDay: focusedDay,
      selectedDay: selectedDay,
      isLoading: isLoading,
      error: error,
      isRbe: isRbe,
      onFilterChanged: onFilterChanged,
      onDaySelected: onDaySelected,
      onPageChanged: onPageChanged,
      onAction: onAction,
      onRefresh: onRefresh,
    );
  }
}
