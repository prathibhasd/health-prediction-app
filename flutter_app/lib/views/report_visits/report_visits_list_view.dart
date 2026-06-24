import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show TextField, InputDecoration, InputBorder, BoxConstraints;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import '../../models/daily_visit_report_model.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/dcr_status_banner.dart';

/// Visits list screen for a selected date.
/// Shows:
///   • DCR status banner
///   • Search bar
///   • Assigned Tour Plans section (with "Update Report" button)
///   • Collection Reports section  (with "View" / "Update" buttons)
///   • Final DCR Submit sticky footer (when eligible)
class ReportVisitsListView extends StatelessWidget {
  final DateTime                       date;
  final List<TourPlanModel>            tourPlans;
  final List<CollectionReportModel>    reports;
  final DailyVisitReportModel?         dcr;
  final bool                           isLoading;
  final String?                        error;
  final String                         search;
  final ValueChanged<String>           onSearchChanged;
  final ValueChanged<TourPlanModel>    onTourPlanUpdateTap;
  final ValueChanged<TourPlanModel>    onTourPlanViewTap;
  final ValueChanged<CollectionReportModel> onViewReport;
  final ValueChanged<CollectionReportModel> onEditReport;
  final VoidCallback                   onAddTap;
  final bool                           canSubmitDcr;
  final bool                           isSubmitting;
  final VoidCallback                   onFinalDcrSubmit;
  final Future<void> Function()        onRefresh;
  /// Blood bank IDs that already have a collection report for this date.
  final Set<String>                    reportedBloodBankIds;

  const ReportVisitsListView({
    super.key,
    required this.date,
    required this.tourPlans,
    required this.reports,
    required this.dcr,
    required this.isLoading,
    required this.error,
    required this.search,
    required this.onSearchChanged,
    required this.onTourPlanUpdateTap,
    required this.onTourPlanViewTap,
    required this.onViewReport,
    required this.onEditReport,
    required this.onAddTap,
    required this.canSubmitDcr,
    required this.isSubmitting,
    required this.onFinalDcrSubmit,
    required this.onRefresh,
    this.reportedBloodBankIds = const {},
  });

  bool get _isToday {
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d     = DateTime(date.year, date.month, date.day);
    return d == today;
  }

  List<TourPlanModel> get _filteredPlans {
    if (search.isEmpty) return tourPlans;
    final q = search.toLowerCase();
    return tourPlans.where((p) =>
        p.bloodBankName.toLowerCase().contains(q) ||
        p.city.toLowerCase().contains(q)).toList();
  }

