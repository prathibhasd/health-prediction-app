import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/utils/web_title.dart';
import 'widgets/activity_panel_card.dart';
import 'widgets/analytics_chart_card.dart';
import 'widgets/checkin_card.dart';
import 'widgets/futuristic_header.dart';
import 'widgets/non_field_work_card.dart';
import 'widgets/overview_stat_card.dart';

class DashboardViewWeb extends StatefulWidget {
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

  const DashboardViewWeb({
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
  State<DashboardViewWeb> createState() => _DashboardViewWebState();
}

class _DashboardViewWebState extends State<DashboardViewWeb> {
  @override
  void initState() {
    super.initState();
    setPageTitle('Dashboard · PlasmaGen');
  }

  Widget _buildRightPanel() {
    if (widget.roleId == 1) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 80),
          ActivityPanelCard(
            bloodBanksCount: widget.bloodBanksCount,
            warehousesCount: widget.warehousesCount,
            agentsCount: widget.agentsCount,
            isLoading: widget.isLoadingStats,
          ),
        ],
      );
    }
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.max,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 40),
            ActivityPanelCard(
              bloodBanksCount: widget.bloodBanksCount,
              warehousesCount: widget.warehousesCount,
              agentsCount: widget.agentsCount,
              isLoading: widget.isLoadingStats,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Main content ─────────────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FuturisticHeader(
                  userName: widget.userName,
                  profilePicUrl: widget.profilePicUrl,
                  showTrailing: false,
                ),
                _KpiRow(
                  roleId: widget.roleId,
                  isLoading: widget.isLoadingStats,
                  sourcingVisits: widget.sourcingVisitsCount,
                  collectionVisits: widget.collectionVisitsCount,
                  bloodBanks: widget.bloodBanksCount,
                  agents: widget.agentsCount,
                  warehouses: widget.warehousesCount,
                  sourcingTrendPercent: widget.sourcingTrendPercent,
                  collectionTrendPercent: widget.collectionTrendPercent,
                  totalVisitsTrendPercent: widget.totalVisitsTrendPercent,
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(child: AnalyticsChartCard()),
                    const SizedBox(width: 18),
                    SizedBox(
                      width: 200,
                      child: _MiniStatsColumn(
                        isLoading: widget.isLoadingStats,
                        warehouses: widget.warehousesCount,
                        agents: widget.agentsCount,
                        sourceV: widget.sourcingVisitsCount,
                        collectV: widget.collectionVisitsCount,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        // ── Right panel ──────────────────────────────────────────────
        const SizedBox(width: 20),
        SizedBox(width: 260, child: _buildRightPanel()),
      ],
    );
  }
}

// ── _KpiRow ───────────────────────────────────────────────────────────────────
class _KpiRow extends StatelessWidget {
  final int roleId;
  final bool isLoading;
  final int sourcingVisits;
  final int collectionVisits;
  final int bloodBanks;
  final int agents;
  final int warehouses;
  final double sourcingTrendPercent;
  final double collectionTrendPercent;
  final double totalVisitsTrendPercent;

  const _KpiRow({
    required this.roleId,
    required this.isLoading,
    required this.sourcingVisits,
    required this.collectionVisits,
    required this.bloodBanks,
    required this.agents,
    required this.warehouses,
    required this.sourcingTrendPercent,
    required this.collectionTrendPercent,
    required this.totalVisitsTrendPercent,
  });

  bool get _isCa => roleId == 1;

