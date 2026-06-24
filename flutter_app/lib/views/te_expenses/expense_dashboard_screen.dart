// ─────────────────────────────────────────────────────────────────────────────
// ExpenseDashboardScreen — T&E Expense Dashboard
//
// Layout:
//   AppBar (title + month subtitle, white, no elevation, month nav chevrons)
//   ↳ CountdownBanner  (orange, shown when today.day ≤ 5 in current month)
//   ↳ MonthLockedBanner (red, shown when today.day > 5 AND claims exist)
//   ↳ SummaryRow       (3 metric tiles: Submitted / Pending / Processed)
//   ↳ "Recent Claims" section header + "View All"
//   ↳ ListView<ExpenseClaimCard> or EmptyState
//   FAB (+) → DateZonePickerScreen
//   BottomNavBar  (Dashboard | Expenses★ | Profile)
//
// State: ExpenseDashboardNotifier (ChangeNotifier) — loading / loaded / error
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/air_travel_model.dart';
import '../../models/expense_month_summary.dart';
import '../../models/te_claim_model.dart';
import 'air_ticket_confirmation_screen.dart';
import 'air_travel_request_screen.dart';
import 'date_zone_picker_screen.dart';
import 'expense_dashboard_notifier.dart';
import '../../services/air_ticket_service.dart';
import 'multi_city_vehicle_form_screen.dart';
import 'team_engagement_claim_screen.dart';
import 'te_expense_widgets.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface = Colors.white;
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kAmber = Color(0xFFF59E0B);
const Color _kGreen = Color(0xFF10B981);
const Color _kSubText = Color(0xFF6B7280);
const Color _kText = Color(0xFF111827);
const Color _kRed = Color(0xFFEF4444);
const Color _kOrange = Color(0xFFF97316);
const double _kRadius = 8;

// ─────────────────────────────────────────────────────────────────────────────
// ExpenseDashboardScreen
// ─────────────────────────────────────────────────────────────────────────────

class ExpenseDashboardScreen extends StatefulWidget {
  const ExpenseDashboardScreen({super.key});

  @override
  State<ExpenseDashboardScreen> createState() => _ExpenseDashboardScreenState();
}

class _ExpenseDashboardScreenState extends State<ExpenseDashboardScreen> {
  late final ExpenseDashboardNotifier _notifier;
  int _navIndex = 1; // Expenses tab

  @override
  void initState() {
    super.initState();
    _notifier = ExpenseDashboardNotifier();
    _notifier.addListener(_onStateChange);
    _notifier.init();
  }

  @override
  void dispose() {
    _notifier.removeListener(_onStateChange);
    _notifier.dispose();
    super.dispose();
  }

