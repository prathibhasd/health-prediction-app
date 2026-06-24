import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/visit_model.dart';
import 'widgets/calendar_widget.dart';
import 'widgets/stats_mini_card.dart';
import 'widgets/visit_card.dart';

/// Mobile manage visits — List tab + Calendar tab, header stats row.
class ManageVisitsViewMobile extends StatefulWidget {
  final List<VisitModel> visits;
  final List<VisitModel> allVisits;
  final List<VisitModel> dayVisits;
  final VisitFilterType filter;
  final String searchQuery;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final bool isLoading;
  final String? error;

  final ValueChanged<VisitFilterType> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;
  final VoidCallback onRefresh;

  const ManageVisitsViewMobile({
    super.key,
    required this.visits,
    required this.allVisits,
    required this.dayVisits,
    required this.filter,
    required this.searchQuery,
    required this.focusedDay,
    required this.selectedDay,
    required this.isLoading,
    required this.error,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onRefresh,
  });

  @override
  State<ManageVisitsViewMobile> createState() =>
      _ManageVisitsViewMobileState();
}

class _ManageVisitsViewMobileState extends State<ManageVisitsViewMobile> {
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
            child: const Icon(Icons.chevron_left_rounded,
                color: AppColors.primary, size: 28),
          ),
          title: Text(
            'Manage Visits',
            style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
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
              visits: widget.visits,
              allVisits: widget.allVisits,
              filter: widget.filter,
              searchQuery: widget.searchQuery,
              isLoading: widget.isLoading,
              error: widget.error,
              onFilterChanged: widget.onFilterChanged,
              onSearchChanged: widget.onSearchChanged,
              onRefresh: widget.onRefresh,
            ),
            _CalendarTab(
              allVisits: widget.allVisits,
              dayVisits: widget.dayVisits,
              focusedDay: widget.focusedDay,
              selectedDay: widget.selectedDay,
              onDaySelected: widget.onDaySelected,
              onPageChanged: widget.onPageChanged,
            ),
          ],
        ),
      ),
    );
  }
}

// ── List Tab ──────────────────────────────────────────────────────────────────

class _ListTab extends StatelessWidget {
  final List<VisitModel> visits;
  final List<VisitModel> allVisits;
  final VisitFilterType filter;
  final String searchQuery;
  final bool isLoading;
  final String? error;
  final ValueChanged<VisitFilterType> onFilterChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onRefresh;

  const _ListTab({
    required this.visits,
    required this.allVisits,
    required this.filter,
    required this.searchQuery,
    required this.isLoading,
    required this.error,
    required this.onFilterChanged,
    required this.onSearchChanged,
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
          // Stats row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _StatsRow(visits: allVisits),
            ),
          ),
          // Search
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: _SearchBar(
                query: searchQuery,
                onChanged: onSearchChanged,
              ),
            ),
          ),
          // Filter chips
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: _FilterChips(
                filter: filter,
                onChanged: onFilterChanged,
              ),
            ),
          ),
          // Body
          if (isLoading)
            const SliverFillRemaining(
              child: Center(child: CupertinoActivityIndicator(radius: 14)),
            )
          else if (error != null)
            SliverFillRemaining(
              child: _ErrorState(error: error!, onRetry: onRefresh),
            )
          else if (visits.isEmpty)
            const SliverFillRemaining(child: _EmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => VisitCard(
                    visit: visits[i],
                    onTap: () => context.pushNamed(
                      'visitDetail',
                      pathParameters: {'visitId': visits[i].id},
                      extra: visits[i],
                    ),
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

// ── Calendar Tab ──────────────────────────────────────────────────────────────

class _CalendarTab extends StatelessWidget {
  final List<VisitModel> allVisits;
  final List<VisitModel> dayVisits;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final void Function(DateTime, DateTime) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;

  const _CalendarTab({
    required this.allVisits,
    required this.dayVisits,
    required this.focusedDay,
    required this.selectedDay,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Text(
                'Visits on this day',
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
                (ctx, i) => VisitCard(
                  visit: dayVisits[i],
                  onTap: () => context.pushNamed(
                    'visitDetail',
                    pathParameters: {'visitId': dayVisits[i].id},
                    extra: dayVisits[i],
                  ),
                ),
                childCount: dayVisits.length,
              ),
            ),
          ),
        ] else if (selectedDay != null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Text(
                'No visits on this day.',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

// ── Stats Row ─────────────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final List<VisitModel> visits;

  const _StatsRow({required this.visits});

  @override
  Widget build(BuildContext context) {
    final approved =
        visits.where((v) => v.dcrStatus == DCRStatus.approved).length;
    final pending = visits
        .where((v) =>
            v.dcrStatus == DCRStatus.pending ||
            v.dcrStatus == DCRStatus.submitted)
        .length;
    final drafts =
        visits.where((v) => v.dcrStatus == DCRStatus.draft).length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          StatsMiniCard(
            icon: CupertinoIcons.location_fill,
            value: '${visits.length}',
            label: 'Total',
            color: AppColors.appleBlue,
          ),
          const SizedBox(width: 10),
          StatsMiniCard(
            icon: CupertinoIcons.checkmark_seal_fill,
            value: '$approved',
            label: 'Approved',
            color: AppColors.appleGreen,
          ),
          const SizedBox(width: 10),
          StatsMiniCard(
            icon: CupertinoIcons.clock_fill,
            value: '$pending',
            label: 'Pending',
            color: AppColors.appleOrange,
          ),
          const SizedBox(width: 10),
          StatsMiniCard(
            icon: CupertinoIcons.doc_fill,
            value: '$drafts',
            label: 'Draft',
            color: AppColors.appleGray,
          ),
        ],
      ),
    );
  }
}

// ── Search Bar ────────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final String query;
  final ValueChanged<String> onChanged;

  const _SearchBar({required this.query, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.appleGray6,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 14,
          color: AppColors.textPrimary,
        ),
        decoration: const InputDecoration(
          prefixIcon:
              Icon(CupertinoIcons.search, size: 16, color: AppColors.textTertiary),
          prefixIconConstraints: BoxConstraints(minWidth: 36),
          hintText: 'Search blood banks, cities…',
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
    );
  }
}

// ── Filter Chips ──────────────────────────────────────────────────────────────

class _FilterChips extends StatelessWidget {
  final VisitFilterType filter;
  final ValueChanged<VisitFilterType> onChanged;

  const _FilterChips({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: VisitFilterType.values.map((f) {
          final selected = filter == f;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : AppColors.cardBackground,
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
                    color: selected
                        ? Colors.white
                        : AppColors.textSecondary,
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
              child: const Icon(CupertinoIcons.location,
                  size: 30, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              'No visits found',
              style: AppTypography.headline
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filter or search.',
              style: AppTypography.footnote
                  .copyWith(color: AppColors.textSecondary),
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
            const Icon(CupertinoIcons.exclamationmark_circle,
                size: 40, color: AppColors.danger),
            const SizedBox(height: 12),
            Text(error,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