  List<CollectionReportModel> get _filteredReports {
    if (search.isEmpty) return reports;
    final q = search.toLowerCase();
    return reports.where((r) =>
        r.bloodBankName.toLowerCase().contains(q) ||
        r.city.toLowerCase().contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // ── Scrollable content ──────────────────────────────────────────
        CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: onRefresh),

            // DCR banner
            SliverToBoxAdapter(
              child: DcrStatusBanner(dcr: dcr, onSubmitTap: null),
            ),

            // Search bar
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.appleGray6,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    onChanged: onSearchChanged,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(CupertinoIcons.search,
                          size: 16, color: AppColors.textTertiary),
                      prefixIconConstraints: BoxConstraints(minWidth: 36),
                      hintText: 'Search by blood bank or city…',
                      hintStyle: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 14,
                        color: AppColors.textTertiary,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ),
            ),

            // Note text
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(
                  'Collections / Both types require Transportation Details.',
                  style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary),
                ),
              ),
            ),

            if (isLoading)
              const SliverFillRemaining(
                child: Center(child: CupertinoActivityIndicator()),
              )
            else if (error != null)
              SliverFillRemaining(child: _ErrorState(message: error!))
            else ...[
              // ── Tour Plans ─────────────────────────────────────────────
              if (_filteredPlans.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Assigned Tour Plans',
                  count: _filteredPlans.length,
                  color: AppColors.appleOrange,
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _TourPlanCard(
                      plan:       _filteredPlans[i],
                      isToday:    _isToday,
                      isReported: reportedBloodBankIds
                          .contains(_filteredPlans[i].bloodBankId),
                      onUpdate:   () => onTourPlanUpdateTap(_filteredPlans[i]),
                      onView:     () => onTourPlanViewTap(_filteredPlans[i]),
                    ),
                    childCount: _filteredPlans.length,
                  ),
                ),
              ],

              // ── Collection Reports ─────────────────────────────────────
              _SectionHeader(
                title: 'Collection Reports',
                count: _filteredReports.length,
                color: AppColors.primary,
                trailing: GestureDetector(
                  onTap: onAddTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.add,
                            size: 13, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          'Add',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (_filteredReports.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Text(
                      'No collection reports for this date.',
                      style: AppTypography.subheadline.copyWith(
                          color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _ReportCard(
                      report:   _filteredReports[i],
                      isToday:  _isToday,
                      onView:   () => onViewReport(_filteredReports[i]),
                      onEdit:   _filteredReports[i].isEditable
                          ? () => onEditReport(_filteredReports[i])
                          : null,
                    ),
                    childCount: _filteredReports.length,
                  ),
                ),

              // Empty state: nothing at all
              if (_filteredPlans.isEmpty && _filteredReports.isEmpty)
                SliverFillRemaining(child: _EmptyState(onAddTap: onAddTap)),
            ],

            // Bottom padding so content clears the sticky footer
            SliverToBoxAdapter(
              child: SizedBox(height: canSubmitDcr ? 96 : 32),
            ),
          ],
        ),

        // ── Sticky Final DCR Submit footer ─────────────────────────────
        if (canSubmitDcr)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _FinalDcrFooter(
              isSubmitting: isSubmitting,
              onTap: onFinalDcrSubmit,
            ),
          ),
      ],
    );
  }
}

