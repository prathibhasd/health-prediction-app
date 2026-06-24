import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../../url_api.dart';
import '../../views/report_visits/widgets/travel_info_dialog.dart';
import 'update_visit_form_page.dart';
import 'view_visit_collection_page.dart';

/// Shows the assigned tour plans for a selected date in the same card style
/// as the Tour Planner screen. Each card has an "Update Report" button.
class ReportVisitsDayPlansPage extends StatefulWidget {
  final DateTime date;
  final List<TourPlanModel> plans;

  const ReportVisitsDayPlansPage({
    super.key,
    required this.date,
    required this.plans,
  });

  @override
  State<ReportVisitsDayPlansPage> createState() =>
      _ReportVisitsDayPlansPageState();
}

class _ReportVisitsDayPlansPageState extends State<ReportVisitsDayPlansPage> {
  /// True when at least one collection_report row exists for this date.
  /// Used to show/hide the Submit DCR banner.
  bool _hasSavedReport = false;

  /// Plan IDs that have a saved report — used for per-card button state & filtering.
  Set<String> _reportedPlanIds = {};

  /// Full report data rows keyed by tourPlanId for passing to view page.
  Map<String, Map<String, dynamic>> _reportsByPlanId = {};

  /// True while DCR submission is in progress.
  bool _isSubmitting = false;

  bool get _isToday => isSameDay(widget.date, DateTime.now());

