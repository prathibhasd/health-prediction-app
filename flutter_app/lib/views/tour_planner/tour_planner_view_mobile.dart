import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/calendar_widget.dart';
import 'widgets/plan_actions_row.dart';
import 'widgets/plan_card.dart';
import 'widgets/plan_swipe_wrapper.dart';

/// Mobile tour planner — List tab + Calendar tab, FAB with add options.
class TourPlannerViewMobile extends StatefulWidget {
  final List<TourPlanModel> plans;
  final List<TourPlanModel> allPlans;
  final List<TourPlanModel> dayPlans;
  final TourPlanFilterType filter;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final bool isLoading;
  final String? error;
  final bool isRbe;

  final ValueChanged<TourPlanFilterType> onFilterChanged;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final OnPlanAction onAction;
  final VoidCallback onRefresh;

  const TourPlannerViewMobile({
    super.key,
    required this.plans,
    required this.allPlans,
    required this.dayPlans,
    required this.filter,
    required this.focusedDay,
    required this.selectedDay,
    required this.isLoading,
    required this.error,
    required this.isRbe,
    required this.onFilterChanged,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onAction,
    required this.onRefresh,
  });

  @override
  State<TourPlannerViewMobile> createState() => _TourPlannerViewMobileState();
}

class _TourPlannerViewMobileState extends State<TourPlannerViewMobile> {
  bool _fabOpen = false;
  String? _selectedAgentType; // 'collection' or 'sourcing'

