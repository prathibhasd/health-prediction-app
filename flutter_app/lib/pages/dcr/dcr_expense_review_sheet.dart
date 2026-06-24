// Expense review bottom sheet for CA / RBE.
// Shows all expenses for a tour plan with per-item approve / reject actions.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../url_api.dart';

// ── colours ───────────────────────────────────────────────────────────────────
const _kDark   = Color(0xFF1E3A8A);
const _kGreen  = Color(0xFF16A34A);
const _kRed    = Color(0xFFDC2626);
const _kOrange = Color(0xFFEA580C);

// ── data model ────────────────────────────────────────────────────────────────
class _ExpenseItem {
  final int    id;
  final String categoryName;
  final String categoryColor;
  final double amount;
  final double gstRate;
  final double totalAmount;
  final DateTime expenseDate;
  final String? description;
  final String  agentName;
  String status; // mutable — updated optimistically

  _ExpenseItem({
    required this.id,
    required this.categoryName,
    required this.categoryColor,
    required this.amount,
    required this.gstRate,
    required this.totalAmount,
    required this.expenseDate,
    required this.description,
    required this.agentName,
    required this.status,
  });

  factory _ExpenseItem.fromJson(Map<String, dynamic> j) => _ExpenseItem(
    id:            (j['id'] as num).toInt(),
    categoryName:  j['category_name']?.toString()  ?? 'Expense',
    categoryColor: j['category_color']?.toString() ?? '#1E6FB9',
    amount:        double.tryParse(j['amount']?.toString() ?? '0') ?? 0,
    gstRate:       double.tryParse(j['gst_rate']?.toString() ?? '0') ?? 0,
    totalAmount:   double.tryParse(j['total_amount']?.toString() ?? '0') ?? 0,
    expenseDate:   DateTime.tryParse(j['expense_date']?.toString() ?? '') ??
                   DateTime.now(),
    description:   j['description']?.toString(),
    agentName:     j['agent_name']?.toString() ?? '',
    status:        j['status']?.toString() ?? 'pending',
  );
}

// ── public show helper ────────────────────────────────────────────────────────
Future<void> showDcrExpenseReviewSheet(
  BuildContext context, {
  required int    tourPlanId,
  int?            agentId,
  required String planName,
  required String agentName,
}) {
  return showModalBottomSheet<void>(
    context:            context,
    isScrollControlled: true,
    backgroundColor:    Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: 0.90,
      minChildSize:     0.50,
      maxChildSize:     0.95,
      expand:           false,
      builder: (ctx, scrollCtrl) => _ExpenseReviewSheet(
        tourPlanId:  tourPlanId,
        agentId:     agentId,
        planName:    planName,
        agentName:   agentName,
        scrollCtrl:  scrollCtrl,
      ),
    ),
  );
}

// ── sheet ─────────────────────────────────────────────────────────────────────
class _ExpenseReviewSheet extends StatefulWidget {
  final int               tourPlanId;
  final int?              agentId;
  final String            planName;
  final String            agentName;
  final ScrollController  scrollCtrl;

  const _ExpenseReviewSheet({
    required this.tourPlanId,
    this.agentId,
    required this.planName,
    required this.agentName,
    required this.scrollCtrl,
  });

  @override
  State<_ExpenseReviewSheet> createState() => _ExpenseReviewSheetState();
}

class _ExpenseReviewSheetState extends State<_ExpenseReviewSheet> {
  List<_ExpenseItem> _items     = [];
  bool               _loading   = true;
  String?            _error;
  final Set<int>     _acting    = {}; // ids currently being saved

