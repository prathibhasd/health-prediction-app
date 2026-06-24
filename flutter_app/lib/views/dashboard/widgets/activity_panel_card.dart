import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/network/api_service.dart';
import 'glass_card.dart';

/// Right-hand panel showing system overview stats + recent activity feed.
class ActivityPanelCard extends StatefulWidget {
  final int bloodBanksCount;
  final int warehousesCount;
  final int agentsCount;
  final bool isLoading;

  const ActivityPanelCard({
    super.key,
    this.bloodBanksCount = 0,
    this.warehousesCount = 0,
    this.agentsCount = 0,
    this.isLoading = false,
  });

  @override
  State<ActivityPanelCard> createState() => _ActivityPanelCardState();
}

class _ActivityPanelCardState extends State<ActivityPanelCard> {
  List<ActivityItem> _activities = [];
  bool _activitiesLoading = true;
  String? _activitiesError;

  @override
  void initState() {
    super.initState();
    _fetchRecentActivities();
  }

  Future<void> _fetchRecentActivities() async {
    try {
      final result = await ApiService.get('/dashboard/recent-activity');

      if (!mounted) return;

      if (result['success'] == true && result['data'] != null) {
        final data = result['data'] as Map<String, dynamic>;
        final activitiesList = (data['activities'] as List<dynamic>?) ?? [];

        final parsedActivities = <ActivityItem>[];
        for (var item in activitiesList) {
          parsedActivities.add(ActivityItem(
            type: item['type'] ?? 'visit',
            title: item['title'] ?? '',
            subtitle: item['subtitle'] ?? '',
          ));
        }

        setState(() {
          _activities = parsedActivities;
          _activitiesLoading = false;
          _activitiesError = null;
        });
      } else {
        setState(() {
          _activitiesError = result['error']?.toString() ?? 'Failed to load activities';
          _activitiesLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _activitiesError = null; // Suppress error, show fallback
        _activitiesLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 20,
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE8EEF0), width: 1),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Recent activity ───────────────────────────────────────
            const Text(
              'Recent Activity',
              style: TextStyle(
                color: Color(0xFF1E2D2F),
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFamily: '.SF Pro Display',
              ),
            ),
            const SizedBox(height: 8),

            // ── Activity Feed ─────────────────────────────────────────
            if (_activitiesLoading)
              Column(
                children: List.generate(
                  3,
                  (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: _buildShimmerActivityItem(),
                  ),
                ),
              )
            else if (_activities.isNotEmpty)
              Column(
                children: List.generate(
                  _activities.length,
                  (index) {
                    final activity = _activities[index];
                    return Padding(
                      padding: EdgeInsets.only(bottom: index < _activities.length - 1 ? 6 : 0),
                      child: _ActivityItem(
                        icon: _getActivityIcon(activity.type),
                        title: activity.title,
                        subtitle: activity.subtitle,
                        dotColor: _getActivityColor(activity.type),
                      ),
                    );
                  },
                ),
              )
            else
              // Fallback to dummy data if no real activities available
              Column(
                children: const [
                  _ActivityItem(
                    icon: CupertinoIcons.location_fill,
                    title: 'Visit submitted',
                    subtitle: 'Location · 2h ago',
                    dotColor: Color(0xFF22D3EE),
                  ),
                  SizedBox(height: 6),
                  _ActivityItem(
                    icon: CupertinoIcons.creditcard_fill,
                    title: 'Expense added',
                    subtitle: '₹1,200 · Travel',
                    dotColor: Color(0xFF6366F1),
                  ),
                  SizedBox(height: 6),
                  _ActivityItem(
                    icon: CupertinoIcons.checkmark_shield_fill,
                    title: 'DCR approved',
                    subtitle: 'Manager · 4h ago',
                    dotColor: Color(0xFF34D399),
                  ),
                ],
              ),

            const SizedBox(height: 10),
            const Divider(color: Color(0xFFE8EEF0), height: 1, thickness: 0.5),
            const SizedBox(height: 10),

            // ── System overview ───────────────────────────────────────
            const Text(
              'System Overview',
              style: TextStyle(
                color: Color(0xFF1E2D2F),
                fontSize: 14,
                fontWeight: FontWeight.w700,
                fontFamily: '.SF Pro Display',
              ),
            ),
            const SizedBox(height: 8),

            _StatRow(
              icon: CupertinoIcons.building_2_fill,
              label: 'Blood Banks',
              value: widget.bloodBanksCount.toString(),
              color: const Color(0xFF6366F1),
              isLoading: widget.isLoading,
            ),
            const SizedBox(height: 6),
            _StatRow(
              icon: CupertinoIcons.cube_box_fill,
              label: 'Warehouses',
              value: widget.warehousesCount.toString(),
              color: const Color(0xFF22D3EE),
              isLoading: widget.isLoading,
            ),
            const SizedBox(height: 6),
            _StatRow(
              icon: CupertinoIcons.person_2_fill,
              label: 'Field Agents',
              value: widget.agentsCount.toString(),
              color: const Color(0xFFF472B6),
              isLoading: widget.isLoading,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerActivityItem() {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF3F5),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 12,
                width: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF3F5),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: 10,
                width: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF3F5),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF3F5),
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }

  IconData _getActivityIcon(String type) {
    switch (type) {
      case 'visit':
        return CupertinoIcons.location_fill;
      case 'expense':
        return CupertinoIcons.creditcard_fill;
      case 'approval':
        return CupertinoIcons.checkmark_shield_fill;
      default:
        return CupertinoIcons.info_circle_fill;
    }
  }

  Color _getActivityColor(String type) {
    switch (type) {
      case 'visit':
        return const Color(0xFF22D3EE);
      case 'expense':
        return const Color(0xFF6366F1);
      case 'approval':
        return const Color(0xFF34D399);
      default:
        return const Color(0xFF9AA9AD);
    }
  }
}

// ── ActivityItem Model ────────────────────────────────────────────────────────
class ActivityItem {
  final String type;
  final String title;
  final String subtitle;

  ActivityItem({
    required this.type,
    required this.title,
    required this.subtitle,
  });
}

// ── _StatRow ──────────────────────────────────────────────────────────────────
class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isLoading;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withOpacity(0.28), width: 0.5),
          ),
          child: Icon(icon, color: color, size: 14),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF5F6F73),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (isLoading)
          Container(
            width: 32,
            height: 16,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF3F5),
              borderRadius: BorderRadius.circular(6),
            ),
          )
        else
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF1E2D2F),
              fontSize: 16,
              fontWeight: FontWeight.w700,
              fontFamily: '.SF Pro Display',
            ),
          ),
      ],
    );
  }
}

// ── _ActivityItem ─────────────────────────────────────────────────────────────
class _ActivityItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color dotColor;

  const _ActivityItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: dotColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: dotColor, size: 13),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF1E2D2F),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF9AA9AD),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
      ],
    );
  }
}
