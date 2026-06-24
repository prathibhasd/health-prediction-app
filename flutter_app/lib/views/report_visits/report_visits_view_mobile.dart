import 'package:flutter/cupertino.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import '../../models/daily_visit_report_model.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/date_nav_bar.dart';
import 'widgets/dcr_status_banner.dart';
import 'widgets/visit_report_card.dart';

/// Mobile layout for Report Visits:
///   DateNavBar → DcrStatusBanner → Tour Plans section → VisitReportCards.
class ReportVisitsViewMobile extends StatelessWidget {
  final DateTime selectedDate;
  final List<CollectionReportModel> reports;
  final List<TourPlanModel> tourPlans;
  final DailyVisitReportModel? dcr;
  final bool isLoading;
  final String? error;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<CollectionReportModel> onReportTap;
  final VoidCallback onAddTap;
  final VoidCallback? onSubmitDcr;
  final ValueChanged<TourPlanModel> onTourPlanUpdateTap;
  final Future<void> Function() onRefresh;

  const ReportVisitsViewMobile({
    super.key,
    required this.selectedDate,
    required this.reports,
    required this.tourPlans,
    required this.dcr,
    required this.isLoading,
    required this.error,
    required this.onDateChanged,
    required this.onReportTap,
    required this.onAddTap,
    required this.onSubmitDcr,
    required this.onTourPlanUpdateTap,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        DateNavBar(date: selectedDate, onDateChanged: onDateChanged),
        Container(height: 1, color: AppColors.appleSecondary),
        Expanded(
          child: CustomScrollView(
            slivers: [
              CupertinoSliverRefreshControl(onRefresh: onRefresh),
              SliverToBoxAdapter(
                child: DcrStatusBanner(dcr: dcr, onSubmitTap: onSubmitDcr),
              ),
              // ── Assigned Tour Plans section ────────────────────────────
              if (tourPlans.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                    child: Text(
                      'Assigned Tour Plans',
                      style: AppTypography.subheadline.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.appleLabelSecondary,
                      ),
                    ),
                  ),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _TourPlanCard(
                      plan:     tourPlans[i],
                      onUpdate: () => onTourPlanUpdateTap(tourPlans[i]),
                    ),
                    childCount: tourPlans.length,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                    child: Text(
                      'Collection Reports',
                      style: AppTypography.subheadline.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.appleLabelSecondary,
                      ),
                    ),
                  ),
                ),
              ],
              // ── Collection Reports ─────────────────────────────────────
              if (isLoading)
                const SliverFillRemaining(
                  child: Center(child: CupertinoActivityIndicator()),
                )
              else if (error != null)
                SliverFillRemaining(child: _ErrorState(message: error!))
              else if (reports.isEmpty && tourPlans.isEmpty)
                SliverFillRemaining(child: _EmptyState(onAddTap: onAddTap))
              else if (reports.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Text('No collection reports yet for this date.',
                        style: TextStyle(color: AppColors.appleLabelSecondary)),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => VisitReportCard(
                      report: reports[i],
                      onTap: () => onReportTap(reports[i]),
                    ),
                    childCount: reports.length,
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Tour Plan Card ─────────────────────────────────────────────────────────────

class _TourPlanCard extends StatelessWidget {
  final TourPlanModel plan;
  final VoidCallback onUpdate;

  const _TourPlanCard({required this.plan, required this.onUpdate});

  Color get _typeColor {
    switch (plan.type) {
      case TourPlanType.sourcing:   return AppColors.appleOrange;
      case TourPlanType.both:       return AppColors.appleRed;
      case TourPlanType.collection: return AppColors.appleGreen;
    }
  }

  String get _typeLabel {
    switch (plan.type) {
      case TourPlanType.sourcing:   return 'Sourcing';
      case TourPlanType.both:       return 'Collection + Sourcing';
      case TourPlanType.collection: return 'Collection';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.appleSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _typeColor.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.appleLabelPrimary.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: type chip + status
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _typeColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _typeLabel,
                    style: AppTypography.caption.copyWith(
                      color: _typeColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.appleBlue.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    plan.status.name[0].toUpperCase() + plan.status.name.substring(1),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.appleBlue,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Blood bank / city
            Row(
              children: [
                const Icon(CupertinoIcons.building_2_fill,
                    size: 13, color: AppColors.appleLabelSecondary),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    plan.bloodBankName.isNotEmpty ? plan.bloodBankName : plan.city,
                    style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (plan.city.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(CupertinoIcons.location,
                      size: 12, color: AppColors.appleLabelSecondary),
                  const SizedBox(width: 5),
                  Text(plan.city,
                      style: AppTypography.footnote
                          .copyWith(color: AppColors.appleLabelSecondary)),
                ],
              ),
            ],
            if (plan.visitTime != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(CupertinoIcons.clock,
                      size: 12, color: AppColors.appleLabelSecondary),
                  const SizedBox(width: 5),
                  Text(plan.visitTime!,
                      style: AppTypography.footnote
                          .copyWith(color: AppColors.appleLabelSecondary)),
                ],
              ),
            ],
            if (plan.quantity != null && plan.quantity! > 0) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(CupertinoIcons.drop,
                      size: 12, color: AppColors.appleLabelSecondary),
                  const SizedBox(width: 5),
                  Text('${plan.quantity} units target',
                      style: AppTypography.footnote
                          .copyWith(color: AppColors.appleLabelSecondary)),
                ],
              ),
            ],
            if (plan.remarks != null && plan.remarks!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                plan.remarks!,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.appleLabelSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            // Update button
            GestureDetector(
              onTap: onUpdate,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.appleBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Update Report',
                  textAlign: TextAlign.center,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.appleSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAddTap;
  const _EmptyState({required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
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
            Text('No Reports Yet',
                style: AppTypography.title3.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Tap + to add a collection report\nfor this visit.',
              style: AppTypography.subheadline.copyWith(color: AppColors.appleLabelSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: onAddTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.appleBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Add Report',
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.appleSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle,
                size: 40, color: AppColors.appleRed),
            const SizedBox(height: 16),
            Text('Something went wrong',
                style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(message,
                style: AppTypography.footnote.copyWith(color: AppColors.appleLabelSecondary),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
