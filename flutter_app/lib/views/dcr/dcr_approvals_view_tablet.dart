import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/dcr_model.dart';
import 'widgets/dcr_approval_card.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kDarkBlue = Color(0xFF1E3A8A);
const _kMidBlue  = Color(0xFF1E6FB9);

/// Tablet layout: gradient header + month selector + search + single-col card list.
class DcrApprovalsViewTablet extends StatefulWidget {
  final List<DcrSubmission>     submissions;
  final DcrCounts               counts;
  final String?                 statusFilter;
  final String                  dateFrom;
  final String                  dateTo;
  final DcrSubmission?          selected;
  final bool                    isLoading;
  final bool                    isLoadMore;
  final bool                    isActing;
  final String?                 error;
  final bool                    isManager;
  final TextEditingController   remarksCtrl;

  final ValueChanged<String?>        onStatusChanged;
  final ValueChanged<String>         onDateFromChanged;
  final ValueChanged<String>         onDateToChanged;
  final ValueChanged<DcrSubmission>  onRowTap;
  final VoidCallback                 onClosePanel;
  final ValueChanged<int>            onApprove;
  final Function(int, String)        onReject;
  final Future<void> Function()      onRefresh;
  final VoidCallback                 onLoadMore;

  const DcrApprovalsViewTablet({
    super.key,
    required this.submissions,
    required this.counts,
    required this.statusFilter,
    required this.dateFrom,
    required this.dateTo,
    required this.selected,
    required this.isLoading,
    required this.isLoadMore,
    required this.isActing,
    required this.error,
    required this.isManager,
    required this.remarksCtrl,
    required this.onStatusChanged,
    required this.onDateFromChanged,
    required this.onDateToChanged,
    required this.onRowTap,
    required this.onClosePanel,
    required this.onApprove,
    required this.onReject,
    required this.onRefresh,
    required this.onLoadMore,
  });

  @override
  State<DcrApprovalsViewTablet> createState() => _DcrApprovalsViewTabletState();
}

class _DcrApprovalsViewTabletState extends State<DcrApprovalsViewTablet> {
  late DateTime              _month;
  late TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _month      = DateTime.now();
    _searchCtrl = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyMonth(_month);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyMonth(DateTime m) {
    final from = DateTime(m.year, m.month, 1);
    final to   = DateTime(m.year, m.month + 1, 0);
    final fmt  = DateFormat('yyyy-MM-dd');
    widget.onDateFromChanged(fmt.format(from));
    widget.onDateToChanged(fmt.format(to));
  }

  void _prevMonth() {
    setState(() => _month = DateTime(_month.year, _month.month - 1));
    _applyMonth(_month);
  }

  void _nextMonth() {
    final now = DateTime.now();
    if (!_month.isBefore(DateTime(now.year, now.month))) return;
    setState(() => _month = DateTime(_month.year, _month.month + 1));
    _applyMonth(_month);
  }

  bool get _canGoNext {
    final now = DateTime.now();
    return _month.isBefore(DateTime(now.year, now.month));
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      child: Column(
        children: [
          // ── Gradient header ───────────────────────────────────────────
          _GradientHeader(
            pendingCount: widget.counts.pending,
            month:        _month,
            onPrev:       _prevMonth,
            onNext:       _canGoNext ? _nextMonth : null,
          ),

          // ── Search bar ────────────────────────────────────────────────
          Container(
            color: AppColors.cardBackground,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
            child: CupertinoSearchTextField(
              controller:  _searchCtrl,
              placeholder: 'Search Employees',
              onChanged:   (_) {},
            ),
          ),
          Container(height: 0.5, color: AppColors.separator),

          // ── Content ───────────────────────────────────────────────────
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.isLoading && widget.submissions.isEmpty) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (widget.error != null && widget.submissions.isEmpty) {
      return _ErrorState(message: widget.error!);
    }
    if (widget.submissions.isEmpty) {
      return const _EmptyState();
    }

    return CustomScrollView(
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: widget.onRefresh),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 100),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                if (i == widget.submissions.length) {
                  return _LoadMoreTrigger(
                    isLoading: widget.isLoadMore,
                    onTrigger: widget.onLoadMore,
                  );
                }
                final dcr = widget.submissions[i];
                return DcrApprovalCard(
                  dcr:   dcr,
                  onTap: () => widget.onRowTap(dcr),
                );
              },
              childCount: widget.submissions.length + 1,
            ),
          ),
        ),
      ],
    );
  }
}

// ── _GradientHeader ───────────────────────────────────────────────────────────

class _GradientHeader extends StatelessWidget {
  final int          pendingCount;
  final DateTime     month;
  final VoidCallback  onPrev;
  final VoidCallback? onNext;

  const _GradientHeader({
    required this.pendingCount,
    required this.month,
    required this.onPrev,
    this.onNext,
  });

  static final _monthFmt = DateFormat('MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(24, top + 16, 24, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kDarkBlue, _kMidBlue],
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          // Title + badge
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DCR Approvals',
                  style: TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize:   24,
                    fontWeight: FontWeight.w700,
                    color:      CupertinoColors.white,
                  ),
                ),
                if (pendingCount > 0) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color:        CupertinoColors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$pendingCount pending',
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize:   13,
                        fontWeight: FontWeight.w600,
                        color:      CupertinoColors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Month selector pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:        CupertinoColors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CupertinoButton(
                  padding:   EdgeInsets.zero,
                  minSize:   28,
                  onPressed: onPrev,
                  child: const Icon(CupertinoIcons.chevron_left,
                      size: 16, color: CupertinoColors.white),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    _monthFmt.format(month),
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   14,
                      fontWeight: FontWeight.w600,
                      color:      CupertinoColors.white,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding:   EdgeInsets.zero,
                  minSize:   28,
                  onPressed: onNext,
                  child: Icon(CupertinoIcons.chevron_right,
                      size: 16,
                      color: onNext != null
                          ? CupertinoColors.white
                          : CupertinoColors.white.withOpacity(0.30)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── _EmptyState ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              color:        _kDarkBlue.withOpacity(0.08),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(CupertinoIcons.checkmark_seal,
                size: 36, color: _kDarkBlue),
          ),
          const SizedBox(height: 20),
          const Text(
            'No DCRs found',
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize:   18,
              fontWeight: FontWeight.w700,
              color:      AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Submitted DCRs for this period will appear here.',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize:   14,
              color:      AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

// ── _ErrorState ───────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(CupertinoIcons.exclamationmark_circle,
              size: 44, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(message,
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

// ── _LoadMoreTrigger ──────────────────────────────────────────────────────────

class _LoadMoreTrigger extends StatefulWidget {
  final bool         isLoading;
  final VoidCallback onTrigger;
  const _LoadMoreTrigger({required this.isLoading, required this.onTrigger});

  @override
  State<_LoadMoreTrigger> createState() => _LoadMoreTriggerState();
}

class _LoadMoreTriggerState extends State<_LoadMoreTrigger> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onTrigger();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isLoading) return const SizedBox(height: 16);
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(child: CupertinoActivityIndicator()),
    );
  }
}
