import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/network/api_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/tp_expense_model.dart';
import '../../../url_api.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kDarkBlue  = Color(0xFF1E3A8A);
const _kMidBlue   = Color(0xFF1E6FB9);
const _kBg        = Color(0xFFF5F5F7);
const _kGreen     = Color(0xFF16A34A);
const _kOrange    = Color(0xFFEA580C);
const _kRed       = Color(0xFFDC2626);

// ── Public entry point ────────────────────────────────────────────────────────

/// Show the expense popup.
/// Uses bottom sheet on mobile, centered dialog on tablet/web.
Future<void> showExpensePopup({
  required BuildContext context,
  required int          dcrSubmissionId,
}) {
  final width   = MediaQuery.of(context).size.width;
  final isWide  = width >= 600;

  if (!isWide) {
    return showModalBottomSheet<void>(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      enableDrag:         true,
      builder: (_) => _ExpenseSheet(
        dcrSubmissionId: dcrSubmissionId,
        maxWidth:        double.infinity,
        isSheet:         true,
      ),
    );
  }

  // Tablet / web → centered dialog
  return showGeneralDialog<void>(
    context:            context,
    barrierDismissible: true,
    barrierLabel:       'Close',
    barrierColor:       Colors.black.withOpacity(0.45),
    transitionDuration: const Duration(milliseconds: 240),
    transitionBuilder:  (ctx, anim, _, child) {
      final curved = CurvedAnimation(
          parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, _, __) => Center(
      child: _ExpenseSheet(
        dcrSubmissionId: dcrSubmissionId,
        maxWidth:        width >= 900 ? 500.0 : 560.0,
        isSheet:         false,
      ),
    ),
  );
}

// ── _ExpenseSheet ─────────────────────────────────────────────────────────────

class _ExpenseSheet extends StatefulWidget {
  final int    dcrSubmissionId;
  final double maxWidth;
  final bool   isSheet;

  const _ExpenseSheet({
    required this.dcrSubmissionId,
    required this.maxWidth,
    required this.isSheet,
  });

  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  List<TpExpenseModel> _expenses = [];
  bool   _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.get(
        UrlApi.tpExpensesByDcr(widget.dcrSubmissionId));
    if (!mounted) return;
    if (res['success'] == true) {
      final raw = res['data'];
      final list = raw is List
          ? raw
          : (raw is Map ? (raw['items'] as List? ?? [raw]) : []);
      setState(() {
        _expenses  = list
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
    final bottom   = MediaQuery.of(context).viewInsets.bottom
                   + MediaQuery.of(context).padding.bottom;
    final radius   = widget.isSheet
        ? const BorderRadius.vertical(top: Radius.circular(24))
        : BorderRadius.circular(20);

    Widget content = _isLoading
        ? const SizedBox(
            height: 180,
            child:  Center(child: CupertinoActivityIndicator()),
          )
        : _error != null
            ? _ErrorBody(message: _error!, onRetry: _load)
            : _expenses.isEmpty
                ? const _EmptyBody()
                : _ExpenseListBody(expenses: _expenses);

    Widget sheet = Container(
      width:      widget.maxWidth == double.infinity
                      ? double.infinity
                      : widget.maxWidth,
      margin:     widget.isSheet ? EdgeInsets.zero
                                 : const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: radius,
        boxShadow: widget.isSheet ? null : [
          BoxShadow(
            color:      Colors.black.withOpacity(0.14),
            blurRadius: 40,
            offset:     const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle (sheet only)
          if (widget.isSheet) ...[
            const SizedBox(height: 10),
            Center(
              child: Container(
                width:  40, height: 4,
                decoration: BoxDecoration(
                  color:        AppColors.separator,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],

          // ── Gradient header ──────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_kDarkBlue, _kMidBlue],
                begin:  Alignment.topLeft,
                end:    Alignment.bottomRight,
              ),
              borderRadius: widget.isSheet
                  ? const BorderRadius.vertical(top: Radius.circular(24))
                  : const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
            child: Row(
              children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    color:        Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(CupertinoIcons.money_dollar_circle_fill,
                      size: 20, color: Colors.white),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Expense Details',
                        style: TextStyle(
                          fontFamily: '.SF Pro Display',
                          fontSize:   17,
                          fontWeight: FontWeight.w700,
                          color:      Colors.white,
                        ),
                      ),
                      Text(
                        'Tour plan expenses breakdown',
                        style: TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize:   12,
                          color:      Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                // Close button
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color:        Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(CupertinoIcons.xmark,
                        size: 14, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          // ── Content ──────────────────────────────────────────────
          content,

          SizedBox(height: widget.isSheet ? bottom + 8 : 4),
        ],
      ),
    );

    if (!widget.isSheet) return Material(color: Colors.transparent, child: sheet);

    return sheet;
  }
}

// ── _ExpenseListBody ──────────────────────────────────────────────────────────

class _ExpenseListBody extends StatelessWidget {
  final List<TpExpenseModel> expenses;
  const _ExpenseListBody({required this.expenses});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 520),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: expenses.asMap().entries.map((e) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ExpenseCardWidget(expense: e.value, index: e.key + 1),
          )).toList(),
        ),
      ),
    );
  }
}

// ── ExpenseCardWidget (reusable) ──────────────────────────────────────────────

/// Reusable card that shows a single TpExpenseModel breakdown.
class ExpenseCardWidget extends StatelessWidget {
  final TpExpenseModel expense;
  final int            index;

  const ExpenseCardWidget({
    super.key,
    required this.expense,
    required this.index,
  });

  static final _dateFmt  = DateFormat('d MMM yyyy');
  static final _numFmt   = NumberFormat('#,##0.00');

  Color get _statusColor {
    switch (expense.status) {
      case TpExpenseStatus.approved: return _kGreen;
      case TpExpenseStatus.rejected: return _kRed;
      case TpExpenseStatus.pending:  return _kOrange;
      default: return AppColors.indigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(color: AppColors.separator, width: 0.5),
        boxShadow: const [
          BoxShadow(
            color:      Color(0x0D000000),
            blurRadius: 10,
            offset:     Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Card header ───────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color:   _kBg,
              child: Row(
                children: [
                  Text(
                    'Expense #$index',
                    style: const TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize:   14,
                      fontWeight: FontWeight.w700,
                      color:      _kDarkBlue,
                    ),
                  ),
                  const Spacer(),
                  // Status pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color:        _statusColor.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                      border:       Border.all(
                          color: _statusColor.withOpacity(0.35), width: 1),
                    ),
                    child: Text(
                      expense.statusLabel,
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize:   11,
                        fontWeight: FontWeight.w600,
                        color:      _statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 0.5, color: AppColors.separator),

            // ── Section label ─────────────────────────────────────
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Text(
                'Total Summary',
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize:   11,
                  fontWeight: FontWeight.w600,
                  color:      AppColors.textTertiary,
                  letterSpacing: 0.5,
                ),
              ),
            ),

            // ── 2-column breakdown ────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Row(label: 'Date',
                            value: _dateFmt.format(expense.expenseDate)),
                        _Row(label: 'Food',
                            value: _numFmt.format(expense.food)),
                        _Row(label: 'Tel / Fax',
                            value: _numFmt.format(expense.telFax)),
                        _Row(label: 'Sundry',
                            value: _numFmt.format(expense.sundry)),
                        _Row(label: 'Bill',
                            value: expense.billAvailable ? 'Yes' : 'No',
                            valueColor: expense.billAvailable
                                ? _kGreen : _kOrange),
                      ],
                    ),
                  ),
                  // Vertical divider
                  Container(
                    width: 0.5, height: 120,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: AppColors.separator,
                  ),
                  // Right column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Row(label: 'Conv.',
                            value: _numFmt.format(expense.convention)),
                        _Row(label: 'Lodging',
                            value: _numFmt.format(expense.lodging)),
                        const SizedBox(height: 8),
                        Container(height: 0.5, color: AppColors.separator),
                        const SizedBox(height: 8),
                        _TotalRow(value: _numFmt.format(expense.totalPrice)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Remarks ───────────────────────────────────────────
            if (expense.remarks != null && expense.remarks!.isNotEmpty) ...[
              Container(height: 0.5, color: AppColors.separator),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(CupertinoIcons.text_quote,
                        size: 12, color: AppColors.textTertiary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        expense.remarks!,
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize:   12,
                          color:      AppColors.textSecondary,
                          height:     1.4,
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
    );
  }
}

