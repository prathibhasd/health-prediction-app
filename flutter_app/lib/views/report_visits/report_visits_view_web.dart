import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import '../../models/daily_visit_report_model.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/date_nav_bar.dart';
import 'widgets/dcr_status_banner.dart';
import 'widgets/visit_report_card_compact.dart';
import 'collection_detail_view.dart';

/// Web layout: top DateNavBar + 280px left sidebar (DCR banner + list) +
/// expanded right detail area with AnimatedSwitcher.
class ReportVisitsViewWeb extends StatelessWidget {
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

  const ReportVisitsViewWeb({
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
    return Column(
      children: [
        // ── Top bar ─────────────────────────────────────────────────
        Container(
          color: AppColors.appleSurface,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            children: [
              Text(
                'Report Visits',
                style: AppTypography.title2.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 24),
              SizedBox(
                width: 320,
                child: DateNavBar(date: selectedDate, onDateChanged: onDateChanged),
              ),
              const Spacer(),
              // Add button
              GestureDetector(
                onTap: onAddTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.appleBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.plus, color: AppColors.appleSurface, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        'Add Report',
                        style: AppTypography.subheadline.copyWith(
                          color: AppColors.appleSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(height: 1, color: AppColors.appleSecondary),

        // ── Content row ──────────────────────────────────────────────
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left sidebar
              SizedBox(
                width: 280,
                child: Container(
                  color: AppColors.appleBackground,
                  child: Column(
                    children: [
                      DcrStatusBanner(dcr: dcr, onSubmitTap: onSubmitDcr),
                      Container(height: 1, color: AppColors.appleSecondary),
                      // Summary row
                      _SummaryRow(
                        date: selectedDate,
                        totalReports: reports.length,
                        totalUnits: reports.fold(0, (s, r) => s + r.totalUnits),
                      ),
                      Container(height: 1, color: AppColors.appleSecondary),
                      Expanded(
                        child: isLoading
                            ? const Center(child: CupertinoActivityIndicator())
                            : reports.isEmpty
                                ? _SidebarEmpty()
                                : ListView.builder(
                                    itemCount: reports.length,
                                    itemBuilder: (_, i) => VisitReportCardCompact(
                                      report: reports[i],
                                      isSelected: selectedReport?.id == reports[i].id,
                                      onTap: () => onReportTap(reports[i]),
                                    ),
                                  ),
                      ),
                    ],
                  ),
                ),
              ),

              Container(width: 1, color: AppColors.appleSecondary),

              // Right detail panel
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: selectedReport == null
                      ? const _WebPlaceholder(key: ValueKey('web-placeholder'))
                      : SingleChildScrollView(
                          key: ValueKey(selectedReport!.id),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 40, vertical: 24),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 640),
                              child: CollectionDetailView(
                                report: selectedReport!,
                                onEditTap: onEditTap,
                              ),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final DateTime date;
  final int totalReports;
  final int totalUnits;

  const _SummaryRow({
    required this.date,
    required this.totalReports,
    required this.totalUnits,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          _Stat(label: 'Reports', value: '$totalReports'),
          const SizedBox(width: 16),
          _Stat(label: 'Units', value: '$totalUnits'),
          const Spacer(),
          Text(
            DateFormat('d MMM').format(date),
            style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700)),
        Text(label,
            style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary)),
      ],
    );
  }
}

class _SidebarEmpty extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'No reports for this date.',
        style: AppTypography.footnote.copyWith(color: AppColors.appleLabelSecondary),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _WebPlaceholder extends StatelessWidget {
  const _WebPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.appleBlue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(CupertinoIcons.doc_text, size: 32, color: AppColors.appleBlue),
          ),
          const SizedBox(height: 20),
          Text('Select a report to view details',
              style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(
            'Choose a visit from the sidebar.',
            style: AppTypography.subheadline.copyWith(color: AppColors.appleLabelSecondary),
          ),
        ],
      ),
    );
  }
}
