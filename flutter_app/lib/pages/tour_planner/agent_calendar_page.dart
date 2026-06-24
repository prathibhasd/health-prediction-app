import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../../views/tour_planner/widgets/calendar_widget.dart';

/// Calendar view for a specific agent's tour plans in a given month.
/// Manager can:
///   - View plans for each day
///   - Delete a plan (only today/future, status == pending)
///   - Add a tour plan via orange FAB (today/future dates only)
class AgentCalendarPage extends StatefulWidget {
  final AgentModel agent;
  final DateTime month; // year + month, day is ignored

  const AgentCalendarPage({
    super.key,
    required this.agent,
    required this.month,
  });

  @override
  State<AgentCalendarPage> createState() => _AgentCalendarPageState();
}

class _AgentCalendarPageState extends State<AgentCalendarPage> {
  List<TourPlanModel> _plans = [];
  bool _isLoading = true;
  String? _error;
  DateTime _focusedDay;
  DateTime? _selectedDay;

  _AgentCalendarPageState() : _focusedDay = DateTime.now();

  @override
  void initState() {
    super.initState();
    _focusedDay = DateTime(widget.month.year, widget.month.month, 1);
    _loadPlans();
  }

  // ── API ───────────────────────────────────────────────────────────────────

  Future<void> _loadPlans() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final res = await ApiService.get('/tour-plans', queryParams: {
      'agentId': widget.agent.id.toString(),
      'month': widget.month.month.toString(),
      'year': widget.month.year.toString(),
    });
    if (!mounted) return;
    if (res['success'] == true) {
      final list = (res['data'] as List? ?? []).map((j) => TourPlanModel.fromJson(j as Map<String, dynamic>)).toList();
      setState(() {
        _plans = list;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Failed to load plans';
        _isLoading = false;
      });
    }
  }

  Future<void> _deletePlan(TourPlanModel plan) async {
    final confirmed = await _confirmDelete(plan);
    if (!confirmed) return;

    final res = await ApiService.delete('/tour-plans/${plan.id}');
    if (!mounted) return;
    if (res['success'] == true) {
      await _loadPlans();
      if (mounted) {
        _showSnack('Tour plan deleted.');
      }
    } else {
      _showSnack(res['error']?.toString() ?? 'Failed to delete plan', isError: true);
    }
  }

  Future<void> _acceptPlan(TourPlanModel plan) async {
    final res = await ApiService.patch('/tour-plans/${plan.id}/accept', {});
    if (!mounted) return;
    if (res['success'] == true) {
      await _loadPlans();
      if (mounted) {
        _showSnack('Tour plan accepted.');
      }
    } else {
      _showSnack(res['error']?.toString() ?? 'Failed to accept plan', isError: true);
    }
  }

  Future<void> _rejectPlan(TourPlanModel plan) async {
    final remarks = await _getRejectRemarks();
    if (remarks == null) return;
    if (remarks.trim().isEmpty) {
      _showSnack('Please enter rejection remarks', isError: true);
      return;
    }

    final res = await ApiService.patch(
      '/tour-plans/${plan.id}/reject',
      {'remarks': remarks.trim()},
    );
    if (!mounted) return;
    if (res['success'] == true) {
      await _loadPlans();
      if (mounted) {
        _showSnack('Tour plan rejected.');
      }
    } else {
      _showSnack(res['error']?.toString() ?? 'Failed to reject plan', isError: true);
    }
  }

  Future<String?> _getRejectRemarks() async {
    String remarks = '';
    return await showCupertinoDialog<String?>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Reject Tour Plan'),
        content: Column(
          children: [
            const SizedBox(height: 8),
            const Text('Please provide rejection remarks:'),
            const SizedBox(height: 12),
            CupertinoTextField(
              placeholder: 'Enter rejection remarks...',
              onChanged: (val) => remarks = val,
              maxLines: 3,
              minLines: 2,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.separator),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, remarks),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(TourPlanModel plan) async {
    return await showCupertinoDialog<bool>(
          context: context,
          builder: (_) => CupertinoAlertDialog(
            title: const Text('Delete Tour Plan'),
            content: Text('Delete the plan for ${DateFormat('d MMM yyyy').format(plan.date)}? This cannot be undone.'),
            actions: [
              CupertinoDialogAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.danger : AppColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  void _navigateToAddPlan(TourPlanType planType) {
    // If agent is a "both agent" (role 11), show dialog to select plan type
    if (widget.agent.roleId == 11) {
      _showPlanTypeDialog();
      return;
    }

    final date = _selectedDay ?? DateTime.now();
    final routeName = planType == TourPlanType.sourcing ? 'addSourcingTourPlan' : 'addTourPlan';
    context.pushNamed(
      routeName,
      extra: {'agent': widget.agent, 'date': date},
    ).then((_) => _loadPlans());
  }

  void _showPlanTypeDialog() {
    final date = _selectedDay ?? DateTime.now();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Text(
          'Select Plan Type',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        content: Text(
          'This agent can handle both collection and sourcing. Which type would you like to create?',
          style: AppTypography.footnote.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.pushNamed(
                'addTourPlan',
                extra: {'agent': widget.agent, 'date': date},
              ).then((_) => _loadPlans());
            },
            child: const Text(
              'Collection',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              context.pushNamed(
                'addSourcingTourPlan',
                extra: {'agent': widget.agent, 'date': date},
              ).then((_) => _loadPlans());
            },
            child: const Text(
              'Sourcing',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Computed ─────────────────────────────────────────────────────────────

  List<TourPlanModel> get _dayPlans {
    if (_selectedDay == null) return [];
    return _plans.where((p) => isSameDay(p.date, _selectedDay!)).toList();
  }

  /// Derive overall monthly plan submission status from individual plan statuses.
  TourPlanStatus get _monthlyStatus {
    if (_plans.isEmpty) return TourPlanStatus.pending;
    if (_plans.any((p) => p.status == TourPlanStatus.rejected)) {
      return TourPlanStatus.rejected;
    }
    if (_plans.any((p) => p.status == TourPlanStatus.accepted || p.status == TourPlanStatus.approved)) {
      return TourPlanStatus.accepted;
    }
    if (_plans.any((p) => p.status == TourPlanStatus.submitted)) {
      return TourPlanStatus.submitted;
    }
    return TourPlanStatus.pending;
  }

  bool get _canAddOnSelectedDay {
    if (_selectedDay == null) return false;
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final sel = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
    return !sel.isBefore(today);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.chevron_left_rounded, color: AppColors.primary, size: 28),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.agent.fullName,
              style: AppTypography.headline.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            Text(
              _monthLabel(widget.month),
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          GestureDetector(
            onTap: _loadPlans,
            child: const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(CupertinoIcons.refresh, color: AppColors.primary, size: 20),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CupertinoActivityIndicator(radius: 14))
          : _error != null
              ? _ErrorState(error: _error!, onRetry: _loadPlans)
              : _buildBody(),
      floatingActionButton: _canAddOnSelectedDay
          ? _AddFab(
              agent: widget.agent,
              onAddCollection: () => _navigateToAddPlan(TourPlanType.collection),
              onAddSourcing: () => _navigateToAddPlan(TourPlanType.sourcing))
          : null,
    );
  }

  Widget _buildBody() {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // ── Monthly TP status banner ──
        if (_plans.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _MonthlyStatusBanner(status: _monthlyStatus),
            ),
          ),

        // ── Calendar ──
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: TourCalendarWidget(
              focusedDay: _focusedDay,
              selectedDay: _selectedDay,
              allPlans: _plans,
              onDaySelected: (sel, focused) => setState(() {
                _selectedDay = sel;
                _focusedDay = focused;
              }),
              onPageChanged: (focused) => setState(() => _focusedDay = focused),
            ),
          ),
        ),

        // ── Day header ──
        if (_selectedDay != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
              child: Row(
                children: [
                  Text(
                    _dayPlans.isEmpty
                        ? 'No plans on ${DateFormat('EEE, d MMM').format(_selectedDay!)}'
                        : 'Plans — ${DateFormat('EEE, d MMM').format(_selectedDay!)}',
                    style: AppTypography.footnote.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (_dayPlans.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_dayPlans.length}',
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

        // ── Plan cards for selected day ──
        if (_dayPlans.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => _PlanCard(
                  plan: _dayPlans[i],
                  onDelete: _canAddOnSelectedDay ? () => _deletePlan(_dayPlans[i]) : null,
                  onAccept: _dayPlans[i].availableActions.contains(PlanAction.accept)
                      ? () => _acceptPlan(_dayPlans[i])
                      : null,
                  onReject: _dayPlans[i].availableActions.contains(PlanAction.reject)
                      ? () => _rejectPlan(_dayPlans[i])
                      : null,
                ),
                childCount: _dayPlans.length,
              ),
            ),
          )
        else if (_selectedDay == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Text(
                'Tap a date to view or add plans.',
                style: AppTypography.footnote.copyWith(color: AppColors.textTertiary),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  String _monthLabel(DateTime d) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[d.month - 1]} ${d.year}';
  }
}

// ── Monthly Status Banner ─────────────────────────────────────────────────────

class _MonthlyStatusBanner extends StatelessWidget {
  final TourPlanStatus status;
  const _MonthlyStatusBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = _attrs(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.checkmark_seal, size: 15, color: color),
          const SizedBox(width: 8),
          const Text(
            'Monthly Tour Plan Status: ',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  (String, Color, Color) _attrs(TourPlanStatus s) {
    switch (s) {
      case TourPlanStatus.submitted:
        return ('Submitted', AppColors.danger, AppColors.danger.withOpacity(0.06));
      case TourPlanStatus.accepted:
      case TourPlanStatus.approved:
        return ('Accepted', AppColors.success, AppColors.success.withOpacity(0.06));
      case TourPlanStatus.rejected:
        return ('Rejected', AppColors.danger, AppColors.danger.withOpacity(0.06));
      default:
        return ('Pending', const Color(0xFFFFBF00), const Color(0xFFFFBF00).withOpacity(0.08));
    }
  }
}

// ── Plan Card ─────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final TourPlanModel plan;
  final VoidCallback? onDelete;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  const _PlanCard({
    required this.plan,
    this.onDelete,
    this.onAccept,
    this.onReject,
  });

  Color get _typeColor {
    switch (plan.type) {
      case TourPlanType.collection:
        return AppColors.success;
      case TourPlanType.sourcing:
        return AppColors.warning;
      case TourPlanType.both:
        return AppColors.danger;
    }
  }

  String get _typeLabel {
    switch (plan.type) {
      case TourPlanType.collection:
        return 'Collection';
      case TourPlanType.sourcing:
        return 'Sourcing';
      case TourPlanType.both:
        return 'Both';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Colored left bar
              Container(width: 4, color: _typeColor),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: title + status chip + delete
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              plan.bloodBankName.isNotEmpty ? plan.bloodBankName : plan.city,
                              style: AppTypography.subheadline.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(status: plan.status),
                          if (onDelete != null && plan.availableActions.contains(PlanAction.delete)) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: onDelete,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: AppColors.danger.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: const Icon(CupertinoIcons.trash, size: 14, color: AppColors.danger),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Type + city
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: _typeColor.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _typeLabel,
                              style: TextStyle(
                                fontFamily: '.SF Pro Text',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _typeColor,
                              ),
                            ),
                          ),
                          if (plan.city.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            const Icon(CupertinoIcons.location, size: 11, color: AppColors.textTertiary),
                            const SizedBox(width: 2),
                            Text(
                              plan.city,
                              style: const TextStyle(
                                fontFamily: '.SF Pro Text',
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Visit time + quantity
                      if (plan.visitTime != null || plan.quantity != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (plan.visitTime != null) ...[
                              const Icon(CupertinoIcons.clock, size: 11, color: AppColors.textTertiary),
                              const SizedBox(width: 3),
                              Text(plan.visitTime!,
                                  style: const TextStyle(
                                    fontFamily: '.SF Pro Text',
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  )),
                              const SizedBox(width: 10),
                            ],
                            if (plan.quantity != null && plan.type == TourPlanType.collection) ...[
                              const Icon(CupertinoIcons.bag, size: 11, color: AppColors.textTertiary),
                              const SizedBox(width: 3),
                              Text('${plan.quantity} bags',
                                  style: const TextStyle(
                                    fontFamily: '.SF Pro Text',
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  )),
                            ],
                          ],
                        ),
                      ],

                      // Remarks
                      if (plan.remarks != null && plan.remarks!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          plan.remarks!,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],

                      // Pending documents
                      if (plan.pendingDocuments.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: plan.pendingDocuments
                              .map((d) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(d.name,
                                        style: const TextStyle(
                                          fontFamily: '.SF Pro Text',
                                          fontSize: 11,
                                          color: AppColors.primary,
                                        )),
                                  ))
                              .toList(),
                        ),
                      ],

                      // Action buttons (accept/reject)
                      if (onAccept != null || onReject != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (onAccept != null) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: onAccept,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.success.withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.success.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          CupertinoIcons.checkmark_circle_fill,
                                          size: 13,
                                          color: AppColors.success,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Accept',
                                          style: TextStyle(
                                            fontFamily: '.SF Pro Text',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.success,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            if (onAccept != null && onReject != null) const SizedBox(width: 8),
                            if (onReject != null) ...[
                              Expanded(
                                child: GestureDetector(
                                  onTap: onReject,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.danger.withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.danger.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          CupertinoIcons.xmark_circle_fill,
                                          size: 13,
                                          color: AppColors.danger,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Reject',
                                          style: TextStyle(
                                            fontFamily: '.SF Pro Text',
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.danger,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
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

// ── Status Chip ───────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final TourPlanStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = _attrs(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  (String, Color) _attrs(TourPlanStatus s) {
    switch (s) {
      case TourPlanStatus.pending:
        return ('Pending', const Color(0xFFFFBF00));
      case TourPlanStatus.submitted:
        return ('Submitted', AppColors.danger);
      case TourPlanStatus.accepted:
      case TourPlanStatus.approved:
        return ('Accepted', AppColors.success);
      case TourPlanStatus.rejected:
        return ('Rejected', AppColors.danger);
      case TourPlanStatus.cancelled:
        return ('Cancelled', AppColors.textSecondary);
      case TourPlanStatus.draft:
        return ('Draft', AppColors.textSecondary);
      case TourPlanStatus.editRequested:
        return ('Edit Req.', AppColors.warning);
      case TourPlanStatus.collectionRequested:
        return ('Col. Req.', AppColors.purple);
    }
  }
}

// ── Add FAB ───────────────────────────────────────────────────────────────────

class _AddFab extends StatefulWidget {
  final AgentModel agent;
  final VoidCallback onAddCollection;
  final VoidCallback onAddSourcing;

  const _AddFab({
    required this.agent,
    required this.onAddCollection,
    required this.onAddSourcing,
  });

  @override
  State<_AddFab> createState() => _AddFabState();
}

class _AddFabState extends State<_AddFab> {
  bool _open = false;

  /// Determine which options to show based on agent role
  bool get _canAddCollection =>
      widget.agent.roleId == 9 ||
      widget.agent.roleId == 8 ||
      widget.agent.roleId == 11; // Collection Agent, Sourcing Agent, or Both Agent
  bool get _canAddSourcing => widget.agent.roleId == 8 || widget.agent.roleId == 11; // Sourcing Agent or Both Agent

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_open) ...[
          if (_canAddSourcing)
            _MiniAction(
              label: 'Add Sourcing',
              color: AppColors.warning,
              icon: CupertinoIcons.arrow_right_circle_fill,
              onTap: () {
                setState(() => _open = false);
                widget.onAddSourcing();
              },
            ),
          if (_canAddSourcing && _canAddCollection) const SizedBox(height: 10),
          if (_canAddCollection)
            _MiniAction(
              label: 'Add Collection',
              color: AppColors.success,
              icon: CupertinoIcons.drop_fill,
              onTap: () {
                setState(() => _open = false);
                widget.onAddCollection();
              },
            ),
          const SizedBox(height: 14),
        ],
        FloatingActionButton(
          onPressed: () => setState(() => _open = !_open),
          backgroundColor: AppColors.warning,
          elevation: 4,
          child: AnimatedRotation(
            turns: _open ? 0.125 : 0,
            duration: const Duration(milliseconds: 200),
            child: const Icon(Icons.add, color: Colors.white, size: 26),
          ),
        ),
      ],
    );
  }
}

class _MiniAction extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  const _MiniAction({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Text(label,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                )),
          ),
          const SizedBox(width: 10),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }
}

// ── Error State ───────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle, size: 40, color: AppColors.danger),
            const SizedBox(height: 12),
            Text(error,
                style: AppTypography.footnote.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text('Retry',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
