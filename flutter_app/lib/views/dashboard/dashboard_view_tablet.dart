import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'widgets/activity_panel_card.dart';
import 'widgets/analytics_chart_card.dart';
import 'widgets/checkin_card.dart';
import 'widgets/futuristic_background.dart';
import 'widgets/futuristic_header.dart';
import 'widgets/futuristic_sidebar.dart';
import 'widgets/non_field_work_card.dart';
import 'widgets/overview_stat_card.dart';

class DashboardViewTablet extends StatefulWidget {
  final int roleId;
  final String userName;
  final String? profilePicUrl;
  final bool isLoadingStats;
  final String? statsError;
  final int bloodBanksCount;
  final int warehousesCount;
  final int agentsCount;
  final int sourcingVisitsCount;
  final int collectionVisitsCount;
  final double sourcingTrendPercent;
  final double collectionTrendPercent;
  final double totalVisitsTrendPercent;
  final bool isCheckedIn;
  final bool isCheckingInOut;
  final DateTime? checkInTime;
  final bool isNonFieldWork;
  final bool isSavingNonFieldWork;
  final VoidCallback onRefresh;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;
  final VoidCallback onNonFieldWorkPressed;
  final VoidCallback onRetryStats;

  const DashboardViewTablet({
    super.key,
    required this.roleId,
    required this.userName,
    required this.profilePicUrl,
    required this.isLoadingStats,
    required this.statsError,
    required this.bloodBanksCount,
    required this.warehousesCount,
    required this.agentsCount,
    required this.sourcingVisitsCount,
    required this.collectionVisitsCount,
    required this.sourcingTrendPercent,
    required this.collectionTrendPercent,
    required this.totalVisitsTrendPercent,
    required this.isCheckedIn,
    required this.isCheckingInOut,
    required this.checkInTime,
    required this.isNonFieldWork,
    required this.isSavingNonFieldWork,
    required this.onRefresh,
    required this.onCheckIn,
    required this.onCheckOut,
    required this.onNonFieldWorkPressed,
    required this.onRetryStats,
  });

  @override
  State<DashboardViewTablet> createState() => _DashboardViewTabletState();
}

class _DashboardViewTabletState extends State<DashboardViewTablet> {
  int _selectedNav = 0;
  bool _sidebarOpen = true;

  static const _managerRoles = [1, 2, 3, 6, 18, 19];

  List<String> get _routes {
    final isField = !_managerRoles.contains(widget.roleId);
    return [
      'dashboard',
      'tourPlan',
      'manageVisits',
      if (isField) 'reportVisits',
      'expenses',
      'dcrApprovals',
      'teExpenses',
      'profile',
    ];
  }

  void _onNavTap(int index) {
    final routes = _routes;
    setState(() => _selectedNav = index);
    if (index > 0 && index < routes.length) {
      context.goNamed(routes[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      body: FuturisticBackground(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Collapsible sidebar ──────────────────────────────────
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                width: _sidebarOpen ? 200 : 0,
                clipBehavior: Clip.hardEdge,
                decoration: const BoxDecoration(),
                child: _sidebarOpen
                    ? FuturisticSidebar(
                        selectedIndex: _selectedNav,
                        onItemTap: _onNavTap,
                        roleId: widget.roleId,
                      )
                    : const SizedBox.shrink(),
              ),
              if (_sidebarOpen) const SizedBox(width: 16),

              // ── Main ────────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header with hamburger to toggle sidebar
                      FuturisticHeader(
                        userName: widget.userName,
                        profilePicUrl: widget.profilePicUrl,
                        onMenuTap: () => setState(() => _sidebarOpen = !_sidebarOpen),
                      ),

                      // 2×2 KPI grid — real data
                      Row(children: [
                        Expanded(
                          child: OverviewStatCard(
                            label: 'Total Visits',
                            value: '${widget.sourcingVisitsCount + widget.collectionVisitsCount}',
                            icon: CupertinoIcons.location_fill,
                            gradientColors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                            trendLabel:
                                '${widget.totalVisitsTrendPercent > 0 ? '+' : ''}${widget.totalVisitsTrendPercent.toStringAsFixed(1)}%',
                            isLoading: widget.isLoadingStats,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OverviewStatCard(
                            label: 'Blood Banks',
                            value: '${widget.bloodBanksCount}',
                            icon: CupertinoIcons.drop_fill,
                            gradientColors: const [Color(0xFFF472B6), Color(0xFFEC4899)],
                            trendLabel: '+${widget.bloodBanksCount}',
                            isLoading: widget.isLoadingStats,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: OverviewStatCard(
                            label: 'Collection Visits',
                            value: '${widget.collectionVisitsCount}',
                            icon: CupertinoIcons.bag_fill,
                            gradientColors: const [Color(0xFF22D3EE), Color(0xFF0EA5E9)],
                            trendLabel:
                                '${widget.collectionTrendPercent > 0 ? '+' : ''}${widget.collectionTrendPercent.toStringAsFixed(1)}%',
                            isLoading: widget.isLoadingStats,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OverviewStatCard(
                            label: 'Field Agents',
                            value: '${widget.agentsCount}',
                            icon: CupertinoIcons.person_2_fill,
                            gradientColors: const [Color(0xFF34D399), Color(0xFF059669)],
                            trendLabel: '+${widget.agentsCount}',
                            isLoading: widget.isLoadingStats,
                          ),
                        ),
                      ]),
                      const SizedBox(height: 20),

                      // Check-in + Non-field work side by side
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: CheckInCard(
                              isCheckedIn: widget.isCheckedIn,
                              isNonFieldWork: widget.isNonFieldWork,
                              isLoading: widget.isCheckingInOut,
                              checkInTime: widget.checkInTime,
                              onCheckIn: widget.onCheckIn,
                              onCheckOut: widget.onCheckOut,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: NonFieldWorkCard(
                              isNonFieldWork: widget.isNonFieldWork,
                              isCheckedIn: widget.isCheckedIn,
                              isLoading: widget.isSavingNonFieldWork,
                              onPressed: widget.onNonFieldWorkPressed,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Analytics chart
                      const AnalyticsChartCard(),
                      const SizedBox(height: 20),

                      // Activity + system stats
                      ActivityPanelCard(
                        bloodBanksCount: widget.bloodBanksCount,
                        warehousesCount: widget.warehousesCount,
                        agentsCount: widget.agentsCount,
                        isLoading: widget.isLoadingStats,
                      ),
                      const SizedBox(height: 24),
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
