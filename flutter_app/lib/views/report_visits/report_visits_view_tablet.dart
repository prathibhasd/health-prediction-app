import 'package:flutter/cupertino.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import '../../models/daily_visit_report_model.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/date_nav_bar.dart';
import 'widgets/dcr_status_banner.dart';
import 'widgets/visit_report_card_compact.dart';
import '../report_visits/collection_detail_view.dart';

/// Tablet layout: 300px left list pane + expanded right detail pane.
/// Right pane uses AnimatedSwitcher for smooth report-selection transitions.
class ReportVisitsViewTablet extends StatelessWidget {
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

  const ReportVisitsViewTablet({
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
    return Row(
      children: [
        // ── Left pane ──────────────────────────────────────────────
        SizedBox(
          width: 300,
          child: Container(
            color: AppColors.appleBackground,
            child: Column(
              children: [
                DateNavBar(date: selectedDate, onDateChanged: onDateChanged),
                Container(height: 1, color: AppColors.appleSecondary),
                DcrStatusBanner(dcr: dcr, onSubmitTap: onSubmitDcr),
                Expanded(
                  child: isLoading
                      ? const Center(child: CupertinoActivityIndicator())
                      : reports.isEmpty
                          ? _EmptyPane(onAddTap: onAddTap)
                          : CustomScrollView(
                              slivers: [
                                CupertinoSliverRefreshControl(onRefresh: onRefresh),
                                SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (_, i) => VisitReportCardCompact(
                                      report: reports[i],
                                      isSelected: selectedReport?.id == reports[i].id,
                                      onTap: () => onReportTap(reports[i]),
                                    ),
                                    childCount: reports.length,
                                  ),
                                ),
                              ],
                            ),
                ),
              ],
            ),
          ),
        ),

        // ── Divider ───────────────────────────────────────────────
        Container(width: 1, color: AppColors.appleSecondary),

        // ── Right pane ────────────────────────────────────────────
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: selectedReport == null
                ? _RightPlaceholder(key: const ValueKey('placeholder'))
                : CollectionDetailView(
                    key: ValueKey(selectedReport!.id),
                    report: selectedReport!,
                    onEditTap: onEditTap,
                  ),
          ),
        ),
      ],
    );
  }
}

class _EmptyPane extends StatelessWidget {
  final VoidCallback onAddTap;
  const _EmptyPane({required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.doc_text, size: 32, color: AppColors.appleGray2),
            const SizedBox(height: 12),
            Text('No reports for this date.',
                style: AppTypography.footnote.copyWith(color: AppColors.appleLabelSecondary),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onAddTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.appleBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('Add Report',
                    style: AppTypography.footnote.copyWith(
                        color: AppColors.appleSurface, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RightPlaceholder extends StatelessWidget {
  const _RightPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.appleBlue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(CupertinoIcons.doc_text, size: 28, color: AppColors.appleBlue),
          ),
          const SizedBox(height: 16),
          Text('Select a report',
              style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('Choose a visit report from the list.',
              style: AppTypography.subheadline.copyWith(color: AppColors.appleLabelSecondary)),
        ],
      ),
    );
  }
}