// ── Private helper row widgets ────────────────────────────────────────────────

class _Row extends StatelessWidget {
  final String  label;
  final String  value;
  final Color?  valueColor;
  const _Row({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize:   10,
            fontWeight: FontWeight.w500,
            color:      AppColors.textTertiary,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize:   13,
            fontWeight: FontWeight.w600,
            color:      valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    ),
  );
}

class _TotalRow extends StatelessWidget {
  final String value;
  const _TotalRow({required this.value});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Total',
        style: TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize:   10,
          fontWeight: FontWeight.w600,
          color:      _kDarkBlue,
          letterSpacing: 0.3,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        '₹$value',
        style: const TextStyle(
          fontFamily: '.SF Pro Display',
          fontSize:   18,
          fontWeight: FontWeight.w800,
          color:      _kDarkBlue,
        ),
      ),
    ],
  );
}

// ── _EmptyBody ────────────────────────────────────────────────────────────────

class _EmptyBody extends StatelessWidget {
  const _EmptyBody();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 48, horizontal: 24),
    child:   Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(CupertinoIcons.money_dollar_circle,
            size: 44, color: AppColors.textTertiary),
        SizedBox(height: 12),
        Text(
          'No expenses recorded',
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize:   15,
            fontWeight: FontWeight.w600,
            color:      AppColors.textSecondary,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Expenses for this DCR will appear here.',
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize:   13,
            color:      AppColors.textTertiary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

// ── _ErrorBody ────────────────────────────────────────────────────────────────

class _ErrorBody extends StatelessWidget {
  final String       message;
  final VoidCallback onRetry;
  const _ErrorBody({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(CupertinoIcons.exclamationmark_circle,
            size: 40, color: AppColors.danger),
        const SizedBox(height: 10),
        Text(
          message,
          style: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize:   13,
            color:      AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        CupertinoButton(
          padding:   const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          color:     _kMidBlue,
          onPressed: onRetry,
          child: const Text(
            'Retry',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize:   14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
