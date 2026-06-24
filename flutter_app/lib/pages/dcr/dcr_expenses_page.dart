// DCR Expenses Page — TP expense records for a specific DCR submission
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/tp_expense_model.dart';
import '../../url_api.dart';

// ── Design tokens ──────────────────────────────────────────────────────────────
const _kDarkBlue = Color(0xFF1E3A8A);
const _kMidBlue  = Color(0xFF1E6FB9);

// ── Status chip spec colours ──────────────────────────────────────────────────
const _kPendingText   = Color(0xFF92400E);
const _kPendingBg     = Color(0xFFFEF3C7);
const _kApprovedText  = Color(0xFF1D4ED8);
const _kApprovedBg    = Color(0xFFDBEAFE);
const _kRejectedText  = Color(0xFF991B1B);
const _kRejectedBg    = Color(0xFFFEE2E2);

// ── Bar gradient colours ───────────────────────────────────────────────────────
List<Color> _barGradient(TpExpenseStatus s) {
  switch (s) {
    case TpExpenseStatus.pending:  return const [Color(0xFFFF9500), Color(0xFFFFD60A)];
    case TpExpenseStatus.approved: return const [Color(0xFF34C759), Color(0xFF30D158)];
    case TpExpenseStatus.rejected: return const [Color(0xFFFF3B30), Color(0xFFFF6B6B)];
    default: return const [Color(0xFF5856D6), Color(0xFF5AC8FA)]; // Default for flagged/partial/processed
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DcrExpensesPage
// ─────────────────────────────────────────────────────────────────────────────

class DcrExpensesPage extends StatefulWidget {
  final int dcrSubmissionId;
  final String agentName;

  const DcrExpensesPage({
    super.key,
    required this.dcrSubmissionId,
    required this.agentName,
  });

  @override
  State<DcrExpensesPage> createState() => _DcrExpensesPageState();
}

class _DcrExpensesPageState extends State<DcrExpensesPage> {
  List<TpExpenseModel> _expenses = [];
  bool    _isLoading = false;
  String? _error;
  String  _search    = '';

  List<TpExpenseModel> get _filtered {
    if (_search.isEmpty) return _expenses;
    final q = _search.toLowerCase();
    return _expenses.where((e) {
      return (e.description?.toLowerCase().contains(q) ?? false) ||
             (e.tourPlanName?.toLowerCase().contains(q) ?? false) ||
             (e.userName?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.get(
      UrlApi.tpExpenses,
      queryParams: {'dcrSubmissionId': '${widget.dcrSubmissionId}'},
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'];
      List<dynamic> rows;
      if (data is List) {
        rows = data;
      } else if (data is Map) {
        rows = (data['expenses'] as List<dynamic>?) ??
               (data['data']    as List<dynamic>?) ??
               [];
      } else {
        rows = [];
      }
      setState(() {
        _expenses  = rows
            .map((e) => TpExpenseModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load expenses';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      body: Column(
        children: [
          // ── Blue gradient header ─────────────────────────────────────
          _Header(agentName: widget.agentName),

          // ── Search bar ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: CupertinoSearchTextField(
              placeholder: 'Search expenses…',
              onChanged:   (v) => setState(() => _search = v),
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize:   14,
                color:      AppColors.textPrimary,
              ),
            ),
          ),

          // ── Body ─────────────────────────────────────────────────────
          Expanded(child: _buildBody(isWide)),
        ],
      ),
    );
  }

  Widget _buildBody(bool isWide) {
    if (_isLoading) {
      return const Center(child: CupertinoActivityIndicator(radius: 14));
    }
    if (_error != null) {
      return _ErrorBody(error: _error!, onRetry: _load);
    }
    final list = _filtered;
    if (list.isEmpty) {
      return _EmptyBody(hasSearch: _search.isNotEmpty);
    }
    if (isWide) {
      return _WideLayout(expenses: list);
    }
    return _MobileList(expenses: list);
  }
}

// ── _Header ───────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final String agentName;
  const _Header({required this.agentName});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(8, top + 6, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kDarkBlue, _kMidBlue],
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          CupertinoButton(
            padding:   EdgeInsets.zero,
            minSize:   40,
            onPressed: () => context.pop(),
            child: const Icon(
              CupertinoIcons.chevron_left,
              color: Colors.white,
              size:  22,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Expenses',
                  style: TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize:   18,
                    fontWeight: FontWeight.w700,
                    color:      Colors.white,
                  ),
                ),
                Text(
                  agentName,
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize:   13,
                    color:      Colors.white.withOpacity(0.75),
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

// ── _MobileList ───────────────────────────────────────────────────────────────

class _MobileList extends StatelessWidget {
  final List<TpExpenseModel> expenses;
  const _MobileList({required this.expenses});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: expenses.length,
        itemBuilder: (_, i) => _ExpenseCard(expense: expenses[i]),
      ),
    );
  }
}

// ── _WideLayout ───────────────────────────────────────────────────────────────

class _WideLayout extends StatelessWidget {
  final List<TpExpenseModel> expenses;
  const _WideLayout({required this.expenses});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
          itemCount: expenses.length,
          itemBuilder: (_, i) => _ExpenseCard(expense: expenses[i]),
        ),
      ),
    );
  }
}

