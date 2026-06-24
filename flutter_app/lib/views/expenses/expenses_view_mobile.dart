// Phase 6 — Expenses mobile view: tour plan card list with month navigation.
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../tour_planner/widgets/plan_card.dart';

/// Mobile layout: month nav + tour plan card list (same PlanCard as Tour Planner).
/// Tap a card → TourPlanExpensesPage.
class ExpensesViewMobile extends StatelessWidget {
  final List<TourPlanModel> tourPlanModels;
  final DateTime plansMonth;
  final bool plansLoading;
  final VoidCallback onPrevPlansMonth;
  final VoidCallback onNextPlansMonth;
  final ValueChanged<TourPlanModel> onTourPlanModelTap;
  final Future<void> Function() onRefresh;

  // Deadline warning
  final bool shouldShowDeadlineWarning;
  final int daysUntilDeadline;
  final String? monthlySubmissionStatus;

  const ExpensesViewMobile({
    super.key,
    required this.tourPlanModels,
    required this.plansMonth,
    required this.plansLoading,
    required this.onPrevPlansMonth,
    required this.onNextPlansMonth,
    required this.onTourPlanModelTap,
    required this.onRefresh,
    required this.shouldShowDeadlineWarning,
    required this.daysUntilDeadline,
    required this.monthlySubmissionStatus,
  });

  static final _monthFmt = DateFormat('MMMM yyyy');

  bool get _canGoNext => plansMonth.isBefore(DateTime(DateTime.now().year, DateTime.now().month));

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(bottom: BorderSide(color: AppColors.separator, width: 0.5)),
        middle: Text(
          'Expenses',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: onRefresh),

            // ── Month navigation ─────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: onPrevPlansMonth,
                      child: const Icon(CupertinoIcons.chevron_left, size: 20, color: AppColors.primary),
                    ),
                    Text(
                      _monthFmt.format(plansMonth),
                      style: AppTypography.headline.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    GestureDetector(
                      onTap: _canGoNext ? onNextPlansMonth : null,
                      child: Icon(CupertinoIcons.chevron_right,
                          size: 20, color: _canGoNext ? AppColors.primary : AppColors.textTertiary),
                    ),
                  ],
                ),
              ),
            ),

            // ── Deadline Warning Banner ──────────────────────────────
            if (shouldShowDeadlineWarning)
              SliverToBoxAdapter(
                child: _DeadlineWarningBanner(
                  daysUntilDeadline: daysUntilDeadline,
                  submissionStatus: monthlySubmissionStatus,
                ),
              ),

            // ── Body ─────────────────────────────────────────────────
            if (plansLoading)
              const SliverFillRemaining(
                child: Center(child: CupertinoActivityIndicator()),
              )
            else if (tourPlanModels.isEmpty)
              const SliverFillRemaining(child: _EmptyState())
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => PlanCard(
                      plan: tourPlanModels[i],
                      onTap: () => onTourPlanModelTap(tourPlanModels[i]),
                    ),
                    childCount: tourPlanModels.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(CupertinoIcons.map, size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text('No tour plans this month', style: AppTypography.title3.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Tour plans for this month will appear here.',
              style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Deadline warning banner shown after 5th of the month.
/// Displays countdown days until end of month with submission status.
class _DeadlineWarningBanner extends StatelessWidget {
  final int daysUntilDeadline;
  final String? submissionStatus;

  const _DeadlineWarningBanner({
    required this.daysUntilDeadline,
    required this.submissionStatus,
  });

  @override
  Widget build(BuildContext context) {
    final isDangerous = daysUntilDeadline <= 5;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Container(
        decoration: BoxDecoration(
          color: isDangerous ? AppColors.danger.withOpacity(0.1) : AppColors.warning.withOpacity(0.1),
          border: Border.all(
            color: isDangerous ? AppColors.danger : AppColors.warning,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              isDangerous ? CupertinoIcons.exclamationmark_circle_fill : CupertinoIcons.info_circle_fill,
              color: isDangerous ? AppColors.danger : AppColors.warning,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Submission Deadline Reminder',
                    style: AppTypography.subheadline.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isDangerous ? AppColors.danger : AppColors.warning,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Submit your expenses in the next $daysUntilDeadline day${daysUntilDeadline != 1 ? 's' : ''}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (submissionStatus != null && submissionStatus != 'submitted') ...[
                    const SizedBox(height: 2),
                    Text(
                      'Status: $submissionStatus',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