  @override
  Widget build(BuildContext context) {
    // For Company Admin, use richer labels.
    final row1 = [
      OverviewStatCard(
        label: _isCa ? 'Total Visits' : 'Total Visits',
        value: '${sourcingVisits + collectionVisits}',
        icon: CupertinoIcons.location_fill,
        gradientColors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        trendLabel: '${totalVisitsTrendPercent > 0 ? '+' : ''}${totalVisitsTrendPercent.toStringAsFixed(1)}%',
        isLoading: isLoading,
      ),
      OverviewStatCard(
        label: _isCa ? 'Active Blood Banks' : 'Blood Banks',
        value: '$bloodBanks',
        icon: CupertinoIcons.drop_fill,
        gradientColors: const [Color(0xFFF472B6), Color(0xFFEC4899)],
        trendLabel: '+$bloodBanks',
        isLoading: isLoading,
      ),
      OverviewStatCard(
        label: _isCa ? 'Total Collection Visits' : 'Collection Visits',
        value: '$collectionVisits',
        icon: CupertinoIcons.bag_fill,
        gradientColors: const [Color(0xFF22D3EE), Color(0xFF0EA5E9)],
        trendLabel: '${collectionTrendPercent > 0 ? '+' : ''}${collectionTrendPercent.toStringAsFixed(1)}%',
        isLoading: isLoading,
      ),
      OverviewStatCard(
        label: _isCa ? 'Active Field Agents' : 'Field Agents',
        value: '$agents',
        icon: CupertinoIcons.person_2_fill,
        gradientColors: const [Color(0xFF34D399), Color(0xFF059669)],
        trendLabel: '+$agents',
        isLoading: isLoading,
      ),
    ];

    // Second row — Company Admin only, using same OverviewStatCard style.
    final row2 = _isCa
        ? [
            OverviewStatCard(
              label: 'Total Warehouses',
              value: '$warehouses',
              icon: CupertinoIcons.cube_box_fill,
              gradientColors: const [Color(0xFFFBBF24), Color(0xFFF59E0B)],
              trendLabel: '',
              isLoading: isLoading,
            ),
            OverviewStatCard(
              label: 'Sourcing Visits',
              value: '$sourcingVisits',
              icon: CupertinoIcons.search,
              gradientColors: const [Color(0xFF2DD4BF), Color(0xFF14B8A6)],
              trendLabel: '${sourcingTrendPercent > 0 ? '+' : ''}${sourcingTrendPercent.toStringAsFixed(1)}%',
              isLoading: isLoading,
            ),
            OverviewStatCard(
              label: 'Pending DCR',
              value: '—',
              icon: CupertinoIcons.doc_text_fill,
              gradientColors: const [Color(0xFFFB923C), Color(0xFFF97316)],
              trendLabel: '',
              isLoading: isLoading,
            ),
            OverviewStatCard(
              label: 'Completed DCR',
              value: '—',
              icon: CupertinoIcons.checkmark_shield_fill,
              gradientColors: const [Color(0xFFA78BFA), Color(0xFF7C3AED)],
              trendLabel: '',
              isLoading: isLoading,
            ),
          ]
        : <OverviewStatCard>[];

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 580;

        Widget buildRow(List<OverviewStatCard> cards) {
          if (narrow) {
            return Column(
              children: [
                Row(children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 14),
                  Expanded(child: cards[1]),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: 14),
                  Expanded(child: cards[3]),
                ]),
              ],
            );
          }
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                Expanded(child: cards[i]),
                if (i < cards.length - 1) const SizedBox(width: 14),
              ],
            ],
          );
        }

        return Column(
          children: [
            buildRow(row1),
            if (row2.isNotEmpty) ...[
              const SizedBox(height: 14),
              buildRow(row2),
            ],
          ],
        );
      },
    );
  }
}

// ── _MiniStatsColumn ──────────────────────────────────────────────────────────
class _MiniStatsColumn extends StatelessWidget {
  final bool isLoading;
  final int warehouses;
  final int agents;
  final int sourceV;
  final int collectV;

  const _MiniStatsColumn({
    required this.isLoading,
    required this.warehouses,
    required this.agents,
    required this.sourceV,
    required this.collectV,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MiniTile(
          label: 'Warehouses',
          value: warehouses.toString(),
          icon: CupertinoIcons.cube_box_fill,
          color: const Color(0xFF8B5CF6),
          isLoading: isLoading,
        ),
        const SizedBox(height: 12),
        _MiniTile(
          label: 'Sourcing Visits',
          value: sourceV.toString(),
          icon: CupertinoIcons.search,
          color: const Color(0xFF22D3EE),
          isLoading: isLoading,
        ),
        const SizedBox(height: 12),
        _MiniTile(
          label: 'Active Agents',
          value: agents.toString(),
          icon: CupertinoIcons.person_badge_plus_fill,
          color: const Color(0xFFF472B6),
          isLoading: isLoading,
        ),
      ],
    );
  }
}

class _MiniTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final bool isLoading;

  const _MiniTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0E6E8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: Color(0xFF9AA9AD), fontSize: 11)),
                isLoading
                    ? Container(
                        width: 36,
                        height: 14,
                        decoration:
                            BoxDecoration(color: const Color(0xFFEEF3F5), borderRadius: BorderRadius.circular(4)))
                    : Text(value,
                        style: const TextStyle(color: Color(0xFF1E2D2F), fontSize: 17, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