  void _onStateChange() {
    if (!mounted) return;
    final state = _notifier.state;
    // Show a SnackBar only for network errors (not initial load errors)
    if (state is ExpenseDashboardError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(state.message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _kRed,
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _notifier.refresh,
          ),
        ));
      });
    }
    setState(() {});
  }

  void _onNavTap(int index) {
    setState(() => _navIndex = index);
    switch (index) {
      case 0:
        context.goNamed('dashboard');
      case 2:
        context.goNamed('profile');
      default:
        break;
    }
  }

  Future<void> _openAddClaim() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const DateZonePickerScreen()),
    );
    _notifier.refresh();
  }

  void _openAllClaims() => context.goNamed('teExpenses');

  void _openDetail(TeClaimModel claim) {
    context.goNamed(
      'claimStatus',
      pathParameters: {'claimId': claim.id.toString()},
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return AppBar(
      backgroundColor: _kSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'My Expenses',
            style: tt.titleLarge?.copyWith(
              color: _kText,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          Text(
            DateFormat('MMMM yyyy').format(_notifier.month),
            style: tt.bodySmall?.copyWith(color: _kSubText, fontSize: 13),
          ),
        ],
      ),
      actions: [
        _MonthNavButton(
          icon: Icons.chevron_left,
          onTap: _notifier.previousMonth,
        ),
        _MonthNavButton(
          icon: Icons.chevron_right,
          enabled: _notifier.canGoNext,
          onTap: _notifier.nextMonth,
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = _notifier.state;

    return Scaffold(
      backgroundColor: _kBackground,
      appBar: _buildAppBar(context),
      body: RefreshIndicator(
        color: _kPrimary,
        onRefresh: _notifier.refresh,
        child: switch (state) {
          ExpenseDashboardLoading() => const _LoadingState(),
          ExpenseDashboardError() => _ErrorState(
              message: state.message,
              onRetry: _notifier.refresh,
            ),
          ExpenseDashboardLoaded() => _LoadedBody(
              summary: state.summary,
              isMonthLocked: _notifier.isMonthLocked,
              daysLeft: _notifier.daysUntilDeadline,
              userRoleId: _notifier.user?.roleId ?? 0,
              onCardTap: _openDetail,
              onViewAll: _openAllClaims,
              onAdd: _openAddClaim,
            ),
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        elevation: 3,
        onPressed: _openAddClaim,
        child: const Icon(Icons.add, size: 28),
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _navIndex,
        onTap: _onNavTap,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Loaded body — all content when data is available
// ─────────────────────────────────────────────────────────────────────────────

class _LoadedBody extends StatelessWidget {
  final ExpenseMonthSummary summary;
  final bool isMonthLocked;
  final int? daysLeft; // null = past deadline
  final int userRoleId;
  final void Function(TeClaimModel) onCardTap;
  final VoidCallback onViewAll;
  final VoidCallback onAdd;

  const _LoadedBody({
    required this.summary,
    required this.isMonthLocked,
    required this.daysLeft,
    required this.userRoleId,
    required this.onCardTap,
    required this.onViewAll,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) => CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Countdown banner (shown when daysLeft is not null, i.e. ≤ 5th)
          if (daysLeft != null)
            SliverToBoxAdapter(
              child: _CountdownBanner(daysLeft: daysLeft!),
            ),

          // Month-locked banner (after 5th AND claims exist)
          if (isMonthLocked && !summary.isEmpty)
            const SliverToBoxAdapter(child: _MonthLockedBanner()),

          // Summary row
          SliverToBoxAdapter(
            child: _SummaryRow(
              submitted: summary.submittedAmount,
              pending: summary.pendingAmount,
              processed: summary.processedAmount,
            ),
          ),

          // Section header
          SliverToBoxAdapter(
            child: _SectionHeader(
              title: 'Recent Claims',
              onViewAll: summary.recentClaims.isNotEmpty ? onViewAll : null,
            ),
          ),

          // Claims list or empty state
          if (summary.recentClaims.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: _EmptyState(onAdd: onAdd),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ExpenseClaimCard(
                      claim: summary.recentClaims[i],
                      onTap: () => onCardTap(summary.recentClaims[i]),
                    ),
                  ),
                  childCount: summary.recentClaims.length,
                ),
              ),
            ),

          // Air travel section (only for users eligible to request air travel)
          if (userRoleId >= 3)
            const SliverToBoxAdapter(child: _AirTravelSection()),

          // Special claims — Team Engagement + Multi-City Vehicle (Manager+)
          if (const [1, 2, 3, 18, 19].contains(userRoleId))
            const SliverToBoxAdapter(child: _SpecialClaimsSection()),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// CountdownBanner
// ─────────────────────────────────────────────────────────────────────────────

class _CountdownBanner extends StatelessWidget {
  final int daysLeft;
  const _CountdownBanner({required this.daysLeft});

  @override
  Widget build(BuildContext context) {
    final isDeadline = daysLeft == 0;
    final bg = isDeadline ? _kRed : _kOrange;
    final tt = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: bg.withOpacity(0.30),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.20),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.access_time_rounded,
                color: Colors.white, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDeadline
                      ? 'Submit today — deadline is today!'
                      : '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} left to submit',
                  style: tt.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Submit your claims before month-end cutoff',
                  style: tt.bodySmall?.copyWith(
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MonthLockedBanner
// ─────────────────────────────────────────────────────────────────────────────

class _MonthLockedBanner extends StatelessWidget {
  const _MonthLockedBanner();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _kRed.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kRed.withOpacity(0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lock_clock_rounded, size: 18, color: _kRed),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Month closed',
                    style: tt.bodySmall
                        ?.copyWith(color: _kRed, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                    'Submission window has passed. '
                    'Contact COO for late submission.',
                    style: tt.bodySmall?.copyWith(
                        color: _kRed.withOpacity(0.85), height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SummaryRow — 3 metric tiles
// ─────────────────────────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final double submitted;
  final double pending;
  final double processed;

  const _SummaryRow({
    required this.submitted,
    required this.pending,
    required this.processed,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Row(
          children: [
            _MetricTile(
                label: 'Submitted', amount: submitted, accentColor: _kPrimary),
            const SizedBox(width: 10),
            _MetricTile(
                label: 'Pending', amount: pending, accentColor: _kAmber),
            const SizedBox(width: 10),
            _MetricTile(
                label: 'Processed', amount: processed, accentColor: _kGreen),
          ],
        ),
      );
}

class _MetricTile extends StatelessWidget {
  final String label;
  final double amount;
  final Color accentColor;

  const _MetricTile({
    required this.label,
    required this.amount,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'en_IN');
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration:
                  BoxDecoration(color: accentColor, shape: BoxShape.circle),
            ),
            const SizedBox(height: 8),
            Text(
              '₹${fmt.format(amount)}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: _kText,
                height: 1.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: _kSubText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section header
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onViewAll;

  const _SectionHeader({required this.title, this.onViewAll});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 8, 8),
      child: Row(
        children: [
          Text(title,
              style: tt.titleMedium
                  ?.copyWith(color: _kText, fontWeight: FontWeight.w700)),
          const Spacer(),
          if (onViewAll != null)
            TextButton(
              onPressed: onViewAll,
              style: TextButton.styleFrom(
                foregroundColor: _kPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: tt.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              child: const Text('View All'),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ExpenseClaimCard  (public — also usable from AllClaimsScreen)
// ─────────────────────────────────────────────────────────────────────────────

class ExpenseClaimCard extends StatelessWidget {
  final TeClaimModel claim;
  final VoidCallback? onTap;

  const ExpenseClaimCard({super.key, required this.claim, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final fmt = NumberFormat('#,##0.00', 'en_IN');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: date | zone badge | status chip
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('d MMM').format(claim.claimDate),
                      style: tt.titleMedium?.copyWith(
                        color: _kText,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      DateFormat('yyyy').format(claim.claimDate),
                      style: tt.bodySmall?.copyWith(color: _kSubText),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                ZoneBadge(zone: claim.zone),
                const SizedBox(width: 8),
                _ReviewPill(prefix: 'Mgr', status: claim.managerStatus),
                const SizedBox(width: 4),
                _ReviewPill(prefix: 'CA', status: claim.caStatus),
                const Spacer(),
                StatusChip(status: claim.status),
              ],
            ),

            // Description
            if (claim.description != null && claim.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                claim.description!,
                style: tt.bodySmall?.copyWith(color: _kSubText),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            // Breakdown chips
            if (_hasBreakdown) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (claim.food > 0) _BreakdownChip('Food', claim.food, fmt),
                  if (claim.convention > 0)
                    _BreakdownChip('Convention', claim.convention, fmt),
                  if (claim.telFax > 0)
                    _BreakdownChip('Tel/Fax', claim.telFax, fmt),
                  if (claim.lodging > 0)
                    _BreakdownChip('Lodging', claim.lodging, fmt),
                  if (claim.sundry > 0)
                    _BreakdownChip('Sundry', claim.sundry, fmt),
                ],
              ),
            ],

            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 0.5, color: _kBorder),
            const SizedBox(height: 10),

            // Bottom row: bill badge | amount
            Row(
              children: [
                if (claim.billAvailable)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _kGreen.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kGreen.withOpacity(0.30)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long_rounded,
                            size: 12, color: _kGreen),
                        SizedBox(width: 4),
                        Text('Bill attached',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _kGreen,
                            )),
                      ],
                    ),
                  ),
                const Spacer(),
                Text(
                  '₹${fmt.format(claim.amount)}',
                  style: tt.titleMedium?.copyWith(
                    color: _kPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),

            // Rejection remark
            if (claim.isRejected && claim.rejectionRemarks != null) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _kRed.withOpacity(0.20)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 14, color: _kRed),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        claim.rejectionRemarks!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: _kRed,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool get _hasBreakdown =>
      claim.food > 0 ||
      claim.convention > 0 ||
      claim.telFax > 0 ||
      claim.lodging > 0 ||
      claim.sundry > 0;
}

// ─────────────────────────────────────────────────────────────────────────────
// Breakdown chip (private)
// ─────────────────────────────────────────────────────────────────────────────

class _BreakdownChip extends StatelessWidget {
  final String label;
  final double amount;
  final NumberFormat fmt;

  const _BreakdownChip(this.label, this.amount, this.fmt);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '$label ₹${fmt.format(amount)}',
          style: const TextStyle(
            fontSize: 11,
            color: _kSubText,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: _kPrimary.withOpacity(0.06),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 64, color: _kPrimary.withOpacity(0.25)),
                  Positioned(
                    bottom: 20,
                    right: 20,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _kPrimary.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.add,
                          size: 18, color: _kPrimary.withOpacity(0.60)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('No expenses this month',
                style: tt.titleMedium
                    ?.copyWith(color: _kText, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'Submit your travel & entertainment\nclaims to get reimbursed.',
              style: tt.bodySmall?.copyWith(color: _kSubText, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: onAdd,
              style: OutlinedButton.styleFrom(
                foregroundColor: _kPrimary,
                side: const BorderSide(color: _kPrimary, width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: Text('Add Expense',
                  style: tt.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600, color: _kPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Loading skeleton
// ─────────────────────────────────────────────────────────────────────────────

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: List.generate(
                3,
                (_) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.only(right: 10),
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(_kRadius),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
          const CircularProgressIndicator(color: _kPrimary, strokeWidth: 2.5),
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Error state
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: _kRed),
            const SizedBox(height: 16),
            Text(message,
                style: tt.bodyMedium?.copyWith(color: _kSubText),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(backgroundColor: _kPrimary),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom navigation bar
// ─────────────────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) => NavigationBar(
        backgroundColor: _kSurface,
        indicatorColor: _kPrimary.withOpacity(0.12),
        selectedIndex: currentIndex,
        onDestinationSelected: onTap,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: _kPrimary),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded, color: _kPrimary),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: _kPrimary),
            label: 'Profile',
          ),
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Month nav button
// ─────────────────────────────────────────────────────────────────────────────

class _MonthNavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  const _MonthNavButton({
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) => IconButton(
        icon: Icon(icon, size: 22, color: enabled ? _kSubText : _kBorder),
        splashRadius: 20,
        onPressed: enabled ? onTap : null,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Air Travel Section
// ─────────────────────────────────────────────────────────────────────────────

class _AirTravelSection extends StatefulWidget {
  const _AirTravelSection();

  @override
  State<_AirTravelSection> createState() => _AirTravelSectionState();
}

class _AirTravelSectionState extends State<_AirTravelSection> {
  List<AirTravelRequest> _requests = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await AirTicketService.getRequests();
      if (!mounted) return;
      setState(() {
        _requests = res;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _newRequest() async {
    final res = await context.pushNamed('addAirTicketRequest');
    if (res == true) _load();
  }

  void _openRequest(AirTravelRequest req) {
    context.pushNamed('airTicketRequestDetail', pathParameters: {'id': req.id.toString()}).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 8, 8),
          child: Row(children: [
            const Text('Air Travel',
                style: TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: _kText)),
            const Spacer(),
            TextButton.icon(
              onPressed: _newRequest,
              icon: const Icon(Icons.flight_takeoff_rounded, size: 16),
              label: const Text('New Request'),
              style: TextButton.styleFrom(
                foregroundColor: _kPrimary,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
        ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: LinearProgressIndicator(minHeight: 2),
          )
        else if (_requests.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _kSurface,
                borderRadius: BorderRadius.circular(_kRadius),
                border: Border.all(color: _kBorder),
              ),
              child: Row(children: [
                Icon(Icons.flight_outlined,
                    color: _kSubText.withOpacity(0.45), size: 28),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('No air travel requests yet.',
                      style: TextStyle(color: _kSubText, fontSize: 13)),
                ),
              ]),
            ),
          )
        else
          for (final req in _requests.take(3))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child:
                  _AirTravelCard(request: req, onTap: () => _openRequest(req)),
            ),
      ],
    );
  }
}

class _AirTravelCard extends StatelessWidget {
  final AirTravelRequest request;
  final VoidCallback onTap;
  const _AirTravelCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: _kPrimary.withOpacity(0.08), shape: BoxShape.circle),
            child: const Icon(Icons.flight_rounded, size: 20, color: _kPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.displayRoute,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _kText)),
                Text(
                  '${request.displayDate}  ·  ${request.displayId}',
                  style: const TextStyle(fontSize: 12, color: _kSubText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _AirStatusChip(status: request.status),
        ]),
      ),
    );
  }
}

class _AirStatusChip extends StatelessWidget {
  final String status;
  const _AirStatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'booked'          => ('Booked', _kGreen),
      'rejected'        => ('Rejected', _kRed),
      'pending_admin'   => ('Pending Admin', _kPrimary),
      'pending_manager' => ('Pending Manager', _kAmber),
      _                 => ('Processing', _kSubText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Special Claims Section — Team Engagement + Multi-City Vehicle
// ─────────────────────────────────────────────────────────────────────────────

class _SpecialClaimsSection extends StatelessWidget {
  const _SpecialClaimsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text('Special Claims',
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: _kText)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(
              child: _SpecialClaimCard(
                icon: Icons.groups_rounded,
                color: _kPrimary,
                label: 'Team Engagement',
                caption: '1 per quarter',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const TeamEngagementClaimScreen(),
                )),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SpecialClaimCard(
                icon: Icons.directions_car_rounded,
                color: const Color(0xFF8B5CF6),
                label: 'Multi-City Vehicle',
                caption: '1 per month',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const MultiCityVehicleFormScreen(),
                )),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

class _SpecialClaimCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String caption;
  final VoidCallback onTap;

  const _SpecialClaimCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.caption,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 10),
            Text(label,
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: _kText)),
            const SizedBox(height: 2),
            Text(caption,
                style: const TextStyle(fontSize: 11, color: _kSubText)),
          ],
        ),
      ),
    );
  }
}

class _ReviewPill extends StatelessWidget {
  final String prefix;
  final String? status;

  const _ReviewPill({required this.prefix, required this.status});

  Color get _color {
    switch (status?.toLowerCase()) {
      case 'approved':
        return _kGreen;
      case 'rejected':
        return _kRed;
      case 'flagged':
        return _kPrimary;
      case 'partially_approved':
        return Colors.purple;
      default:
        return _kAmber;
    }
  }

  String get _label {
    final s = status?.toUpperCase() ?? 'PENDING';
    return '$prefix: $s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _color.withOpacity(0.2)),
      ),
      child: Text(
        _label,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: _color,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
