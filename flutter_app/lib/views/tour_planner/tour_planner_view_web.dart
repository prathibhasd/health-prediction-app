import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import 'widgets/calendar_widget.dart';
import 'widgets/plan_actions_row.dart';
import 'widgets/plan_card.dart';
import 'widgets/plan_card_compact.dart';

/// Web layout — 3 zones: nav sidebar | center calendar+list | right detail.
class TourPlannerViewWeb extends StatelessWidget {
  final List<TourPlanModel> plans;
  final List<TourPlanModel> allPlans;
  final List<TourPlanModel> dayPlans;
  final TourPlanFilterType filter;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final TourPlanModel? selectedPlan;
  final bool isLoading;
  final String? error;
  final bool isRbe;

  final ValueChanged<TourPlanFilterType> onFilterChanged;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final ValueChanged<TourPlanModel?> onPlanSelected;
  final OnPlanAction onAction;
  final VoidCallback onRefresh;

  const TourPlannerViewWeb({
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

  Future<void> _navigateToSelectAgent(BuildContext context, TourPlanType type) async {
    await context.pushNamed('selectAgent',
        extra: type == TourPlanType.collection ? 'collection' : 'sourcing');
    onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Row(
          children: [
            // ── Zone 1: left nav sidebar ───────────────────────────
            _WebSidebar(
              isRbe: isRbe,
              onAddCollection: () =>
                  _navigateToSelectAgent(context, TourPlanType.collection),
            ),
            const VerticalDivider(width: 1, color: AppColors.separator),
            // ── Zone 2: center — calendar + compact list ───────────
            SizedBox(
              width: 360,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Text(
                      'Calendar',
                      style: AppTypography.title2.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  // Calendar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TourCalendarWidget(
                      focusedDay: focusedDay,
                      selectedDay: selectedDay,
                      allPlans: allPlans,
                      onDaySelected: onDaySelected,
                      onPageChanged: onPageChanged,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Filter chips
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _FilterRow(
                        filter: filter, onChanged: onFilterChanged),
                  ),
                  const SizedBox(height: 12),
                  // Compact plan list
                  Expanded(
                    child: _CompactList(
                      plans: plans,
                      isLoading: isLoading,
                      error: error,
                      selectedPlan: selectedPlan,
                      onTap: onPlanSelected,
                      onRefresh: onRefresh,
                    ),
                  ),
                ],
              ),
            ),
            const VerticalDivider(width: 1, color: AppColors.separator),
            // ── Zone 3: right — plan detail / data table ───────────
            Expanded(
              child: selectedPlan != null
                  ? _DetailZone(
                      plan: selectedPlan!,
                      onAction: (plan, action) {
                        onAction(plan, action);
                        onPlanSelected(null);
                      },
                      onClose: () => onPlanSelected(null),
                    )
                  : _DataTableZone(
                      plans: plans,
                      isLoading: isLoading,
                      onTap: onPlanSelected,
                      onAction: onAction,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Web Sidebar (nav) ─────────────────────────────────────────────────────────

class _WebSidebar extends StatelessWidget {
  final bool isRbe;
  final VoidCallback onAddCollection;

  const _WebSidebar(
      {required this.isRbe,
      required this.onAddCollection});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      color: AppColors.cardBackground,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Logo / title
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(CupertinoIcons.drop_fill,
                    color: Colors.white, size: 16),
              ),
              const SizedBox(width: 10),
              Text('PlasmaGen',
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontSize: 16,
                  )),
            ],
          ),
          const SizedBox(height: 32),
          Text('Tour Plan',
              style: AppTypography.footnote.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 11,
                letterSpacing: 0.8,
              )),
          const SizedBox(height: 12),
          _SidebarNavItem(
            icon: CupertinoIcons.map,
            label: 'All Plans',
            active: true,
          ),
          if (isRbe) ...[
            const SizedBox(height: 32),
            Text('Add New',
                style: AppTypography.footnote.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  letterSpacing: 0.8,
                )),
            const SizedBox(height: 12),
            _SidebarNavItem(
              icon: CupertinoIcons.drop_fill,
              label: 'Add Collection',
              active: false,
              onTap: onAddCollection,
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarNavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.active,
    this.onTap,
  });

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: widget.active
                ? AppColors.primary.withOpacity(0.10)
                : _hovered
                    ? AppColors.systemBackground
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(widget.icon,
                  size: 16,
                  color: widget.active
                      ? AppColors.primary
                      : AppColors.textSecondary),
              const SizedBox(width: 10),
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  fontWeight: widget.active
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: widget.active
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Compact list (center zone) ────────────────────────────────────────────────

class _CompactList extends StatelessWidget {
  final List<TourPlanModel> plans;
  final bool isLoading;
  final String? error;
  final TourPlanModel? selectedPlan;
  final ValueChanged<TourPlanModel?> onTap;
  final VoidCallback onRefresh;

