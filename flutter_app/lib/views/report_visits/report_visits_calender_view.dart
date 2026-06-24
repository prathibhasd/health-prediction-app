import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Material, MaterialType;
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';

/// Apple-styled monthly calendar for the Report Visits screen.
///
/// • Color-coded dots per day based on assigned tour plan types:
///     🟢 Green  = Collection  (type 1)
///     🟠 Orange = Sourcing    (type 2)
///     🔴 Red    = Both        (type 3)
/// • Dot count shown as a number badge when > 1 plan of the same type.
/// • Selected-day circle adopts the dominant plan-type colour.
/// • When a date is selected, its tour plans are listed below the calendar.
/// • Month list shows all days with plans when no date is selected.
class ReportVisitsCalenderView extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Map<DateTime, List<TourPlanModel>> events;
  final List<TourPlanModel> Function(DateTime) plansForDay;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final void Function(DateTime focused) onPageChanged;
  final ValueChanged<TourPlanModel> onTourPlanUpdateTap;
  final ValueChanged<TourPlanModel> onTourPlanViewTap;
  final VoidCallback onViewFullDay;
  final Set<String> submittedPlanIds;
  final bool canSubmitDcr;
  final bool isSubmitting;
  final VoidCallback onFinalDcrSubmit;

  const ReportVisitsCalenderView({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.events,
    required this.plansForDay,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onTourPlanUpdateTap,
    required this.onTourPlanViewTap,
    required this.onViewFullDay,
    required this.submittedPlanIds,
    required this.canSubmitDcr,
    required this.isSubmitting,
    required this.onFinalDcrSubmit,
  });

  // ── Helpers ──────────────────────────────────────────────────────────────────

  Color _dominantColor(List<TourPlanModel> plans) {
    if (plans.isEmpty) return AppColors.primary;
    final hasBoth = plans.any((p) => p.type == TourPlanType.both);
    final hasSourcing = plans.any((p) => p.type == TourPlanType.sourcing);
    final hasCollection = plans.any((p) => p.type == TourPlanType.collection);
    if (hasBoth || (hasSourcing && hasCollection)) return AppColors.appleRed;
    if (hasSourcing) return AppColors.appleOrange;
    return AppColors.appleGreen;
  }

  List<Widget> _buildDots(List<TourPlanModel> plans) {
    final countByType = <TourPlanType, int>{};
    for (final p in plans) {
      countByType[p.type] = (countByType[p.type] ?? 0) + 1;
    }
    final dots = <Widget>[];
    void addDot(TourPlanType type, Color color) {
      final cnt = countByType[type];
      if (cnt == null) return;
      dots.add(
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          constraints: BoxConstraints(minWidth: 7, maxWidth: cnt > 1 ? 14 : 7),
          height: 7,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
          child: cnt > 1
              ? Center(
                  child: Text(
                    '$cnt',
                    style: const TextStyle(
                      color: AppColors.cardBackground,
                      fontSize: 5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : null,
        ),
      );
    }

    addDot(TourPlanType.collection, AppColors.appleGreen);
    addDot(TourPlanType.sourcing, AppColors.appleOrange);
    addDot(TourPlanType.both, AppColors.appleRed);
    return dots;
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final selColor = selectedDay != null ? _dominantColor(plansForDay(selectedDay!)) : AppColors.primary;

    return Column(
      children: [
        // ── Calendar ────────────────────────────────────────────────────────
        Material(
          type: MaterialType.transparency,
          child: Container(
            color: AppColors.cardBackground,
            child: TableCalendar<TourPlanModel>(
              firstDay: DateTime.utc(2023, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: focusedDay,
              calendarFormat: CalendarFormat.month,
              startingDayOfWeek: StartingDayOfWeek.monday,
              selectedDayPredicate: (d) => isSameDay(d, selectedDay),
              eventLoader: plansForDay,
              onDaySelected: onDaySelected,
              onPageChanged: onPageChanged,
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: AppTypography.headline.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                leftChevronIcon: const Icon(
                  CupertinoIcons.chevron_left,
                  color: AppColors.primary,
                  size: 16,
                ),
                rightChevronIcon: const Icon(
                  CupertinoIcons.chevron_right,
                  color: AppColors.primary,
                  size: 16,
                ),
                headerPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
                weekendStyle: AppTypography.caption.copyWith(
                  color: AppColors.appleRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
              calendarStyle: CalendarStyle(
                outsideDaysVisible: false,
                todayDecoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                todayTextStyle: AppTypography.subheadline.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
                selectedDecoration: BoxDecoration(
                  color: selColor,
                  shape: BoxShape.circle,
                ),
                selectedTextStyle: AppTypography.subheadline.copyWith(
                  color: AppColors.cardBackground,
                  fontWeight: FontWeight.w700,
                ),
                markersMaxCount: 0,
              ),
              calendarBuilders: CalendarBuilders(
                markerBuilder: (context, day, evts) {
                  if (evts.isEmpty) return const SizedBox.shrink();
                  return Positioned(
                    bottom: 4,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: _buildDots(evts),
                    ),
                  );
                },
              ),
            ),
          ),
        ), // Material

        // ── Legend ──────────────────────────────────────────────────────────
        Container(
          color: AppColors.cardBackground,
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
          child: const Row(
            children: [
              _LegendDot(color: AppColors.appleGreen, label: 'Collection'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.appleOrange, label: 'Sourcing'),
              SizedBox(width: 16),
              _LegendDot(color: AppColors.appleRed, label: 'Both'),
            ],
          ),
        ),

        Container(height: 1, color: AppColors.appleSecondary),

        // ── Selected day plans  OR  month events list ────────────────────────
        Expanded(
          child: selectedDay != null
              ? _SelectedDayPlansList(
                  date: selectedDay!,
                  plans: plansForDay(selectedDay!),
                  onUpdateTap: onTourPlanUpdateTap,
                  onViewTap: onTourPlanViewTap,
                  onViewFullDay: onViewFullDay,
                  submittedPlanIds: submittedPlanIds,
                  canSubmitDcr: canSubmitDcr,
                  isSubmitting: isSubmitting,
                  onFinalDcrSubmit: onFinalDcrSubmit,
                )
              : _MonthEventsList(
                  events: events,
                  onDayTap: onDaySelected,
                ),
        ),
      ],
    );
  }
}

// ── Legend dot ────────────────────────────────────────────────────────────────

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

// ── Selected day plans list ────────────────────────────────────────────────────

class _SelectedDayPlansList extends StatelessWidget {
  final DateTime date;
  final List<TourPlanModel> plans;
  final ValueChanged<TourPlanModel> onUpdateTap;
  final ValueChanged<TourPlanModel> onViewTap;
  final VoidCallback onViewFullDay;
  final Set<String> submittedPlanIds;
  final bool canSubmitDcr;
  final bool isSubmitting;
  final VoidCallback onFinalDcrSubmit;

  const _SelectedDayPlansList({
    required this.date,
    required this.plans,
    required this.onUpdateTap,
    required this.onViewTap,
    required this.onViewFullDay,
    required this.submittedPlanIds,
    required this.canSubmitDcr,
    required this.isSubmitting,
    required this.onFinalDcrSubmit,
  });

  bool get _isToday => isSameDay(date, DateTime.now());

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEEE, d MMMM').format(date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Date header row ──────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateLabel,
                      style: AppTypography.subheadline.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      plans.isEmpty
                          ? 'No tour plans assigned'
                          : '${plans.length} tour plan${plans.length > 1 ? "s" : ""} assigned',
                      style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onViewFullDay,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withOpacity(0.25)),
                  ),
                  child: Text(
                    'View Full Day',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        Container(height: 1, color: AppColors.appleSecondary),

        // ── DCR Submit banner ────────────────────────────────────────────────
        if (canSubmitDcr)
          GestureDetector(
            onTap: isSubmitting ? null : onFinalDcrSubmit,
            child: Container(
              width: double.infinity,
              color: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.checkmark_seal_fill, color: CupertinoColors.white, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isSubmitting ? 'Submitting DCR…' : 'Visit reports saved — tap to Submit DCR',
                      style: const TextStyle(
                        color: CupertinoColors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (isSubmitting)
                    const CupertinoActivityIndicator(color: CupertinoColors.white, radius: 8)
                  else
                    const Icon(CupertinoIcons.chevron_right, color: CupertinoColors.white, size: 14),
                ],
              ),
            ),
          ),

        // ── Plans list ───────────────────────────────────────────────────────
        if (plans.isEmpty)
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.appleGray.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(CupertinoIcons.calendar_badge_minus, size: 26, color: AppColors.appleGray),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'No Plans Assigned',
                      style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'No tour plans are assigned for this date.',
                      style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              itemCount: plans.length,
              itemBuilder: (_, i) => _TourPlanItem(
                plan: plans[i],
                isToday: _isToday,
                isReported: submittedPlanIds.contains(plans[i].id),
                onUpdate: () => onUpdateTap(plans[i]),
                onView: () => onViewTap(plans[i]),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Tour plan item card ────────────────────────────────────────────────────────

class _TourPlanItem extends StatelessWidget {
  final TourPlanModel plan;
  final bool isToday;
  final bool isReported;
  final VoidCallback onUpdate;
  final VoidCallback onView;

  const _TourPlanItem({
    required this.plan,
    required this.isToday,
    required this.isReported,
    required this.onUpdate,
    required this.onView,
  });

  Color get _typeColor {
    switch (plan.type) {
      case TourPlanType.sourcing:
        return AppColors.appleOrange;
      case TourPlanType.both:
        return AppColors.appleRed;
      case TourPlanType.collection:
        return AppColors.appleGreen;
    }
  }

  String get _typeLabel {
    switch (plan.type) {
      case TourPlanType.sourcing:
        return 'Sourcing';
      case TourPlanType.both:
        return 'Collection + Sourcing';
      case TourPlanType.collection:
        return 'Collection';
    }
  }

  String get _statusLabel {
    final s = plan.status.name;
    return s[0].toUpperCase() + s.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _typeColor.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type + status chips
            Row(
              children: [
                _TypeChip(label: _typeLabel, color: _typeColor),
                const SizedBox(width: 6),
                _TypeChip(
                  label: _statusLabel,
                  color: AppColors.primary,
                  subtle: true,
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Blood bank name
            Text(
              plan.bloodBankName.isNotEmpty ? plan.bloodBankName : plan.city,
              style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 6),

            // Meta items
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (plan.city.isNotEmpty) _MetaRow(icon: CupertinoIcons.location, text: plan.city),
                if (plan.visitTime != null) _MetaRow(icon: CupertinoIcons.clock, text: plan.visitTime!),
                if (plan.quantity != null && plan.quantity! > 0)
                  _MetaRow(icon: CupertinoIcons.drop, text: '${plan.quantity} units target'),
              ],
            ),

            if (plan.remarks != null && plan.remarks!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                plan.remarks!,
                style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 12),

            // Update / View Report button
            GestureDetector(
              onTap: isReported ? onView : onUpdate,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isReported ? AppColors.primary.withOpacity(0.10) : AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                  border: isReported ? Border.all(color: AppColors.primary.withOpacity(0.30)) : null,
                ),
                child: Text(
                  isReported ? 'View Report' : (isToday ? 'Update Report' : 'View / Update'),
                  textAlign: TextAlign.center,
                  style: AppTypography.subheadline.copyWith(
                    color: isReported ? AppColors.primary : AppColors.cardBackground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool subtle;

  const _TypeChip({required this.label, required this.color, this.subtle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: subtle ? color.withOpacity(0.10) : color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

// ── Month events list ──────────────────────────────────────────────────────────

class _MonthEventsList extends StatelessWidget {
  final Map<DateTime, List<TourPlanModel>> events;
  final void Function(DateTime selected, DateTime focused) onDayTap;

  const _MonthEventsList({required this.events, required this.onDayTap});

  @override
  Widget build(BuildContext context) {
    final sorted = events.entries.toList()..sort((a, b) => a.key.compareTo(b.key));

    if (sorted.isEmpty) {
      return SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(CupertinoIcons.calendar, size: 40, color: AppColors.appleGray),
                const SizedBox(height: 12),
                Text(
                  'No visits this month',
                  style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap any highlighted date on the calendar\nto view or update your visits.',
                  style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: sorted.length,
      itemBuilder: (_, i) {
        final day = sorted[i].key;
        final plans = sorted[i].value;

        final collCount = plans.where((p) => p.type == TourPlanType.collection).length;
        final sourCount = plans.where((p) => p.type == TourPlanType.sourcing).length;
        final bothCount = plans.where((p) => p.type == TourPlanType.both).length;

        final isToday = isSameDay(day, DateTime.now());

        return GestureDetector(
          onTap: () => onDayTap(day, day),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: isToday
                  ? Border.all(color: AppColors.primary.withOpacity(0.40), width: 1.5)
                  : Border.all(color: AppColors.appleSecondary),
              boxShadow: [
                BoxShadow(
                  color: AppColors.textPrimary.withOpacity(0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Date badge
                Container(
                  width: 44,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: isToday ? AppColors.primary.withOpacity(0.10) : AppColors.systemBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('d').format(day),
                        style: AppTypography.title3.copyWith(
                          color: isToday ? AppColors.primary : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        DateFormat('EEE').format(day).toUpperCase(),
                        style: AppTypography.caption.copyWith(
                          color: isToday ? AppColors.primary : AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${plans.length} plan${plans.length > 1 ? "s" : ""}',
                            style: AppTypography.subheadline.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (isToday) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'TODAY',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.cardBackground,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 9,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          if (collCount > 0)
                            _TypeBadge(
                              label: '$collCount Collection',
                              color: AppColors.appleGreen,
                            ),
                          if (sourCount > 0)
                            _TypeBadge(
                              label: '$sourCount Sourcing',
                              color: AppColors.appleOrange,
                            ),
                          if (bothCount > 0)
                            _TypeBadge(
                              label: '$bothCount Both',
                              color: AppColors.appleRed,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const Icon(CupertinoIcons.chevron_right, size: 14, color: AppColors.appleGray),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TypeBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _TypeBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 10,
        ),
      ),
    );
  }
}