  static final _dateFmt   = DateFormat('d MMM yyyy');
  static final _amtFmt    = NumberFormat('#,##0.00', 'en_IN');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final params = <String, String>{'tourPlanId': widget.tourPlanId.toString()};
    if (widget.agentId != null) params['agentId'] = widget.agentId.toString();
    final res = await ApiService.get(UrlApi.expenses, queryParams: params);
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = (res['data']['expenses'] as List<dynamic>? ?? []);
      setState(() {
        _items   = rows.map((e) => _ExpenseItem.fromJson(e as Map<String, dynamic>)).toList();
        _loading = false;
      });
    } else {
      setState(() {
        _error   = res['error']?.toString() ?? 'Failed to load expenses';
        _loading = false;
      });
    }
  }

  Future<void> _approve(int id) => _act(id, approve: true);
  Future<void> _reject(int id)  => _act(id, approve: false);

  Future<void> _act(int id, {required bool approve}) async {
    setState(() => _acting.add(id));
    final url = approve ? UrlApi.expenseApprove(id) : UrlApi.expenseReject(id);
    final res = await ApiService.patch(url, {});
    if (!mounted) return;
    setState(() {
      _acting.remove(id);
      if (res['success'] == true) {
        final idx = _items.indexWhere((e) => e.id == id);
        if (idx != -1) _items[idx].status = approve ? 'approved' : 'rejected';
      }
    });
  }

  // totals
  double get _grandTotal => _items.fold(0, (s, e) => s + e.totalAmount);
  int get _pendingCount  => _items.where((e) => e.status == 'pending').length;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // ── drag handle ──────────────────────────────────────────────
          const SizedBox(height: 10),
          Container(
            width: 36, height: 4,
            decoration: BoxDecoration(
              color:        AppColors.separator,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 2),

          // ── header ───────────────────────────────────────────────────
          _SheetHeader(
            planName:  widget.planName,
            agentName: widget.agentName,
            total:     _grandTotal,
            pending:   _pendingCount,
            onClose:   () => Navigator.of(context).pop(),
            amtFmt:    _amtFmt,
          ),

          // ── body ─────────────────────────────────────────────────────
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CupertinoActivityIndicator(radius: 14));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(CupertinoIcons.exclamationmark_circle,
                  size: 40, color: AppColors.danger),
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(color: AppColors.textSecondary),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              CupertinoButton.filled(
                onPressed: _load,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                color:        _kDark.withOpacity(0.08),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(CupertinoIcons.doc_text,
                  size: 28, color: _kDark),
            ),
            const SizedBox(height: 16),
            const Text('No expenses submitted',
                style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                )),
            const SizedBox(height: 6),
            const Text('The agent has not added any expenses\nfor this tour plan yet.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                textAlign: TextAlign.center),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: widget.scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: _items.length,
      itemBuilder: (_, i) => _ExpenseCard(
        item:      _items[i],
        acting:    _acting.contains(_items[i].id),
        dateFmt:   _dateFmt,
        amtFmt:    _amtFmt,
        onApprove: () => _approve(_items[i].id),
        onReject:  () => _reject(_items[i].id),
      ),
    );
  }
}

// ── _SheetHeader ──────────────────────────────────────────────────────────────
class _SheetHeader extends StatelessWidget {
  final String         planName;
  final String         agentName;
  final double         total;
  final int            pending;
  final VoidCallback   onClose;
  final NumberFormat   amtFmt;