// ── Section header ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String    title;
  final int       count;
  final Color     color;
  final Widget?   trailing;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: AppTypography.subheadline.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            if (count > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: AppTypography.caption.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            const Spacer(),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

// ── Tour Plan Card ─────────────────────────────────────────────────────────────

class _TourPlanCard extends StatelessWidget {
  final TourPlanModel plan;
  final bool          isToday;
  final bool          isReported;
  final VoidCallback  onUpdate;
  final VoidCallback  onView;

  const _TourPlanCard({
    required this.plan,
    required this.isToday,
    required this.isReported,
    required this.onUpdate,
    required this.onView,
  });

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
      case TourPlanType.both:       return 'Assigned Collections';
      case TourPlanType.collection: return 'Collections';
    }
  }

  String get _statusLabel {
    final s = plan.status.name;
    return s[0].toUpperCase() + s.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _typeColor.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.04),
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
            // Type + status chips
            Row(
              children: [
                _Chip(label: _typeLabel, color: _typeColor),
                const SizedBox(width: 6),
                _Chip(
                    label: _statusLabel,
                    color: AppColors.primary,
                    subtle: true),
              ],
            ),
            const SizedBox(height: 10),

            // Title (blood bank / city)
            Text(
              plan.bloodBankName.isNotEmpty ? plan.bloodBankName : plan.city,
              style: AppTypography.subheadline
                  .copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            // Meta rows
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (plan.city.isNotEmpty)
                  _MetaItem(
                      icon: CupertinoIcons.location, text: plan.city),
                if (plan.visitTime != null)
                  _MetaItem(
                      icon: CupertinoIcons.clock, text: plan.visitTime!),
                if (plan.quantity != null && plan.quantity! > 0)
                  _MetaItem(
                      icon: CupertinoIcons.drop,
                      text: '${plan.quantity} units target'),
              ],
            ),

            if (plan.remarks != null && plan.remarks!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                plan.remarks!,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 12),

            GestureDetector(
              onTap: isReported ? onView : onUpdate,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isReported
                      ? AppColors.primary.withOpacity(0.10)
                      : AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                  border: isReported
                      ? Border.all(color: AppColors.primary.withOpacity(0.30))
                      : null,
                ),
                child: Text(
                  isReported ? 'View Report' : (isToday ? 'Update Report' : 'View / Update'),
                  textAlign: TextAlign.center,
                  style: AppTypography.subheadline.copyWith(
                    color: isReported ? AppColors.primary : AppColors.cardBackground,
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

// ── Collection Report Card ─────────────────────────────────────────────────────

class _ReportCard extends StatelessWidget {
  final CollectionReportModel report;
  final bool                  isToday;
  final VoidCallback          onView;
  final VoidCallback?         onEdit;

  const _ReportCard({
    required this.report,
    required this.isToday,
    required this.onView,
    this.onEdit,
  });

  Color get _statusColor {
    switch (report.status) {
      case CollectionReportStatus.approved:  return AppColors.appleGreen;
      case CollectionReportStatus.submitted: return AppColors.appleBlue;
      case CollectionReportStatus.rejected:  return AppColors.appleRed;
      case CollectionReportStatus.draft:     return AppColors.appleGray;
    }
  }

  String get _typeLabel =>
      report.visitType == 'sourcing' ? 'Sourcing' : 'Collections';

  Color get _typeColor =>
      report.visitType == 'sourcing' ? AppColors.appleOrange : AppColors.appleGreen;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.appleSecondary),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.04),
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
            // Type + status chips
            Row(
              children: [
                _Chip(label: _typeLabel, color: _typeColor),
                const SizedBox(width: 6),
                _Chip(
                    label: report.status.label,
                    color: _statusColor,
                    subtle: true),
              ],
            ),
            const SizedBox(height: 10),

            // Blood bank
            Text(
              report.bloodBankName,
              style: AppTypography.subheadline
                  .copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (report.city.isNotEmpty)
                  _MetaItem(
                      icon: CupertinoIcons.location, text: report.city),
                if (report.collectionTime != null)
                  _MetaItem(
                      icon: CupertinoIcons.clock,
                      text: report.collectionTime!),
                _MetaItem(
                    icon: CupertinoIcons.drop,
                    text: '${report.totalUnits} units'),
              ],
            ),

            if (report.remarks != null && report.remarks!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                report.remarks!,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 12),

            // Action buttons: View + (optional) Update
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    label: 'View',
                    color: AppColors.primary,
                    subtle: true,
                    onTap: onView,
                  ),
                ),
                if (onEdit != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionButton(
                      label: 'Update',
                      color: AppColors.appleGreen,
                      onTap: onEdit!,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Final DCR footer ───────────────────────────────────────────────────────────

class _FinalDcrFooter extends StatelessWidget {
  final bool         isSubmitting;
  final VoidCallback onTap;

  const _FinalDcrFooter({
    required this.isSubmitting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        border: const Border(
            top: BorderSide(color: AppColors.appleSecondary, width: 1)),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: isSubmitting ? null : onTap,
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isSubmitting
                  ? [AppColors.appleGray, AppColors.appleGray2]
                  : [AppColors.appleGreen, const Color(0xFF30D158)],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(
            child: isSubmitting
                ? const CupertinoActivityIndicator(
                    color: AppColors.cardBackground)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.checkmark_seal_fill,
                          color: AppColors.cardBackground, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Submit Final DCR',
                        style: AppTypography.headline.copyWith(
                          color: AppColors.cardBackground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ── Shared small widgets ───────────────────────────────────────────────────────

class _Chip extends StatelessWidget {
  final String label;
  final Color  color;
  final bool   subtle;

  const _Chip({required this.label, required this.color, this.subtle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: subtle ? color.withOpacity(0.10) : color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String   text;

  const _MetaItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTypography.footnote
              .copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String   label;
  final Color    color;
  final bool     subtle;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    this.subtle = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        decoration: BoxDecoration(
          color: subtle ? color.withOpacity(0.10) : color,
          borderRadius: BorderRadius.circular(10),
          border: subtle
              ? Border.all(color: color.withOpacity(0.30))
              : null,
        ),
        child: Center(
          child: Text(
            label,
            style: AppTypography.subheadline.copyWith(
              color: subtle ? color : AppColors.cardBackground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Empty / Error states ───────────────────────────────────────────────────────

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
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(CupertinoIcons.doc_text,
                  size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text('No Visits Yet',
                style: AppTypography.title3
                    .copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'No tour plans or reports for this date.\nTap + to add a collection report.',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: onAddTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Add Report',
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.cardBackground,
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
                style: AppTypography.headline
                    .copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(message,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