  const _CompactList({
    required this.plans,
    required this.isLoading,
    required this.error,
    required this.selectedPlan,
    required this.onTap,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 12));
    }
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: onRefresh,
              child: Text('Retry',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.primary)),
            ),
          ],
        ),
      );
    }
    if (plans.isEmpty) {
      return Center(
        child: Text('No plans yet.',
            style: AppTypography.footnote
                .copyWith(color: AppColors.textTertiary)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: plans.length,
      itemBuilder: (ctx, i) {
        final plan = plans[i];
        return PlanCardCompact(
          plan: plan,
          onTap: () => onTap(selectedPlan?.id == plan.id ? null : plan),
        );
      },
    );
  }
}

// ── Detail zone (right) ───────────────────────────────────────────────────────

class _DetailZone extends StatelessWidget {
  final TourPlanModel plan;
  final OnPlanAction onAction;
  final VoidCallback onClose;

  const _DetailZone({
    required this.plan,
    required this.onAction,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Plan Details',
                  style: AppTypography.title2.copyWith(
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
                  child: const Icon(CupertinoIcons.xmark,
                      size: 14, color: AppColors.textSecondary),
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

// ── Data table zone (right, when no plan selected) ────────────────────────────

class _DataTableZone extends StatelessWidget {
  final List<TourPlanModel> plans;
  final bool isLoading;
  final ValueChanged<TourPlanModel?> onTap;
  final OnPlanAction onAction;

  const _DataTableZone({
    required this.plans,
    required this.isLoading,
    required this.onTap,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 14));
    }
    if (plans.isEmpty) {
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
              child: const Icon(CupertinoIcons.map,
                  size: 30, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text('No plans yet',
                style: AppTypography.headline.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            Text('Use the sidebar to add a new tour plan.',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('All Plans',
              style: AppTypography.title2.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              )),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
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
                child: SingleChildScrollView(
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                        AppColors.systemBackground),
                    headingTextStyle: AppTypography.footnote.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    dataTextStyle: AppTypography.footnote.copyWith(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                    dividerThickness: 0.5,
                    columnSpacing: 20,
                    horizontalMargin: 20,
                    columns: const [
                      DataColumn(label: Text('Blood Bank')),
                      DataColumn(label: Text('City')),
                      DataColumn(label: Text('Date')),
                      DataColumn(label: Text('Type')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rows: plans.map((plan) {
                      return DataRow(
                        onSelectChanged: (_) => onTap(plan),
                        cells: [
                          DataCell(Text(plan.bloodBankName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis)),
                          DataCell(Text(plan.city)),
                          DataCell(Text(
                              '${plan.date.day}/${plan.date.month}/${plan.date.year}')),
                          DataCell(Text(
                              plan.type == TourPlanType.collection
                                  ? 'Collection'
                                  : 'Sourcing')),
                          DataCell(Text(_statusLabel(plan.status))),
                          DataCell(
                            plan.availableActions.isEmpty
                                ? const Text('—',
                                    style: TextStyle(
                                        color: AppColors.textTertiary))
                                : PlanActionsRow(
                                    plan: plan, onAction: onAction),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusLabel(TourPlanStatus s) {
    switch (s) {
      case TourPlanStatus.pending:             return 'Pending';
      case TourPlanStatus.accepted:            return 'Accepted';
      case TourPlanStatus.rejected:            return 'Rejected';
      case TourPlanStatus.draft:               return 'Draft';
      case TourPlanStatus.submitted:           return 'Submitted';
      case TourPlanStatus.approved:            return 'Approved';
      case TourPlanStatus.editRequested:       return 'Edit Requested';
      case TourPlanStatus.cancelled:           return 'Cancelled';
      case TourPlanStatus.collectionRequested: return 'Coll. Requested';
    }
  }
}

// ── Filter row ────────────────────────────────────────────────────────────────

class _FilterRow extends StatelessWidget {
  final TourPlanFilterType filter;
  final ValueChanged<TourPlanFilterType> onChanged;

  const _FilterRow({required this.filter, required this.onChanged});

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
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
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
                  color:
                      selected ? Colors.white : AppColors.textSecondary,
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
