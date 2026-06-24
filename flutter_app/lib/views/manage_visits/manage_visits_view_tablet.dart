import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/visit_model.dart';
import 'widgets/calendar_widget.dart';
import 'widgets/slide_over_panel.dart';
import 'widgets/stats_mini_card.dart';
import 'widgets/visit_card.dart';

/// Tablet manage visits — left calendar pane + right list/detail split.
class ManageVisitsViewTablet extends StatelessWidget {
  final List<VisitModel> visits;
  final List<VisitModel> allVisits;
  final List<VisitModel> dayVisits;
  final VisitFilterType filter;
  final String searchQuery;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final VisitModel? selectedVisit;
  final bool isLoading;
  final String? error;

  final ValueChanged<VisitFilterType> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final ValueChanged<VisitModel?> onVisitSelected;
  final VoidCallback onRefresh;

  const ManageVisitsViewTablet({
    super.key,
    required this.visits,
    required this.allVisits,
    required this.dayVisits,
    required this.filter,
    required this.searchQuery,
    required this.focusedDay,
    required this.selectedDay,
    required this.selectedVisit,
    required this.isLoading,
    required this.error,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onVisitSelected,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: _buildAppBar(context),
      body: Row(
        children: [
          // Left: calendar + day list (320px)
          SizedBox(
            width: 320,
            child: Container(
              color: AppColors.cardBackground,
              child: _LeftPane(
                allVisits: allVisits,
                dayVisits: dayVisits,
                focusedDay: focusedDay,
                selectedDay: selectedDay,
                selectedVisit: selectedVisit,
                onDaySelected: onDaySelected,
                onPageChanged: onPageChanged,
                onVisitSelected: onVisitSelected,
              ),
            ),
          ),
          const VerticalDivider(width: 1, color: AppColors.separator),
          // Right: filtered list
          Expanded(
            child: _RightPane(
              visits: visits,
              filter: filter,
              searchQuery: searchQuery,
              selectedVisit: selectedVisit,
              isLoading: isLoading,
              error: error,
              onFilterChanged: onFilterChanged,
              onSearchChanged: onSearchChanged,
              onVisitSelected: onVisitSelected,
              onRefresh: onRefresh,
            ),
          ),
          // Slide-over panel when a visit is selected
          if (selectedVisit != null)
            SlideOverPanel(
              visit: selectedVisit!,
              onClose: () => onVisitSelected(null),
              onEdit: () => context.pushNamed(
                'dcrEdit',
                pathParameters: {'visitId': selectedVisit!.id},
                extra: selectedVisit,
              ),
            ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.cardBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: GestureDetector(
        onTap: () => context.pop(),
        child: const Icon(CupertinoIcons.chevron_left,
            color: AppColors.primary, size: 20),
      ),
      title: Text(
        'Manage Visits',
        style: AppTypography.headline.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatsMiniCard(
                icon: CupertinoIcons.location_fill,
                value: '${allVisits.length}',
                label: 'Total',
                color: AppColors.appleBlue,
              ),
              const SizedBox(width: 8),
              StatsMiniCard(
                icon: CupertinoIcons.checkmark_seal_fill,
                value: '${allVisits.where((v) => v.dcrStatus == DCRStatus.approved).length}',
                label: 'Approved',
                color: AppColors.appleGreen,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Left Pane ─────────────────────────────────────────────────────────────────

class _LeftPane extends StatelessWidget {
  final List<VisitModel> allVisits;
  final List<VisitModel> dayVisits;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final VisitModel? selectedVisit;
  final void Function(DateTime, DateTime) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final ValueChanged<VisitModel?> onVisitSelected;

  const _LeftPane({
    required this.allVisits,
    required this.dayVisits,
    required this.focusedDay,
    required this.selectedDay,
    required this.selectedVisit,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onVisitSelected,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: VisitCalendarWidget(
              focusedDay: focusedDay,
              selectedDay: selectedDay,
              allVisits: allVisits,
              onDaySelected: onDaySelected,
              onPageChanged: onPageChanged,
            ),
          ),
        ),
        if (selectedDay != null && dayVisits.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Text(
                'Day visits',
                style: AppTypography.footnote.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => VisitCard(
                  visit: dayVisits[i],
                  onTap: () => onVisitSelected(dayVisits[i]),
                ),
                childCount: dayVisits.length,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Right Pane ────────────────────────────────────────────────────────────────

class _RightPane extends StatelessWidget {
  final List<VisitModel> visits;
  final VisitFilterType filter;
  final String searchQuery;
  final VisitModel? selectedVisit;
  final bool isLoading;
  final String? error;
  final ValueChanged<VisitFilterType> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<VisitModel?> onVisitSelected;
  final VoidCallback onRefresh;

  const _RightPane({
    required this.visits,
    required this.filter,
    required this.searchQuery,
    required this.selectedVisit,
    required this.isLoading,
    required this.error,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onVisitSelected,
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
          // Filter row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: _TabletSearchBar(
                      query: searchQuery,
                      onChanged: onSearchChanged,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _TabletFilterChips(
                  filter: filter, onChanged: onFilterChanged),
            ),
          ),
          if (isLoading)
            const SliverFillRemaining(
              child: Center(child: CupertinoActivityIndicator(radius: 14)),
            )
          else if (error != null)
            SliverFillRemaining(
              child: Center(
                child: Text(error!,
                    style: AppTypography.footnote
                        .copyWith(color: AppColors.danger)),
              ),
            )
          else if (visits.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Text(
                  'No visits match your filter.',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => VisitCard(
                    visit: visits[i],
                    onTap: () => onVisitSelected(visits[i]),
                  ),
                  childCount: visits.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TabletSearchBar extends StatelessWidget {
  final String query;
  final ValueChanged<String> onChanged;

  const _TabletSearchBar({required this.query, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.appleGray6,
        borderRadius: BorderRadius.circular(10),
      ),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 13,
          color: AppColors.textPrimary,
        ),
        decoration: const InputDecoration(
          prefixIcon: Icon(CupertinoIcons.search,
              size: 15, color: AppColors.textTertiary),
          prefixIconConstraints: BoxConstraints(minWidth: 34),
          hintText: 'Search…',
          hintStyle: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 13,
            color: AppColors.textTertiary,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.symmetric(vertical: 9),
        ),
      ),
    );
  }
}

class _TabletFilterChips extends StatelessWidget {
  final VisitFilterType filter;
  final ValueChanged<VisitFilterType> onChanged;

  const _TabletFilterChips(
      {required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: VisitFilterType.values.map((f) {
          final selected = filter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: () => onChanged(f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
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
      ),
    );
  }

  String _label(VisitFilterType f) {
    switch (f) {
      case VisitFilterType.all:         return 'All';
      case VisitFilterType.collection:  return 'Collection';
      case VisitFilterType.sourcing:    return 'Sourcing';
      case VisitFilterType.replacement: return 'Replacement';
      case VisitFilterType.emergency:   return 'Emergency';
    }
  }
}
