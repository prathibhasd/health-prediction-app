import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../models/collection_report_model.dart';
import '../../models/daily_visit_report_model.dart';
import '../../models/tour_plan_model.dart';
import 'report_visits_view_mobile.dart';
import 'report_visits_view_tablet.dart';
import 'report_visits_view_web.dart';

/// Dispatcher: routes to Mobile / Tablet / Web layout based on screen width.
class ReportVisitsView extends StatelessWidget {
  final DateTime selectedDate;
  final List<CollectionReportModel> reports;
  final List<TourPlanModel> tourPlans;
  final DailyVisitReportModel? dcr;
  final CollectionReportModel? selectedReport;
  final bool isLoading;
  final String? error;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<CollectionReportModel> onReportTap;
  final VoidCallback onAddTap;
  final VoidCallback? onSubmitDcr;
  final VoidCallback? onEditTap;
  final ValueChanged<TourPlanModel> onTourPlanUpdateTap;
  final Future<void> Function() onRefresh;

  const ReportVisitsView({
    super.key,
    required this.selectedDate,
    required this.reports,
    required this.tourPlans,
    required this.dcr,
    required this.selectedReport,
    required this.isLoading,
    required this.error,
    required this.onDateChanged,
    required this.onReportTap,
    required this.onAddTap,
    required this.onSubmitDcr,
    required this.onEditTap,
    required this.onTourPlanUpdateTap,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceHelper.isWeb(context)) {
      return ReportVisitsViewWeb(
        selectedDate:        selectedDate,
        reports:             reports,
        tourPlans:           tourPlans,
        dcr:                 dcr,
        selectedReport:      selectedReport,
        isLoading:           isLoading,
        error:               error,
        onDateChanged:       onDateChanged,
        onReportTap:         onReportTap,
        onAddTap:            onAddTap,
        onSubmitDcr:         onSubmitDcr,
        onEditTap:           onEditTap,
        onTourPlanUpdateTap: onTourPlanUpdateTap,
        onRefresh:           onRefresh,
      );
    }
    if (DeviceHelper.isTablet(context)) {
      return ReportVisitsViewTablet(
        selectedDate:        selectedDate,
        reports:             reports,
        tourPlans:           tourPlans,
        dcr:                 dcr,
        selectedReport:      selectedReport,
        isLoading:           isLoading,
        error:               error,
        onDateChanged:       onDateChanged,
        onReportTap:         onReportTap,
        onAddTap:            onAddTap,
        onSubmitDcr:         onSubmitDcr,
        onEditTap:           onEditTap,
        onTourPlanUpdateTap: onTourPlanUpdateTap,
        onRefresh:           onRefresh,
      );
    }
    return ReportVisitsViewMobile(
      selectedDate:        selectedDate,
      reports:             reports,
      tourPlans:           tourPlans,
      dcr:                 dcr,
      isLoading:           isLoading,
      error:               error,
      onDateChanged:       onDateChanged,
      onReportTap:         onReportTap,
      onAddTap:            onAddTap,
      onSubmitDcr:         onSubmitDcr,
      onTourPlanUpdateTap: onTourPlanUpdateTap,
      onRefresh:           onRefresh,
    );
  }
}
