import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/visit_model.dart';
import 'widgets/calendar_widget.dart';
import 'widgets/slide_over_panel.dart';
import 'widgets/stats_mini_card.dart';
import 'widgets/visit_card_compact.dart';

/// Web manage visits — full-width layout with sidebar calendar,
/// data table list, and slide-over detail panel.
class ManageVisitsViewWeb extends StatelessWidget {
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

  const ManageVisitsViewWeb({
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
      body: Column(
        children: [
          _buildTopBar(context),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left sidebar: calendar + stats
                SizedBox(
                  width: 300,
                  child: Container(
                    color: AppColors.cardBackground,
                    child: _Sidebar(
                      allVisits: allVisits,
                      focusedDay: focusedDay,
                      selectedDay: selectedDay,
                      onDaySelected: onDaySelected,
                      onPageChanged: onPageChanged,
                    ),
                  ),
                ),
                const VerticalDivider(
                    width: 1, color: AppColors.separator),
                // Main content: filter bar + data table
                Expanded(
                  child: _MainContent(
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
                // Slide-over panel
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
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      height: 56,
      color: AppColors.cardBackground,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: const Icon(CupertinoIcons.chevron_left,
                color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 12),
          Text(
            'Manage Visits',
            style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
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
          const SizedBox(width: 8),
          StatsMiniCard(
            icon: CupertinoIcons.clock_fill,
            value: '${allVisits.where((v) => v.dcrStatus == DCRStatus.pending || v.dcrStatus == DCRStatus.submitted).length}',
            label: 'Pending',
            color: AppColors.appleOrange,
          ),
        ],
      ),
    );
  }
}

// ── Sidebar ───────────────────────────────────────────────────────────────────

class _Sidebar extends StatelessWidget {
  final List<VisitModel> allVisits;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final void Function(DateTime, DateTime) onDaySelected;
  final ValueChanged<DateTime> onPageChanged;

  const _Sidebar({
    required this.allVisits,
    required this.focusedDay,
    required this.selectedDay,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VisitCalendarWidget(
            focusedDay: focusedDay,
            selectedDay: selectedDay,
            allVisits: allVisits,
            onDaySelected: onDaySelected,
            onPageChanged: onPageChanged,
          ),
          const SizedBox(height: 20),
          Text(
            'TYPE BREAKDOWN',
            style: AppTypography.caption.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 10),
          ...VisitType.values.map((t) {
            final count =
                allVisits.where((v) => v.visitType == t).length;
            return _TypeRow(type: t, count: count, total: allVisits.length);
          }),
        ],
      ),
    );
  }
}

class _TypeRow extends StatelessWidget {
  final VisitType type;
  final int count;
  final int total;

  const _TypeRow(
      {required this.type, required this.count, required this.total});

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 28,
            decoration: BoxDecoration(
              gradient:
                  LinearGradient(colors: type.gradientColors),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      type.label,
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$count',
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: type.color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: pct,
                    backgroundColor: AppColors.separator,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(type.color),
                    minHeight: 3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Main Content ──────────────────────────────────────────────────────────────

class _MainContent extends StatelessWidget {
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

  const _MainContent({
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
    return Column(
      children: [
        // Filter / search toolbar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: AppColors.separator, width: 0.5)),
          ),
          child: Row(
            children: [
              // Filter chips
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: VisitFilterType.values.map((f) {
                      final sel = filter == f;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => onFilterChanged(f),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppColors.primary
                                  : AppColors.appleGray6,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _filterLabel(f),
                              style: TextStyle(
                                fontFamily: '.SF Pro Text',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Search
              SizedBox(
                width: 220,
                height: 34,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.appleGray6,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: TextField(
                    onChanged: onSearchChanged,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 13,
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(CupertinoIcons.search,
                          size: 14, color: AppColors.textTertiary),
                      prefixIconConstraints:
                          BoxConstraints(minWidth: 32),
                      hintText: 'Search…',
                      hintStyle: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Table header
        _TableHeader(),
        const Divider(height: 1, color: AppColors.separator),
        // Rows
        Expanded(
          child: isLoading
              ? const Center(
                  child: CupertinoActivityIndicator(radius: 14))
              : error != null
                  ? Center(
                      child: Text(error!,
                          style: AppTypography.footnote
                              .copyWith(color: AppColors.danger)))
                  : visits.isEmpty
                      ? const Center(
                          child: Text(
                          'No visits match your filter.',
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            color: AppColors.textTertiary,
                          ),
                        ))
                      : ListView.separated(
                          itemCount: visits.length,
                          separatorBuilder: (_, __) => const Divider(
                              height: 1, color: AppColors.separator),
                          itemBuilder: (ctx, i) =>
                              VisitCardCompact(
                            visit: visits[i],
                            isSelected:
                                selectedVisit?.id == visits[i].id,
                            onTap: () => onVisitSelected(
                                selectedVisit?.id == visits[i].id
                                    ? null
                                    : visits[i]),
                          ),
                        ),
        ),
      ],
    );
  }

  String _filterLabel(VisitFilterType f) {
    switch (f) {
      case VisitFilterType.all:         return 'All';
      case VisitFilterType.collection:  return 'Collection';
      case VisitFilterType.sourcing:    return 'Sourcing';
      case VisitFilterType.replacement: return 'Replacement';
      case VisitFilterType.emergency:   return 'Emergency';
    }
  }
}

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.appleGray6,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: const Row(
        children: [
          SizedBox(width: 16), // type bar placeholder
          SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text('Blood Bank',
                style: _headerStyle),
          ),
          Expanded(
            flex: 2,
            child: Text('City', style: _headerStyle),
          ),
          SizedBox(
            width: 110,
            child: Text('Date', style: _headerStyle),
          ),
          SizedBox(
            width: 80,
            child: Text('Units', style: _headerStyle),
          ),
          Text('DCR Status', style: _headerStyle),
        ],
      ),
    );
  }

  static const _headerStyle = TextStyle(
    fontFamily: '.SF Pro Text',
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: AppColors.textTertiary,
    letterSpacing: 0.4,
  );
}
