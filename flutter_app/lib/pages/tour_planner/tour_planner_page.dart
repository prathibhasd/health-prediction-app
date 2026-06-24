import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../../views/tour_planner/widgets/calendar_widget.dart';

/// Tour Planner entry screen.
///
/// Role-based dispatch:
///   RBE (roleId == 6) → Employee List — select agent + month → AgentCalendarPage
///   Field Agent        → Personal plan view — read-only calendar of plans
///                        assigned to them by the RBE
class TourPlannerPage extends StatefulWidget {
  const TourPlannerPage({super.key});

  @override
  State<TourPlannerPage> createState() => _TourPlannerPageState();
}

class _TourPlannerPageState extends State<TourPlannerPage> {
  bool _isRbe = false;
  bool _isSourcing = false;
  bool _initDone = false;
  Map<String, dynamic>? _user;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('pg_user');
    int roleId = 0;
    Map<String, dynamic>? user;
    if (userStr != null) {
      user = jsonDecode(userStr) as Map<String, dynamic>;
      roleId = (user['roleId'] as num?)?.toInt() ?? 0;
    }
    setState(() {
      _isRbe = roleId == 6 || roleId == 2;
      _isSourcing = roleId == 8;
      _user = user;
      _initDone = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_initDone) {
      return const Scaffold(
        body: Center(child: CupertinoActivityIndicator(radius: 14)),
      );
    }
    if (_isSourcing && _user != null) {
      return _SourcingAgentView(user: _user!);
    }
    return _isRbe ? const _ManagerView() : const _FieldAgentView();
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  MANAGER VIEW — Employee List with month/year picker
// ═════════════════════════════════════════════════════════════════════════════

class _ManagerView extends StatefulWidget {
  const _ManagerView();

  @override
  State<_ManagerView> createState() => _ManagerViewState();
}

class _ManagerViewState extends State<_ManagerView> {
  List<AgentModel> _agents = [];
  List<AgentModel> _filtered = [];
  bool _isLoading = true;
  String _search = '';
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _loadAgents();
  }

  Future<void> _loadAgents() async {
    setState(() => _isLoading = true);
    final res = await ApiService.get('/tour-plans/agents');
    if (!mounted) return;
    if (res['success'] == true) {
      final raw = res['data'];
      final list =
          (raw is List ? raw : <dynamic>[]).map((j) => AgentModel.fromJson(j as Map<String, dynamic>)).toList();
      setState(() {
        _agents = list;
        _filtered = _search.isEmpty ? list : _applySearch(list, _search);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  List<AgentModel> _applySearch(List<AgentModel> list, String q) {
    final s = q.toLowerCase();
    return list
        .where((a) =>
            a.fullName.toLowerCase().contains(s) ||
            (a.city?.toLowerCase().contains(s) ?? false) ||
            (a.state?.toLowerCase().contains(s) ?? false) ||
            a.roleName.toLowerCase().contains(s) ||
            (a.employeeId?.toLowerCase().contains(s) ?? false))
        .toList();
  }

  void _onSearch(String q) {
    setState(() {
      _search = q;
      _filtered = _applySearch(_agents, q);
    });
  }

  void _openAgentCalendar(AgentModel agent) {
    context.pushNamed(
      'agentCalendar',
      extra: {'agent': agent, 'month': _selectedMonth},
    );
  }

  void _showMonthPicker() {
    final now = DateTime.now();
    final maxDate = DateTime(now.year + 3, 12);
    DateTime temp = _selectedMonth;

    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 300,
        color: AppColors.cardBackground,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  child: const Text('Cancel', style: TextStyle(color: AppColors.danger)),
                  onPressed: () => Navigator.pop(context),
                ),
                CupertinoButton(
                  child: const Text('Done', style: TextStyle(color: AppColors.primary)),
                  onPressed: () {
                    setState(() => _selectedMonth = DateTime(temp.year, temp.month));
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.monthYear,
                initialDateTime: _selectedMonth,
                minimumDate: DateTime(now.year, now.month),
                maximumDate: maxDate,
                onDateTimeChanged: (d) => temp = d,
              ),
            ),
          ],
        ),
      ),
    );
  }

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
        title: Text(
          'Tour Planner',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: _loadAgents,
            child: const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Icon(CupertinoIcons.refresh, color: AppColors.primary, size: 20),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Month/Year picker strip ──
          GestureDetector(
            onTap: _showMonthPicker,
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0C000000),
                    blurRadius: 6,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(CupertinoIcons.calendar, size: 18, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Planning Month',
                        style: TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _monthLabel(_selectedMonth),
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Icon(CupertinoIcons.chevron_down, size: 13, color: AppColors.textTertiary),
                ],
              ),
            ),
          ),

          // ── Search bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: CupertinoSearchTextField(
              placeholder: 'Search agents by name, city...',
              onChanged: _onSearch,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
            ),
          ),

          // ── Agent count label ──
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(
                '${_filtered.length} agent${_filtered.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 12,
                  color: AppColors.textTertiary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          // ── Agent list ──
          Expanded(
            child: _isLoading
                ? const Center(child: CupertinoActivityIndicator(radius: 14))
                : _filtered.isEmpty
                    ? _AgentEmptyState(search: _search)
                    : RefreshIndicator(
                        onRefresh: _loadAgents,
                        color: AppColors.primary,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                          itemCount: _filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (_, i) => _AgentCard(
                            agent: _filtered[i],
                            selectedMonth: _selectedMonth,
                            onTap: () => _openAgentCalendar(_filtered[i]),
                          ),
                        ),
                      ),
          ),
        ],
      ),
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

