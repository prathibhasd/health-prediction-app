import 'package:flutter/material.dart';
import '../../core/utils/device_helper.dart';
import '../../models/visit_model.dart';
import 'manage_visits_view_mobile.dart';
import 'manage_visits_view_tablet.dart';
import 'manage_visits_view_web.dart';

/// Dispatcher: routes to the correct platform view based on screen width.
class ManageVisitsView extends StatelessWidget {
  final List<VisitModel> visits;
  final List<VisitModel> allVisits;
  final List<VisitModel> dayVisits;
  final VisitFilterType filter;
  final String searchQuery;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final VisitModel? selectedVisit;
  final bool isLoading;
  final String? error;

  final ValueChanged<VisitFilterType> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final ValueChanged<VisitModel?> onVisitSelected;
  final VoidCallback onRefresh;

  const ManageVisitsView({
    super.key,
    required this.visits,
    required this.allVisits,
    required this.dayVisits,
    required this.filter,
    required this.searchQuery,
    required this.focusedDay,
    required this.selectedDay,
    required this.selectedVisit,
    required this.isLoading,
    required this.error,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onVisitSelected,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context)) {
      return ManageVisitsViewWeb(
        visits: visits,
        allVisits: allVisits,
        dayVisits: dayVisits,
        filter: filter,
        searchQuery: searchQuery,
        focusedDay: focusedDay,
        selectedDay: selectedDay,
        selectedVisit: selectedVisit,
        isLoading: isLoading,
        error: error,
        onFilterChanged: onFilterChanged,
        onSearchChanged: onSearchChanged,
        onDaySelected: onDaySelected,
        onPageChanged: onPageChanged,
        onVisitSelected: onVisitSelected,
        onRefresh: onRefresh,
      );
    }
    if (DeviceHelper.isTablet(context)) {
      return ManageVisitsViewTablet(
        visits: visits,
        allVisits: allVisits,
        dayVisits: dayVisits,
        filter: filter,
        searchQuery: searchQuery,
        focusedDay: focusedDay,
        selectedDay: selectedDay,
        selectedVisit: selectedVisit,
        isLoading: isLoading,
        error: error,
        onFilterChanged: onFilterChanged,
        onSearchChanged: onSearchChanged,
        onDaySelected: onDaySelected,
        onPageChanged: onPageChanged,
        onVisitSelected: onVisitSelected,
        onRefresh: onRefresh,
      );
    }
    return ManageVisitsViewMobile(
      visits: visits,
      allVisits: allVisits,
      dayVisits: dayVisits,
      filter: filter,
      searchQuery: searchQuery,
      focusedDay: focusedDay,
      selectedDay: selectedDay,
      isLoading: isLoading,
      error: error,
      onFilterChanged: onFilterChanged,
      onSearchChanged: onSearchChanged,
      onDaySelected: onDaySelected,
      onPageChanged: onPageChanged,
      onRefresh: onRefresh,
    );
  }
}