  String get _dateStr => DateFormat('yyyy-MM-dd').format(widget.date);

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    final res = await ApiService.get(
      UrlApi.reportVisitsDay,
      queryParams: {'date': _dateStr},
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      final planIds = <String>{};
      final reportMap = <String, Map<String, dynamic>>{};

      for (final r in rows) {
        if (r is Map<String, dynamic>) {
          final pId = r['tourPlanId']?.toString() ??
              r['tour_plan_id']?.toString() ??
              '';
          if (pId.isNotEmpty) {
            planIds.add(pId);
            reportMap[pId] = r;
          }
        }
      }

      setState(() {
        _hasSavedReport = rows.isNotEmpty;
        _reportedPlanIds = planIds;
        _reportsByPlanId = reportMap;
      });
    }
  }

  void _onUpdateTap(TourPlanModel plan) {
    Navigator.of(context)
        .push(CupertinoPageRoute<bool>(
      builder: (_) => UpdateVisitFormPage(
        plan: plan,
        date: widget.date,
        initialData: _reportsByPlanId[plan.id],
      ),
    ))
        .then((_) {
      if (mounted) _loadReports();
    });
  }

  void _onViewTap(TourPlanModel plan) {
    Navigator.of(context).push(CupertinoPageRoute<void>(
      builder: (_) => ViewVisitCollectionPage(
        plan: plan,
        date: widget.date,
        reportData: _reportsByPlanId[plan.id],
        showEditButton: _reportedPlanIds.contains(plan.id),
      ),
    ));
  }

  Future<void> _handleSubmitDcr() async {
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => TravelInfoDialog(
        isSubmitting: _isSubmitting,
        onConfirm: (mode, km, remarks) async {
          // Close the travel dialog first
          Navigator.of(ctx).pop();
          await _processDcrSubmission(mode, km, remarks);
        },
      ),
    );
  }

  Future<void> _processDcrSubmission(
      String travelMode, int? kmTravelled, String? remarks) async {
    setState(() => _isSubmitting = true);

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(widget.date);
      final body = <String, dynamic>{
        'date': dateStr,
        'travelMode': travelMode,
        if (kmTravelled != null) 'kmTravelled': kmTravelled,
        if (remarks != null && remarks.isNotEmpty) 'travelRemarks': remarks,
      };

      final res = await ApiService.post(
        UrlApi.reportVisitsDcrSubmit,
        body,
        auth: true,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (res['success'] == true) {
        // Show success and redirect as requested
        await showCupertinoDialog<void>(
          context: context,
          builder: (ctx) => CupertinoAlertDialog(
            title: const Text('DCR Submitted'),
            content: const Text(
                'Your DCR has been submitted for today and directed to CA & RBE for approval.'),
            actions: [
              CupertinoDialogAction(
                child: const Text('OK'),
                onPressed: () {
                  Navigator.of(ctx).pop(); // Close success dialog
                  context.pop(true); // Go back to calendar screen
                },
              ),
            ],
          ),
        );
      } else {
        final errorMsg = res['error']?.toString() ?? 'Failed to submit DCR';
        _showError(errorMsg);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showError('Connection error: $e');
    }
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEE, d MMM yyyy').format(widget.date);
    final hasSubmitted = _hasSavedReport;

    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(
          bottom: BorderSide(color: AppColors.appleSecondary, width: 1),
        ),
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.chevron_left,
              color: AppColors.primary, size: 20),
        ),
        middle: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Tour Plans',
              style: AppTypography.headline.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              dateLabel,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: widget.plans.isEmpty
            ? _EmptyState(isToday: _isToday)
            : CustomScrollView(
                slivers: [
                  // ── Submit DCR banner (shown once any plan is saved) ────────
                  if (hasSubmitted)
                    SliverToBoxAdapter(
                      child: _SubmitDcrBanner(
                        submittedCount: _reportedPlanIds.length,
                        isSubmitting: _isSubmitting,
                        onTap: _handleSubmitDcr,
                      ),
                    ),

                  // Day header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                      child: Row(
                        children: [
                          Text(
                            _isToday
                                ? 'Today\'s Plans'
                                : 'Plans — ${DateFormat('EEE, d MMM').format(widget.date)}',
                            style: AppTypography.footnote.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${widget.plans.length}',
                              style: const TextStyle(
                                fontFamily: '.SF Pro Text',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Plan cards
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _PlanCard(
                          plan: widget.plans[i],
                          isToday: _isToday,
                          isSubmitted:
                              _reportedPlanIds.contains(widget.plans[i].id),
                          onView: () => _onViewTap(widget.plans[i]),
                          onUpdate: () => _onUpdateTap(widget.plans[i]),
                        ),
                        childCount: widget.plans.length,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ── Plan Card (tour planner style + Update button) ─────────────────────────────

class _PlanCard extends StatelessWidget {
  final TourPlanModel plan;
  final bool isToday;
  final bool isSubmitted;
  final VoidCallback onView;
  final VoidCallback onUpdate;

  const _PlanCard({
    required this.plan,
    required this.isToday,
    required this.isSubmitted,
    required this.onView,
    required this.onUpdate,
  });

  Color get _typeColor {
    switch (plan.type) {
      case TourPlanType.collection:
        return AppColors.success;
      case TourPlanType.sourcing:
        return AppColors.warning;
      case TourPlanType.both:
        return AppColors.danger;
    }
  }

  String get _typeLabel {
    switch (plan.type) {
      case TourPlanType.collection:
        return 'Collection';
      case TourPlanType.sourcing:
        return 'Sourcing';
      case TourPlanType.both:
        return 'Both';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Colored left bar (type indicator — same as tour planner)
              Container(width: 4, color: _typeColor),

              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title + status chip
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              plan.bloodBankName.isNotEmpty
                                  ? plan.bloodBankName
                                  : plan.city,
                              style: AppTypography.subheadline.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(status: plan.status),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Type badge + city
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: _typeColor.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _typeLabel,
                              style: TextStyle(
                                fontFamily: '.SF Pro Text',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _typeColor,
                              ),
                            ),
                          ),
                          if (plan.city.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            const Icon(CupertinoIcons.location,
                                size: 11, color: AppColors.textTertiary),
                            const SizedBox(width: 2),
                            Flexible(
                              child: Text(
                                plan.city,
                                style: const TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Visit time + quantity
                      if (plan.visitTime != null || plan.quantity != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (plan.visitTime != null) ...[
                              const Icon(CupertinoIcons.clock,
                                  size: 11, color: AppColors.textTertiary),
                              const SizedBox(width: 3),
                              Text(
                                plan.visitTime!,
                                style: const TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            if (plan.quantity != null) ...[
                              const Icon(CupertinoIcons.bag,
                                  size: 11, color: AppColors.textTertiary),
                              const SizedBox(width: 3),
                              Text(
                                '${plan.quantity} bags',
                                style: const TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],

                      // Remarks
                      if (plan.remarks != null && plan.remarks!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          plan.remarks!,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      // Pending documents
                      if (plan.pendingDocuments.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: plan.pendingDocuments
                              .map((d) => Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color:
                                          AppColors.primary.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      d.name,
                                      style: const TextStyle(
                                        fontFamily: '.SF Pro Text',
                                        fontSize: 11,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ],

                      const SizedBox(height: 12),

                      // View + Update buttons
                      Row(
                        children: [
                          // View button
                          Expanded(
                            child: GestureDetector(
                              onTap: onView,
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color:
                                          AppColors.primary.withOpacity(0.30)),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(CupertinoIcons.eye,
                                        size: 14, color: AppColors.primary),
                                    SizedBox(width: 5),
                                    Text(
                                      'View',
                                      style: TextStyle(
                                        fontFamily: '.SF Pro Text',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Update button — hidden after report is saved
                          if (!isSubmitted) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: GestureDetector(
                                onTap: onUpdate,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.edit_rounded,
                                          size: 14,
                                          color: AppColors.cardBackground),
                                      const SizedBox(width: 5),
                                      Text(
                                        isToday ? 'Update Report' : 'Update',
                                        style: const TextStyle(
                                          fontFamily: '.SF Pro Text',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.cardBackground,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Submit DCR Banner ──────────────────────────────────────────────────────────

class _SubmitDcrBanner extends StatelessWidget {
  final int submittedCount;
  final bool isSubmitting;
  final VoidCallback onTap;

  const _SubmitDcrBanner({
    required this.submittedCount,
    required this.isSubmitting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F4C81), Color(0xFF1E6FB9)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F4C81).withOpacity(0.30),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: isSubmitting ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  CupertinoIcons.checkmark_seal_fill,
                  color: Color(0xFFFFFFFF),
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Submit DCR',
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                    Text(
                      '$submittedCount ${submittedCount == 1 ? 'visit' : 'visits'} saved — tap to submit your Daily Call Report',
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 12,
                        color: const Color(0xFFFFFFFF).withOpacity(0.80),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              isSubmitting
                  ? const CupertinoActivityIndicator(color: Color(0xFFFFFFFF))
                  : const Icon(
                      CupertinoIcons.chevron_right,
                      color: Color(0xFFFFFFFF),
                      size: 16,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Status Chip ────────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final TourPlanStatus status;
  const _StatusChip({required this.status});

  (String, Color) get _attrs {
    switch (status) {
      case TourPlanStatus.pending:
        return ('Pending', const Color(0xFFFFBF00));
      case TourPlanStatus.submitted:
        return ('Submitted', AppColors.danger);
      case TourPlanStatus.accepted:
      case TourPlanStatus.approved:
        return ('Accepted', AppColors.success);
      case TourPlanStatus.rejected:
        return ('Rejected', AppColors.danger);
      case TourPlanStatus.cancelled:
        return ('Cancelled', AppColors.textSecondary);
      case TourPlanStatus.draft:
        return ('Draft', AppColors.textSecondary);
      case TourPlanStatus.editRequested:
        return ('Edit Req.', AppColors.warning);
      case TourPlanStatus.collectionRequested:
        return ('Col. Req.', AppColors.purple);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = _attrs;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ── Empty State ────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final bool isToday;
  const _EmptyState({required this.isToday});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(CupertinoIcons.map,
                  size: 26, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            Text(
              'No Plans Assigned',
              style:
                  AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              isToday
                  ? 'No tour plans are assigned for today.'
                  : 'No tour plans are assigned for this date.',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