// ═════════════════════════════════════════════════════════════════════════════
//  FIELD AGENT VIEW — read-only calendar of assigned plans
// ═════════════════════════════════════════════════════════════════════════════

class _FieldAgentView extends StatefulWidget {
  const _FieldAgentView();

  @override
  State<_FieldAgentView> createState() => _FieldAgentViewState();
}

class _FieldAgentViewState extends State<_FieldAgentView> {
  List<TourPlanModel> _plans = [];
  bool _isLoading = true;
  String? _error;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    // Without agentId param, the backend returns the logged-in agent's own plans
    final res = await ApiService.get('/tour-plans', queryParams: {
      'month': _focusedDay.month.toString(),
      'year': _focusedDay.year.toString(),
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

  List<TourPlanModel> get _dayPlans {
    if (_selectedDay == null) return [];
    return _plans
        .where((p) =>
            p.date.year == _selectedDay!.year && p.date.month == _selectedDay!.month && p.date.day == _selectedDay!.day)
        .toList();
  }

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
        title: Text(
          'My Tour Plans',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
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
              onPageChanged: (focused) {
                setState(() => _focusedDay = focused);
                _loadPlans(); // reload for the new month
              },
            ),
          ),
        ),

        // ── Day section header ──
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

        // ── Plan cards (read-only) ──
        if (_dayPlans.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => _PlanCard(plan: _dayPlans[i]),
                childCount: _dayPlans.length,
              ),
            ),
          )
        else if (_selectedDay == null)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(CupertinoIcons.map, size: 26, color: AppColors.primary),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _plans.isEmpty ? 'No plans this month' : 'Tap a date to view plans',
                    style: AppTypography.footnote.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (_plans.isEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Your manager will assign tour plans to you.',
                      style: AppTypography.footnote.copyWith(
                        color: AppColors.textTertiary,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
//  SOURCING AGENT VIEW — Create own tour plans
// ═════════════════════════════════════════════════════════════════════════════

class _SourcingAgentView extends StatefulWidget {
  final Map<String, dynamic> user;
  const _SourcingAgentView({required this.user});

  @override
  State<_SourcingAgentView> createState() => _SourcingAgentViewState();
}

class _SourcingAgentViewState extends State<_SourcingAgentView> {
  late AgentModel _currentAgent;

  @override
  void initState() {
    super.initState();
    // Convert current user to AgentModel
    _currentAgent = AgentModel(
      id: widget.user['id'] as int? ?? 0,
      fullName: widget.user['full_name'] as String? ?? 'Agent',
      username: widget.user['username'] as String? ?? '',
      roleName: widget.user['role_name'] as String? ?? 'Sourcing Agent',
      roleId: 8,
      employeeId: widget.user['employee_id'],
      city: widget.user['city'],
      state: null,
    );
  }

  void _openAgentCalendar() {
    context.pushNamed(
      'agentCalendar',
      extra: {'agent': _currentAgent, 'month': DateTime.now()},
    );
  }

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
        title: Text(
          'Create Tour Plan',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Agent card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(CupertinoIcons.person_fill, color: AppColors.primary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentAgent.fullName,
                          style: AppTypography.headline.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          _currentAgent.roleName,
                          style: AppTypography.footnote.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Create plan button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _openAgentCalendar,
                icon: const Icon(CupertinoIcons.calendar_badge_plus, color: Colors.white),
                label: const Text('Create Tour Plan for This Month'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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

// ═════════════════════════════════════════════════════════════════════════════
//  SHARED WIDGETS
// ═════════════════════════════════════════════════════════════════════════════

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
            'Monthly Plan Status: ',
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

// ── Read-only Plan Card (field agent) ─────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final TourPlanModel plan;
  const _PlanCard({required this.plan});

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
                      // Title + status chip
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
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Type badge + city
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
                            Flexible(
                              child: Text(
                                plan.city,
                                style: const TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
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
                            if (plan.quantity != null) ...[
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
                        const SizedBox(height: 6),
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

// ── Agent Card (manager view) ─────────────────────────────────────────────────

class _AgentCard extends StatelessWidget {
  final AgentModel agent;
  final DateTime selectedMonth;
  final VoidCallback onTap;

  const _AgentCard({
    required this.agent,
    required this.selectedMonth,
    required this.onTap,
  });

  Color get _roleColor {
    switch (agent.roleId) {
      case 8:
        return AppColors.primary;
      case 9:
        return const Color(0xFF27AE60);
      case 11:
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(13),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            _Avatar(agent: agent, roleColor: _roleColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    agent.fullName,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _roleColor.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          agent.roleName,
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _roleColor,
                          ),
                        ),
                      ),
                      if (_locationLabel(agent).isNotEmpty) ...[
                        const SizedBox(width: 6),
                        const Icon(CupertinoIcons.location, size: 11, color: AppColors.textTertiary),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            _locationLabel(agent),
                            style: const TextStyle(
                              fontFamily: '.SF Pro Text',
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (agent.employeeId != null)
                  Text(
                    agent.employeeId!,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                const SizedBox(height: 4),
                const Icon(CupertinoIcons.chevron_right, size: 14, color: AppColors.textTertiary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _locationLabel(AgentModel a) {
    final parts = <String>[
      if (a.city != null && a.city!.isNotEmpty) a.city!,
      if (a.state != null && a.state!.isNotEmpty) a.state!,
    ];
    return parts.join(', ');
  }
}

// ── Avatar ────────────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final AgentModel agent;
  final Color roleColor;
  const _Avatar({required this.agent, required this.roleColor});

  @override
  Widget build(BuildContext context) {
    if (agent.profilePictureUrl != null && agent.profilePictureUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          agent.profilePictureUrl!,
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _InitialAvatar(agent: agent, roleColor: roleColor),
        ),
      );
    }
    return _InitialAvatar(agent: agent, roleColor: roleColor);
  }
}

class _InitialAvatar extends StatelessWidget {
  final AgentModel agent;
  final Color roleColor;
  const _InitialAvatar({required this.agent, required this.roleColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: roleColor.withOpacity(0.12),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          agent.fullName.isNotEmpty ? agent.fullName[0].toUpperCase() : '?',
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: roleColor,
          ),
        ),
      ),
    );
  }
}

// ── Agent empty state ─────────────────────────────────────────────────────────

class _AgentEmptyState extends StatelessWidget {
  final String search;
  const _AgentEmptyState({required this.search});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(CupertinoIcons.person_2, size: 30, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(
              search.isEmpty ? 'No agents found' : 'No results for "$search"',
              style: AppTypography.headline.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              search.isEmpty ? 'No collecting agents are assigned to you.' : 'Try a different name or city.',
              style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error state ───────────────────────────────────────────────────────────────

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
