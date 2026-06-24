import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/tour_plan_model.dart';

/// Apple-styled TableCalendar shared by all views.
/// Calendar dot colors by plan type:
///   Green  (#34C759) = Collection  (type 1)
///   Orange (#FF9500) = Sourcing    (type 2)
///   Red    (#FF3B30) = Both        (type 3)
class TourCalendarWidget extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final List<TourPlanModel> allPlans;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final void Function(DateTime focused) onPageChanged;
  final CalendarFormat calendarFormat;

  const TourCalendarWidget({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.allPlans,
    required this.onDaySelected,
    required this.onPageChanged,
    this.calendarFormat = CalendarFormat.month,
  });

  List<TourPlanModel> _eventsForDay(DateTime day) {
    return allPlans.where((p) => isSameDay(p.date, day)).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: TableCalendar<TourPlanModel>(
        firstDay: DateTime.utc(2023, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: focusedDay,
        calendarFormat: calendarFormat,
        selectedDayPredicate: (d) => isSameDay(d, selectedDay),
        eventLoader: _eventsForDay,
        startingDayOfWeek: StartingDayOfWeek.monday,
        onDaySelected: onDaySelected,
        onPageChanged: onPageChanged,
        headerStyle: HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
          leftChevronIcon: const Icon(Icons.chevron_left_rounded,
              color: AppColors.primary, size: 22),
          rightChevronIcon: const Icon(Icons.chevron_right_rounded,
              color: AppColors.primary, size: 22),
          headerPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        ),
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
            letterSpacing: 0.5,
          ),
          weekendStyle: AppTypography.caption.copyWith(
            color: AppColors.textTertiary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
            letterSpacing: 0.5,
          ),
        ),
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          // Selected day
          selectedDecoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          // Today
          todayDecoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            shape: BoxShape.circle,
          ),
          todayTextStyle: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
          // Default day
          defaultTextStyle: AppTypography.footnote.copyWith(
            color: AppColors.textPrimary,
            fontSize: 14,
          ),
          weekendTextStyle: AppTypography.footnote.copyWith(
            color: AppColors.textTertiary,
            fontSize: 14,
          ),
          cellMargin: const EdgeInsets.all(4),
          markerSize: 5,
          markersMaxCount: 3,
          markersAlignment: Alignment.bottomCenter,
        ),
        calendarBuilders: CalendarBuilders(
          markerBuilder: (context, day, events) {
            if (events.isEmpty) return const SizedBox.shrink();
            final dots = _buildDots(events.cast<TourPlanModel>());
            return Positioned(
              bottom: 2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: dots,
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildDots(List<TourPlanModel> events) {
    final colors = <Color>{};
    for (final e in events) {
      switch (e.type) {
        case TourPlanType.collection:
          colors.add(AppColors.success);   // Green
          break;
        case TourPlanType.sourcing:
          colors.add(AppColors.warning);   // Orange
          break;
        case TourPlanType.both:
          colors.add(AppColors.danger);    // Red
          break;
      }
      if (colors.length >= 3) break;
    }
    return colors
        .map((c) => Container(
              width: 5,
              height: 5,
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
            ))
        .toList();
  }
}
