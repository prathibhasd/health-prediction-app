import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/dashboard_dummy_data.dart';

class ActivityListCard extends StatelessWidget {
  const ActivityListCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent Activity',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {},
                child: const Text(
                  'View all',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Activity items
          ...DashboardDummyData.recentActivity
              .asMap()
              .entries
              .map((e) => _ActivityRow(
                    item: e.value,
                    isLast: e.key ==
                        DashboardDummyData.recentActivity.length - 1,
                  )),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final ActivityItem item;
  final bool isLast;

  const _ActivityRow({required this.item, required this.isLast});

  Color get _dotColor {
    switch (item.type) {
      case ActivityType.visit:
        return AppColors.primary;
      case ActivityType.expense:
        return AppColors.warning;
      case ActivityType.approval:
        return AppColors.success;
      case ActivityType.checkin:
        return AppColors.purple;
    }
  }

  IconData get _icon {
    switch (item.type) {
      case ActivityType.visit:
        return CupertinoIcons.location_fill;
      case ActivityType.expense:
        return CupertinoIcons.creditcard_fill;
      case ActivityType.approval:
        return CupertinoIcons.checkmark_seal_fill;
      case ActivityType.checkin:
        return CupertinoIcons.clock_fill;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon circle
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _dotColor.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(_icon, size: 15, color: _dotColor),
          ),
          const SizedBox(width: 12),
          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            item.timeAgo,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
