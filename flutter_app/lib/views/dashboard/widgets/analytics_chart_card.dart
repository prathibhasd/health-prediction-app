import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/network/api_service.dart';
import 'glass_card.dart';

/// Weekly visit analytics — smooth dual-line chart (Sourcing + Collection).
/// Uses fl_chart 0.68.x API and fetches real data from /dashboard/weekly-analytics.
class AnalyticsChartCard extends StatefulWidget {
  const AnalyticsChartCard({super.key});

  @override
  State<AnalyticsChartCard> createState() => _AnalyticsChartCardState();
}

class _AnalyticsChartCardState extends State<AnalyticsChartCard> {
  bool _isLoading = true;
  String? _error;
  List<FlSpot> _sourcingSpots = [];
  List<FlSpot> _collectionSpots = [];
  double _maxY = 55.0;

  @override
  void initState() {
    super.initState();
    _fetchWeeklyAnalytics();
  }

  Future<void> _fetchWeeklyAnalytics() async {
    try {
      final result = await ApiService.get('/dashboard/weekly-analytics');

      if (!mounted) return;

      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final analytics = (data['analytics'] as List<dynamic>?) ?? [];

        // Build spots from analytics data
        final sourcingList = <FlSpot>[];
        final collectionList = <FlSpot>[];
        double maxValue = 0.0;

        for (var item in analytics) {
          final day = (item['day'] as num?)?.toDouble() ?? 0.0;
          final sourcing = (item['sourcing'] as num?)?.toDouble() ?? 0.0;
          final collection = (item['collection'] as num?)?.toDouble() ?? 0.0;

          sourcingList.add(FlSpot(day, sourcing));
          collectionList.add(FlSpot(day, collection));

          if (sourcing > maxValue) maxValue = sourcing;
          if (collection > maxValue) maxValue = collection;
        }

        setState(() {
          _sourcingSpots = sourcingList;
          _collectionSpots = collectionList;
          _maxY = maxValue > 0 ? maxValue + 10 : 55.0; // Add padding
          _isLoading = false;
          _error = null;
        });
      } else {
        setState(() {
          _error = result['error']?.toString() ?? 'Failed to load analytics';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return GlassCard(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        borderRadius: 20,
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE8EEF0), width: 1),
        child: const SizedBox(
          height: 220,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    if (_error != null) {
      return GlassCard(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        borderRadius: 20,
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE8EEF0), width: 1),
        child: SizedBox(
          height: 220,
          child: Center(
            child: Text(
              _error ?? 'Failed to load data',
              style: const TextStyle(color: Color(0xFF9AA9AD), fontSize: 12),
            ),
          ),
        ),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      borderRadius: 20,
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE8EEF0), width: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────
          const Row(
            children: [
              Flexible(
                child: Text(
                  'Visit Analytics',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF1E2D2F),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    fontFamily: '.SF Pro Display',
                  ),
                ),
              ),
              SizedBox(width: 8),
              _LegendDot(color: Color(0xFF6366F1), label: 'Sourcing'),
              SizedBox(width: 10),
              _LegendDot(color: Color(0xFF22D3EE), label: 'Collection'),
            ],
          ),
          const SizedBox(height: 22),

          // ── Chart ─────────────────────────────────────────────────
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: 6,
                minY: 0,
                maxY: _maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: (_maxY / 4).ceilToDouble(),
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: Color(0xFFE8EEF0),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        const days = [
                          'Sun',
                          'Mon',
                          'Tue',
                          'Wed',
                          'Thu',
                          'Fri',
                          'Sat',
                        ];
                        final i = value.toInt();
                        if (i < 0 || i >= days.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            days[i],
                            style: const TextStyle(
                              color: Color(0xFF9AA9AD),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => const Color(0xFF1E1B4B).withOpacity(0.92),
                    tooltipRoundedRadius: 10,
                    getTooltipItems: (spots) => spots
                        .map(
                          (s) => LineTooltipItem(
                            '${s.y.toInt()}',
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                lineBarsData: [
                  // ── Sourcing ──────────────────────────────────────
                  LineChartBarData(
                    spots: _sourcingSpots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    ),
                    barWidth: 2.8,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                        radius: 3.2,
                        color: const Color(0xFF8B5CF6),
                        strokeWidth: 1.5,
                        strokeColor: Colors.white.withOpacity(0.5),
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF6366F1).withOpacity(0.22),
                          const Color(0xFF8B5CF6).withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  // ── Collection ────────────────────────────────────
                  LineChartBarData(
                    spots: _collectionSpots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF22D3EE), Color(0xFF0EA5E9)],
                    ),
                    barWidth: 2.8,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                        radius: 3.2,
                        color: const Color(0xFF22D3EE),
                        strokeWidth: 1.5,
                        strokeColor: Colors.white.withOpacity(0.5),
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF22D3EE).withOpacity(0.18),
                          const Color(0xFF22D3EE).withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _LegendDot ────────────────────────────────────────────────────────────────
class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.5), blurRadius: 4),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF5F6F73),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
}