// ── _ExpenseCard ──────────────────────────────────────────────────────────────

class _ExpenseCard extends StatelessWidget {
  final TpExpenseModel expense;
  static final _dateFmt   = DateFormat('d MMM yyyy');
  static final _amountFmt = NumberFormat('#,##0.00', 'en_IN');

  const _ExpenseCard({required this.expense});

  @override
  Widget build(BuildContext context) {
    final bar = _barGradient(expense.status);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color:        AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color:      Color(0x0D000000),
            blurRadius: 12,
            offset:     Offset(0, 3),
          ),
          BoxShadow(
            color:      Color(0x08000000),
            blurRadius: 4,
            offset:     Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left colour bar
              Container(
                width: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: bar,
                    begin:  Alignment.topCenter,
                    end:    Alignment.bottomCenter,
                  ),
                ),
              ),
              // Card content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: description + status chip
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              expense.description ??
                                  expense.tourPlanName ??
                                  'Expense #${expense.id}',
                              style: const TextStyle(
                                fontFamily: '.SF Pro Display',
                                fontSize:   14,
                                fontWeight: FontWeight.w700,
                                color:      AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusChip(status: expense.status),
                        ],
                      ),
                      const SizedBox(height: 5),

                      // Row 2: date + tour plan name
                      Row(
                        children: [
                          const Icon(CupertinoIcons.calendar,
                              size: 11, color: AppColors.textTertiary),
                          const SizedBox(width: 3),
                          Text(
                            _dateFmt.format(expense.expenseDate),
                            style: const TextStyle(
                              fontFamily: '.SF Pro Text',
                              fontSize:   11,
                              color:      AppColors.textSecondary,
                            ),
                          ),
                          if (expense.tourPlanName != null) ...[
                            const SizedBox(width: 10),
                            const Icon(CupertinoIcons.location,
                                size: 11, color: AppColors.textTertiary),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                expense.tourPlanName!,
                                style: const TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize:   11,
                                  color:      AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Row 3: amounts breakdown
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (expense.food > 0)
                            _AmtTag('Food',
                                '₹${_amountFmt.format(expense.food)}'),
                          if (expense.convention > 0)
                            _AmtTag('Conv.',
                                '₹${_amountFmt.format(expense.convention)}'),
                          if (expense.telFax > 0)
                            _AmtTag('Tel/Fax',
                                '₹${_amountFmt.format(expense.telFax)}'),
                          if (expense.lodging > 0)
                            _AmtTag('Lodging',
                                '₹${_amountFmt.format(expense.lodging)}'),
                          if (expense.sundry > 0)
                            _AmtTag('Sundry',
                                '₹${_amountFmt.format(expense.sundry)}'),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Row 4: total + bill badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Bill available badge
                          Row(
                            children: [
                              Icon(
                                expense.billAvailable
                                    ? CupertinoIcons.checkmark_seal_fill
                                    : CupertinoIcons.xmark_seal,
                                size:  13,
                                color: expense.billAvailable
                                    ? AppColors.success
                                    : AppColors.textTertiary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                expense.billAvailable
                                    ? 'Bill Available'
                                    : 'No Bill',
                                style: TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize:   11,
                                  color:      expense.billAvailable
                                      ? AppColors.success
                                      : AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ),
                          // Total amount
                          Row(
                            children: [
                              const Text(
                                'Total  ',
                                style: TextStyle(
                                  fontFamily: '.SF Pro Text',
                                  fontSize:   12,
                                  color:      AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '₹${_amountFmt.format(expense.totalPrice)}',
                                style: const TextStyle(
                                  fontFamily: '.SF Pro Display',
                                  fontSize:   16,
                                  fontWeight: FontWeight.w700,
                                  color:      _kDarkBlue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Rejection remarks
                      if (expense.isRejected &&
                          expense.rejectionRemarks != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: _kRejectedBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(CupertinoIcons.exclamationmark_circle,
                                  size: 12, color: _kRejectedText),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  expense.rejectionRemarks!,
                                  style: const TextStyle(
                                    fontFamily: '.SF Pro Text',
                                    fontSize:   11,
                                    color:      _kRejectedText,
                                  ),
                                ),
                              ),
                            ],
                          ),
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

// ── _StatusChip ───────────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final TpExpenseStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final Color textColor;
    final Color bgColor;
    final String label;
    switch (status) {
      case TpExpenseStatus.approved:
        textColor = _kApprovedText;
        bgColor   = _kApprovedBg;
        label     = 'Approved';
        break;
      case TpExpenseStatus.rejected:
        textColor = _kRejectedText;
        bgColor   = _kRejectedBg;
        label     = 'Rejected';
        break;
      case TpExpenseStatus.flagged:
        textColor = AppColors.indigo;
        bgColor   = AppColors.indigo.withOpacity(0.12);
        label     = 'Flagged';
        break;
      case TpExpenseStatus.partially_approved:
        textColor = AppColors.purple;
        bgColor   = AppColors.purple.withOpacity(0.12);
        label     = 'P. Approved';
        break;
      case TpExpenseStatus.processed:
        textColor = AppColors.teal;
        bgColor   = AppColors.teal.withOpacity(0.12);
        label     = 'Processed';
        break;
      default:
        textColor = _kPendingText;
        bgColor   = _kPendingBg;
        label     = 'Pending';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color:        bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize:   10,
          fontWeight: FontWeight.w700,
          color:      textColor,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ── _AmtTag ───────────────────────────────────────────────────────────────────

class _AmtTag extends StatelessWidget {
  final String label;
  final String amount;
  const _AmtTag(this.label, this.amount);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color:        AppColors.appleGray6,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      '$label: $amount',
      style: const TextStyle(
        fontFamily: '.SF Pro Text',
        fontSize:   10,
        color:      AppColors.textSecondary,
      ),
    ),
  );
}

// ── _EmptyBody ────────────────────────────────────────────────────────────────

class _EmptyBody extends StatelessWidget {
  final bool hasSearch;
  const _EmptyBody({required this.hasSearch});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64, height: 64,
          decoration: BoxDecoration(
            color:        _kDarkBlue.withOpacity(0.08),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(CupertinoIcons.doc_text,
              size: 28, color: _kDarkBlue),
        ),
        const SizedBox(height: 16),
        Text(
          hasSearch ? 'No matching expenses' : 'No expenses found',
          style: const TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize:   16,
            fontWeight: FontWeight.w600,
            color:      AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          hasSearch
              ? 'Try a different search term.'
              : 'No T&E expenses are linked\nto this DCR submission.',
          style: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize:   13,
            color:      AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

// ── _ErrorBody ────────────────────────────────────────────────────────────────

class _ErrorBody extends StatelessWidget {
  final String       error;
  final VoidCallback onRetry;
  const _ErrorBody({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(CupertinoIcons.exclamationmark_circle,
              size: 40, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(error,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize:   14,
                color:      AppColors.textSecondary,
              ),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          CupertinoButton.filled(
            onPressed: onRetry,
            child:     const Text('Retry'),
          ),
        ],
      ),
    ),
  );
}