  const _SheetHeader({
    required this.planName,
    required this.agentName,
    required this.total,
    required this.pending,
    required this.onClose,
    required this.amtFmt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.separator, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color:        _kDark.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(CupertinoIcons.money_dollar_circle,
                size: 22, color: _kDark),
          ),
          const SizedBox(width: 12),
          // Title block
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Expense Review',
                    style: TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    )),
                Text(
                  '$agentName · $planName',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Total + pending badge
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('₹${amtFmt.format(total)}',
                  style: const TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _kDark,
                  )),
              if (pending > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color:        _kOrange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$pending pending',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: _kOrange,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          // Close
          CupertinoButton(
            padding: EdgeInsets.zero,
            minSize: 40,
            onPressed: onClose,
            child: const Icon(CupertinoIcons.xmark_circle_fill,
                size: 26, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

// ── _ExpenseCard ──────────────────────────────────────────────────────────────
class _ExpenseCard extends StatelessWidget {
  final _ExpenseItem item;
  final bool         acting;
  final DateFormat   dateFmt;
  final NumberFormat amtFmt;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _ExpenseCard({
    required this.item,
    required this.acting,
    required this.dateFmt,
    required this.amtFmt,
    required this.onApprove,
    required this.onReject,
  });

  Color get _statusColor {
    switch (item.status) {
      case 'approved': return _kGreen;
      case 'rejected': return _kRed;
      default:         return _kOrange;
    }
  }

  String get _statusLabel {
    switch (item.status) {
      case 'approved': return 'Approved';
      case 'rejected': return 'Rejected';
      default:         return 'Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPending = item.status == 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:       Border.all(color: AppColors.separator, width: 0.5),
        boxShadow: const [
          BoxShadow(
            color:      Color(0x0A000000),
            blurRadius: 8,
            offset:     Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: category + status chip
            Row(
              children: [
                // Category icon
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color:        _kDark.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(CupertinoIcons.creditcard,
                      size: 16, color: _kDark),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.categoryName,
                          style: const TextStyle(
                            fontFamily: '.SF Pro Display',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          )),
                      Text(dateFmt.format(item.expenseDate),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          )),
                    ],
                  ),
                ),
                // Status chip
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color:        _statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(_statusLabel,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _statusColor,
                      )),
                ),
              ],
            ),

            const SizedBox(height: 10),
            Container(height: 0.5, color: AppColors.separator),
            const SizedBox(height: 10),

            // Row 2: amount breakdown
            Row(
              children: [
                _AmtCell(label: 'Amount',   value: '₹${amtFmt.format(item.amount)}'),
                const SizedBox(width: 16),
                _AmtCell(label: 'GST (${item.gstRate.toInt()}%)',
                         value: '₹${amtFmt.format(item.totalAmount - item.amount)}'),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Total',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textTertiary,
                        )),
                    Text('₹${amtFmt.format(item.totalAmount)}',
                        style: const TextStyle(
                          fontFamily: '.SF Pro Display',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _kDark,
                        )),
                  ],
                ),
              ],
            ),

            // Description
            if (item.description != null && item.description!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.description!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  )),
            ],

            // Approve / Reject buttons — only for pending
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _ActionBtn(
                      label:   'Reject',
                      icon:    CupertinoIcons.xmark_circle_fill,
                      color:   _kRed,
                      filled:  false,
                      acting:  acting,
                      onTap:   onReject,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionBtn(
                      label:   'Approve',
                      icon:    CupertinoIcons.checkmark_circle_fill,
                      color:   _kGreen,
                      filled:  true,
                      acting:  acting,
                      onTap:   onApprove,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── _AmtCell ──────────────────────────────────────────────────────────────────
class _AmtCell extends StatelessWidget {
  final String label;
  final String value;
  const _AmtCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.textTertiary,
          )),
      const SizedBox(height: 2),
      Text(value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          )),
    ],
  );
}

// ── _ActionBtn ────────────────────────────────────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final String     label;
  final IconData   icon;
  final Color      color;
  final bool       filled;
  final bool       acting;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.filled,
    required this.acting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: acting ? null : onTap,
    child: AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: acting ? 0.5 : 1.0,
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color:        filled ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border:       filled ? null : Border.all(color: color.withOpacity(0.4)),
        ),
        child: Center(
          child: acting
              ? CupertinoActivityIndicator(
                  color: filled ? Colors.white : color, radius: 8)
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon,
                        size:  15,
                        color: filled ? Colors.white : color),
                    const SizedBox(width: 5),
                    Text(label,
                        style: TextStyle(
                          fontSize:   13,
                          fontWeight: FontWeight.w600,
                          color:      filled ? Colors.white : color,
                        )),
                  ],
                ),
        ),
      ),
    ),
  );
}
