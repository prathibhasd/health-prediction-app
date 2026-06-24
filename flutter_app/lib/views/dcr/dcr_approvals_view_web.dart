import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/dcr_model.dart';
import 'widgets/dcr_approval_card.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kDarkBlue = Color(0xFF1E3A8A);
const _kMidBlue  = Color(0xFF1E6FB9);

/// Web layout: gradient header + month selector + search + 2-col card grid.
class DcrApprovalsViewWeb extends StatefulWidget {
  final List<DcrSubmission>     submissions;
  final DcrCounts               counts;
  final String?                 statusFilter;
  final String                  dateFrom;
  final String                  dateTo;
  final String                  search;
  final DcrSubmission?          selected;
  final Set<int>                checkedIds;
  final bool                    isLoading;
  final bool                    isActing;
  final bool                    isBulking;
  final String?                 error;
  final bool                    isManager;
  final TextEditingController   remarksCtrl;

  final ValueChanged<String?>        onStatusChanged;
  final ValueChanged<String>         onDateFromChanged;
  final ValueChanged<String>         onDateToChanged;
  final ValueChanged<String>         onSearchChanged;
  final ValueChanged<DcrSubmission>  onRowTap;
  final VoidCallback                 onClosePanel;
  final ValueChanged<bool> Function(int) onCheckToggle;
  final VoidCallback                 onClearChecked;
  final ValueChanged<int>            onApprove;
  final Function(int, String)        onReject;
  final VoidCallback                 onBulkApprove;
  final Future<void> Function()      onRefresh;

  const DcrApprovalsViewWeb({
    super.key,
    required this.submissions,
    required this.counts,
    required this.statusFilter,
    required this.dateFrom,
    required this.dateTo,
    required this.search,
    required this.selected,
    required this.checkedIds,
    required this.isLoading,
    required this.isActing,
    required this.isBulking,
    required this.error,
    required this.isManager,
    required this.remarksCtrl,
    required this.onStatusChanged,
    required this.onDateFromChanged,
    required this.onDateToChanged,
    required this.onSearchChanged,
    required this.onRowTap,
    required this.onClosePanel,
    required this.onCheckToggle,
    required this.onClearChecked,
    required this.onApprove,
    required this.onReject,
    required this.onBulkApprove,
    required this.onRefresh,
  });

  @override
  State<DcrApprovalsViewWeb> createState() => _DcrApprovalsViewWebState();
}

class _DcrApprovalsViewWebState extends State<DcrApprovalsViewWeb> {
  late DateTime              _month;
  late TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _month      = DateTime.now();
    _searchCtrl = TextEditingController(text: widget.search);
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
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Column(
        children: [
          // ── Gradient header ───────────────────────────────────────────
          _WebHeader(
            pendingCount: widget.counts.pending,
            month:        _month,
            search:       _searchCtrl,
            onPrev:       _prevMonth,
            onNext:       _canGoNext ? _nextMonth : null,
            onSearch:     widget.onSearchChanged,
          ),

          // ── Content ───────────────────────────────────────────────────
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.isLoading && widget.submissions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (widget.error != null && widget.submissions.isEmpty) {
      return _ErrorState(message: widget.error!);
    }
    if (widget.submissions.isEmpty) {
      return const _EmptyState();
    }

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: _WebGrid(
        submissions: widget.submissions,
        onCardTap:   widget.onRowTap,
      ),
    );
  }
}

// ── _WebHeader ────────────────────────────────────────────────────────────────

class _WebHeader extends StatelessWidget {
  final int                  pendingCount;
  final DateTime             month;
  final TextEditingController search;
  final VoidCallback          onPrev;
  final VoidCallback?         onNext;
  final ValueChanged<String>  onSearch;

  const _WebHeader({
    required this.pendingCount,
    required this.month,
    required this.search,
    required this.onPrev,
    this.onNext,
    required this.onSearch,
  });

  static final _monthFmt = DateFormat('MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kDarkBlue, _kMidBlue],
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              const Text(
                'DCR Approvals',
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize:   26,
                  fontWeight: FontWeight.w700,
                  color:      Colors.white,
                ),
              ),
              if (pendingCount > 0) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color:        Colors.white.withOpacity(0.20),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '$pendingCount pending',
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color:      Colors.white,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              // Month selector
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color:        Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _NavBtn(onTap: onPrev, icon: CupertinoIcons.chevron_left),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        _monthFmt.format(month),
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize:   14,
                          fontWeight: FontWeight.w600,
                          color:      Colors.white,
                        ),
                      ),
                    ),
                    _NavBtn(
                      onTap:    onNext,
                      icon:     CupertinoIcons.chevron_right,
                      disabled: onNext == null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Search bar
          Container(
            constraints: const BoxConstraints(maxWidth: 420),
            decoration: BoxDecoration(
              color:        Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextField(
              controller:  search,
              onChanged:   onSearch,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize:   14,
                color:      Colors.white,
              ),
              decoration: InputDecoration(
                hintText: 'Search Employees',
                hintStyle: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize:   14,
                  color:      Colors.white.withOpacity(0.60),
                ),
                prefixIcon: Icon(CupertinoIcons.search,
                    size: 18, color: Colors.white.withOpacity(0.70)),
                border:        InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _NavBtn ───────────────────────────────────────────────────────────────────

class _NavBtn extends StatelessWidget {
  final VoidCallback? onTap;
  final IconData      icon;
  final bool          disabled;

  const _NavBtn({this.onTap, required this.icon, this.disabled = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Icon(
      icon,
      size:  16,
      color: disabled
          ? Colors.white.withOpacity(0.30)
          : Colors.white,
    ),
  );
}

// ── _WebGrid ──────────────────────────────────────────────────────────────────

class _WebGrid extends StatelessWidget {
  final List<DcrSubmission>        submissions;
  final ValueChanged<DcrSubmission> onCardTap;

  const _WebGrid({required this.submissions, required this.onCardTap});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 16, bottom: 80),
      itemCount: submissions.length,
      itemBuilder: (_, i) => DcrApprovalCard(
        dcr:   submissions[i],
        onTap: () => onCardTap(submissions[i]),
      ),
    );
  }
}

// ── _EmptyState ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88, height: 88,
          decoration: BoxDecoration(
            color:        _kDarkBlue.withOpacity(0.08),
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(CupertinoIcons.checkmark_seal,
              size: 40, color: _kDarkBlue),
        ),
        const SizedBox(height: 24),
        const Text(
          'No DCRs found',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize:   20,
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
        ),
      ],
    ),
  );
}

// ── _ErrorState ───────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(CupertinoIcons.exclamationmark_circle,
            size: 48, color: AppColors.danger),
        const SizedBox(height: 12),
        Text(message,
            style: AppTypography.subheadline
                .copyWith(color: AppColors.textSecondary),
            textAlign: TextAlign.center),
      ],
    ),
  );
}