  void _showActionSheet(TourPlanModel plan) {
    final actions = plan.availableActions;
    if (actions.isEmpty) return;

    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: Text(plan.bloodBankName),
        message: Text('${plan.city} · ${_actionLabel(plan.status)}'),
        actions: actions.map((a) {
          return CupertinoActionSheetAction(
            isDestructiveAction: a == PlanAction.delete,
            onPressed: () {
              Navigator.pop(context);
              widget.onAction(plan, a);
            },
            child: Text(_planActionLabel(a)),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  String _actionLabel(TourPlanStatus s) {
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
        return 'Collection Requested';
    }
  }

  String _planActionLabel(PlanAction a) {
    switch (a) {
      case PlanAction.submitMonthly:
        return 'Submit Monthly Plan';
      case PlanAction.requestEdit:
        return 'Request Edit';
      case PlanAction.requestCollection:
        return 'Request Collection';
      case PlanAction.accept:
        return 'Accept Plan';
      case PlanAction.reject:
        return 'Reject Plan';
      case PlanAction.cancel:
        return 'Cancel Plan';
      case PlanAction.delete:
        return 'Delete Plan';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.systemBackground,
        appBar: AppBar(
          backgroundColor: AppColors.cardBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: GestureDetector(
            onTap: () => context.pop(),
            child: const Icon(Icons.chevron_left_rounded, color: AppColors.primary, size: 28),
          ),
          title: Text(
            'Tour Plan',
            style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          bottom: const TabBar(
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            indicatorWeight: 2,
            labelStyle: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            tabs: [
              Tab(text: 'List'),
              Tab(text: 'Calendar'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ListTab(
              plans: widget.plans,
              filter: widget.filter,
              isLoading: widget.isLoading,
              error: widget.error,
              onFilterChanged: widget.onFilterChanged,
              onAction: widget.onAction,
              onTap: _showActionSheet,
              onRefresh: widget.onRefresh,
            ),
            _CalendarTab(
              allPlans: widget.allPlans,
              dayPlans: widget.dayPlans,
              focusedDay: widget.focusedDay,
              selectedDay: widget.selectedDay,
              onDaySelected: widget.onDaySelected,
              onPageChanged: widget.onPageChanged,
              onTap: _showActionSheet,
              onAction: widget.onAction,
            ),
          ],
        ),
        floatingActionButton: widget.isRbe
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (_fabOpen) ...[
                    // If no agent type selected yet, show both options
                    if (_selectedAgentType == null) ...[
                      _MiniAction(
                        label: 'Collection Agent',
                        color: AppColors.primary,
                        icon: CupertinoIcons.drop_fill,
                        onTap: () async {
                          setState(() => _fabOpen = false);
                          await context.pushNamed('selectAgent', extra: 'collection');
                          setState(() => _selectedAgentType = 'collection');
                          widget.onRefresh();
                        },
                      ),
                      const SizedBox(height: 10),
                      _MiniAction(
                        label: 'Sourcing Agent',
                        color: AppColors.warning,
                        icon: CupertinoIcons.arrow_right_circle_fill,
                        onTap: () async {
                          setState(() => _fabOpen = false);
                          await context.pushNamed('selectAgent', extra: 'sourcing');
                          setState(() => _selectedAgentType = 'sourcing');
                          widget.onRefresh();
                        },
                      ),
                      const SizedBox(height: 14),
                    ]
                    // If collection agent selected, show only Add Collection
                    else if (_selectedAgentType == 'collection') ...[
                      _MiniAction(
                        label: 'Add Collection',
                        color: AppColors.primary,
                        icon: CupertinoIcons.drop_fill,
                        onTap: () async {
                          setState(() => _fabOpen = false);
                          await context.pushNamed('selectAgent', extra: 'collection');
                          widget.onRefresh();
                        },
                      ),
                      const SizedBox(height: 14),
                    ]
                    // If sourcing agent selected, show both options
                    else if (_selectedAgentType == 'sourcing') ...[
                      _MiniAction(
                        label: 'Add Sourcing',
                        color: AppColors.warning,
                        icon: CupertinoIcons.arrow_right_circle_fill,
                        onTap: () async {
                          setState(() => _fabOpen = false);
                          await context.pushNamed('selectAgent', extra: 'sourcing');
                          widget.onRefresh();
                        },
                      ),
                      const SizedBox(height: 10),
                      _MiniAction(
                        label: 'Add Collection',
                        color: AppColors.primary,
                        icon: CupertinoIcons.drop_fill,
                        onTap: () async {
                          setState(() => _fabOpen = false);
                          await context.pushNamed('selectAgent', extra: 'collection');
                          widget.onRefresh();
                        },
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                  FloatingActionButton(
                    onPressed: () => setState(() => _fabOpen = !_fabOpen),
                    backgroundColor: AppColors.primary,
                    elevation: 4,
                    child: AnimatedRotation(
                      turns: _fabOpen ? 0.125 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.add, color: Colors.white, size: 26),
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }
}

// ── List Tab ─────────────────────────────────────────────────────────────────

class _ListTab extends StatelessWidget {
  final List<TourPlanModel> plans;
  final TourPlanFilterType filter;
  final bool isLoading;
  final String? error;
  final ValueChanged<TourPlanFilterType> onFilterChanged;
  final OnPlanAction onAction;
  final ValueChanged<TourPlanModel> onTap;
  final VoidCallback onRefresh;

  const _ListTab({
    required this.plans,
    required this.filter,
    required this.isLoading,
    required this.error,
    required this.onFilterChanged,
    required this.onAction,
    required this.onTap,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Filter chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: _FilterChips(filter: filter, onChanged: onFilterChanged),
            ),
          ),
          // Body
          if (isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CupertinoActivityIndicator(radius: 14),
              ),
            )
          else if (error != null)
            SliverFillRemaining(
              child: _ErrorState(error: error!, onRetry: onRefresh),
            )
          else if (plans.isEmpty)
            const SliverFillRemaining(child: _EmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final plan = plans[i];
                    return PlanSwipeWrapper(
                      plan: plan,
                      onAction: onAction,
                      child: PlanCard(
                        plan: plan,
                        onTap: () => onTap(plan),
                        onAction: onAction,
                      ),
                    );
                  },
                  childCount: plans.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Calendar Tab ─────────────────────────────────────────────────────────────

class _CalendarTab extends StatelessWidget {
  final List<TourPlanModel> allPlans;
  final List<TourPlanModel> dayPlans;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final void Function(DateTime, DateTime) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final ValueChanged<TourPlanModel> onTap;
  final OnPlanAction onAction;

  const _CalendarTab({
    required this.allPlans,
    required this.dayPlans,
    required this.focusedDay,
    required this.selectedDay,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TourCalendarWidget(
              focusedDay: focusedDay,
              selectedDay: selectedDay,
              allPlans: allPlans,
              onDaySelected: onDaySelected,
              onPageChanged: onPageChanged,
            ),
          ),
        ),
        if (selectedDay != null && dayPlans.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Text(
                'Plans for this day',
                style: AppTypography.footnote.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final plan = dayPlans[i];
                  return PlanSwipeWrapper(
                    plan: plan,
                    onAction: onAction,
                    child: PlanCard(
                      plan: plan,
                      onTap: () => onTap(plan),
                      onAction: onAction,
                    ),
                  );
                },
                childCount: dayPlans.length,
              ),
            ),
          ),
        ] else if (selectedDay != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Text(
                'No plans for this day.',
                style: AppTypography.footnote.copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

// ── Filter Chips ─────────────────────────────────────────────────────────────

class _FilterChips extends StatelessWidget {
  final TourPlanFilterType filter;
  final ValueChanged<TourPlanFilterType> onChanged;

  const _FilterChips({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: TourPlanFilterType.values.map((f) {
        final selected = filter == f;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: GestureDetector(
            onTap: () => onChanged(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                _label(f),
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  String _label(TourPlanFilterType f) {
    switch (f) {
      case TourPlanFilterType.all:
        return 'All';
      case TourPlanFilterType.collection:
        return 'Collection';
      case TourPlanFilterType.sourcing:
        return 'Sourcing';
    }
  }
}

class _MiniAction extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _MiniAction({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }
}

// ── Empty / Error states ──────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(CupertinoIcons.map, size: 30, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'No plans yet',
              style: AppTypography.headline.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + to add your first tour plan.',
              style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle, size: 40, color: AppColors.danger),
            const SizedBox(height: 12),
            Text(error,
                style: AppTypography.footnote.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Retry',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
