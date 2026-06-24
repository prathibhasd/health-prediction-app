// Phase 7 — DCR Approvals | Manager workflow
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/dcr_model.dart';

class DcrFilterTabs extends StatelessWidget {
  final String?   selected;   // null = all
  final DcrCounts counts;
  final bool      scrollable;
  final ValueChanged<String?> onChanged;

  const DcrFilterTabs({
    super.key,
    required this.selected,
    required this.counts,
    required this.onChanged,
    this.scrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _Tab(label: 'All',      value: null,         count: counts.all),
      _Tab(label: 'Pending',  value: 'pending',    count: counts.pending),
      _Tab(label: 'Approved', value: 'approved',   count: counts.approved),
      _Tab(label: 'Rejected', value: 'rejected',   count: counts.rejected),
    ];

    final children = tabs.map((t) => _TabChip(
      tab:        t,
      isSelected: selected == t.value,
      onTap:      () => onChanged(t.value),
    )).toList();

    if (scrollable) {
      return SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding:         const EdgeInsets.symmetric(horizontal: 16),
          itemCount:       children.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder:     (_, i) => children[i],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _Tab {
  final String  label;
  final String? value;
  final int     count;
  const _Tab({required this.label, required this.value, required this.count});
}

class _TabChip extends StatelessWidget {
  final _Tab     tab;
  final bool     isSelected;
  final VoidCallback onTap;

  const _TabChip({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = tab.value == 'pending'
        ? AppColors.warning
        : tab.value == 'approved'
            ? AppColors.success
            : tab.value == 'rejected'
                ? AppColors.danger
                : AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color:        isSelected ? AppColors.primary : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border:       Border.all(
            color: isSelected ? AppColors.primary : AppColors.separator,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              tab.label,
              style: AppTypography.caption.copyWith(
                color:      isSelected ? CupertinoColors.white : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                fontSize:   13,
              ),
            ),
            if (tab.count > 0) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color:        isSelected
                      ? CupertinoColors.white.withOpacity(0.25)
                      : badgeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${tab.count}',
                  style: AppTypography.caption.copyWith(
                    color:      isSelected ? CupertinoColors.white : badgeColor,
                    fontSize:   10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
