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

/// Tablet layout — left: calendar + filter + list, right: selected plan detail.
class TourPlannerViewTablet extends StatefulWidget {
  final List<TourPlanModel> plans;
  final List<TourPlanModel> allPlans;
  final List<TourPlanModel> dayPlans;
  final TourPlanFilterType filter;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final TourPlanModel? selectedPlan;
  final bool isLoading;
  final String? error;

  final ValueChanged<TourPlanFilterType> onFilterChanged;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final ValueChanged<TourPlanModel?> onPlanSelected;
  final OnPlanAction onAction;
  final VoidCallback onRefresh;

  final bool isRbe;

  const TourPlannerViewTablet({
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
  State<TourPlannerViewTablet> createState() => _TourPlannerViewTabletState();
}

class _TourPlannerViewTabletState extends State<TourPlannerViewTablet> {
  String? _selectedAgentType; // 'collection' or 'sourcing'

  Future<void> _navigateToSelectAgent(BuildContext context, String type) async {
    await context.pushNamed('selectAgent', extra: type);
    setState(() => _selectedAgentType = type);
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Row(
          children: [
            // ── Left panel: calendar + list ─────────────────────────
            SizedBox(
              width: 360,
              child: Column(
                children: [
                  // Header
                  Container(
                    color: AppColors.cardBackground,
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
                    child: Row(
                      children: [
                        Text(
                          'Tour Plan',
                          style: AppTypography.title2.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (widget.isRbe) ...[
                          // If no agent type selected, show both options
                          if (_selectedAgentType == null) ...[
                            _AddButton(
                              label: 'Collection Agent',
                              color: AppColors.primary,
                              onTap: () => _navigateToSelectAgent(context, 'collection'),
                            ),
                            const SizedBox(width: 8),
                            _AddButton(
                              label: 'Sourcing Agent',
                              color: AppColors.warning,
                              onTap: () => _navigateToSelectAgent(context, 'sourcing'),
                            ),
                          ]
                          // If collection agent selected, show only Add Collection
                          else if (_selectedAgentType == 'collection') ...[
                            _AddButton(
                              label: 'Add Collection',
                              color: AppColors.primary,
                              onTap: () => _navigateToSelectAgent(context, 'collection'),
                            ),
                          ]
                          // If sourcing agent selected, show both options
                          else if (_selectedAgentType == 'sourcing') ...[
                            _AddButton(
                              label: 'Add Sourcing',
                              color: AppColors.warning,
                              onTap: () => _navigateToSelectAgent(context, 'sourcing'),
                            ),
                            const SizedBox(width: 8),
                            _AddButton(
                              label: 'Add Collection',
                              color: AppColors.primary,
                              onTap: () => _navigateToSelectAgent(context, 'collection'),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.separator),
                  // Calendar
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TourCalendarWidget(
                      focusedDay: widget.focusedDay,
                      selectedDay: widget.selectedDay,
                      allPlans: widget.allPlans,
                      onDaySelected: widget.onDaySelected,
                      onPageChanged: widget.onPageChanged,
                    ),
                  ),
                  // Filter chips
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: _FilterChips(filter: widget.filter, onChanged: widget.onFilterChanged),
                  ),
                  // Plan list
                  Expanded(
                    child: _PlanList(
                      plans: widget.plans,
                      isLoading: widget.isLoading,
                      error: widget.error,
                      selectedPlan: widget.selectedPlan,
                      onTap: widget.onPlanSelected,
                      onAction: widget.onAction,
                      onRefresh: widget.onRefresh,
                    ),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1, color: AppColors.separator),
            // ── Right panel: selected plan detail ───────────────────
            Expanded(
              child: widget.selectedPlan == null
                  ? _DetailEmpty(
                      isRbe: widget.isRbe,
                      onAddCollection: () => _navigateToSelectAgent(context, 'collection'),
                    )
                  : _DetailPanel(
                      plan: widget.selectedPlan!,
                      onAction: (plan, action) {
                        widget.onAction(plan, action);
                        widget.onPlanSelected(null);
                      },
                      onClose: () => widget.onPlanSelected(null),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Plan list ─────────────────────────────────────────────────────────────────

class _PlanList extends StatelessWidget {
  final List<TourPlanModel> plans;
  final bool isLoading;
  final String? error;
  final TourPlanModel? selectedPlan;
  final ValueChanged<TourPlanModel?> onTap;
  final OnPlanAction onAction;
  final VoidCallback onRefresh;

  const _PlanList({
    required this.plans,
    required this.isLoading,
    required this.error,
    required this.selectedPlan,
    required this.onTap,
    required this.onAction,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 12));
    }
    if (error != null) {
      return Center(
        child: Text(error!, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
      );
    }
    if (plans.isEmpty) {
      return Center(
        child: Text('No plans yet.', style: AppTypography.footnote.copyWith(color: AppColors.textTertiary)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      itemCount: plans.length,
      itemBuilder: (ctx, i) {
        final plan = plans[i];
        final isSelected = selectedPlan?.id == plan.id;
        return GestureDetector(
          onTap: () => onTap(isSelected ? null : plan),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: isSelected
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary.withOpacity(0.5), width: 1.5),
                  )
                : null,
            child: PlanSwipeWrapper(
              plan: plan,
              onAction: onAction,
              child: PlanCard(plan: plan, onAction: onAction),
            ),
          ),
        );
      },
    );
  }
}

// ── Detail panel ──────────────────────────────────────────────────────────────

class _DetailPanel extends StatelessWidget {
  final TourPlanModel plan;
  final OnPlanAction onAction;
  final VoidCallback onClose;

  const _DetailPanel({
    required this.plan,
    required this.onAction,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Plan Details',
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  )),
              const Spacer(),
              GestureDetector(
                onTap: onClose,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: AppColors.systemBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(CupertinoIcons.xmark, size: 14, color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          PlanCard(
            plan: plan,
            showActions: true,
            onAction: onAction,
          ),
        ],
      ),
    );
  }
}

class _DetailEmpty extends StatelessWidget {
  final bool isRbe;
  final VoidCallback onAddCollection;

  const _DetailEmpty({required this.isRbe, required this.onAddCollection});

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
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(CupertinoIcons.map, size: 30, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text('Select a plan to see details',
              style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
          if (isRbe) ...[
            const SizedBox(height: 24),
            _AddButton(label: 'Add Collection', color: AppColors.primary, onTap: onAddCollection),
          ],
        ],
      ),
    );
  }
}

// ── Shared small widgets ──────────────────────────────────────────────────────

class _AddButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _AddButton({required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 16, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                )),
          ],
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final TourPlanFilterType filter;
  final ValueChanged<TourPlanFilterType> onChanged;

  const _FilterChips({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: TourPlanFilterType.values.map((f) {
        final selected = filter == f;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(10),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                _label(f),
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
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
