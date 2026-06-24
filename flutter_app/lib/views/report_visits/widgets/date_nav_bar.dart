import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Horizontal date navigator: chevron-left | "Mon, 16 Mar 2026" | chevron-right
/// with a "Today" pill when the displayed date is not today.
class DateNavBar extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onDateChanged;

  const DateNavBar({
    super.key,
    required this.date,
    required this.onDateChanged,
  });

  bool get _isToday {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.appleSurface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _NavButton(
            icon: CupertinoIcons.chevron_left,
            onTap: () => onDateChanged(date.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _showDatePicker(context),
              child: Center(
                child: Text(
                  DateFormat('EEE, d MMM yyyy').format(date),
                  style: AppTypography.headline.copyWith(
                    color: AppColors.appleLabelPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          if (!_isToday)
            GestureDetector(
              onTap: () => onDateChanged(DateTime.now()),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.appleBlue.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Today',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.appleBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          _NavButton(
            icon: CupertinoIcons.chevron_right,
            onTap: () => onDateChanged(date.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }

  void _showDatePicker(BuildContext context) {
    DateTime tempDate = date;
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 300,
        color: AppColors.appleSurface,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                CupertinoButton(
                  child: const Text('Done'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    onDateChanged(tempDate);
                  },
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: date,
                maximumDate: DateTime.now(),
                onDateTimeChanged: (d) => tempDate = d,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _NavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.appleBackground,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: AppColors.appleBlue),
      ),
    );
  }
}
