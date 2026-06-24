// Expenses detail page for a single tour plan.
// Shows month nav, summary cards, expense list, and add FAB.
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/expense_model.dart';
import '../../models/tour_plan_model.dart';
import '../../url_api.dart';
import '../../views/expenses/widgets/expense_card.dart';
import '../../views/expenses/widgets/expense_summary_cards.dart';

class TourPlanExpensesPage extends StatefulWidget {
  final TourPlanModel plan;

  const TourPlanExpensesPage({super.key, required this.plan});

  @override
  State<TourPlanExpensesPage> createState() => _TourPlanExpensesPageState();
}

class _TourPlanExpensesPageState extends State<TourPlanExpensesPage> {
  String _selectedMonth = DateFormat('yyyy-MM').format(DateTime.now());

  List<ExpenseCategoryModel> _categories = [];
  List<ExpenseModel>         _expenses   = [];
  ExpenseSummary             _summary    = ExpenseSummary.zero;

  bool    _isLoading = false;
  String? _error;

  static final _monthDisplay = DateFormat('MMMM yyyy');
  static final _monthKey     = DateFormat('yyyy-MM');

  DateTime get _monthDate => _monthKey.parse(_selectedMonth);

  int get _planIntId => int.tryParse(widget.plan.id) ?? 0;

  @override
  void initState() {
    super.initState();
    // Default month to the tour plan's date
    _selectedMonth = _monthKey.format(widget.plan.date);
    _loadData().then((_) {
      // If no expenses yet, jump straight to the consolidated report form
      if (mounted && _expenses.isEmpty && _error == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _openReportForm());
      }
    });
  }

  Future<void> _loadData() async {
    await Future.wait([_loadCategories(), _loadExpenses()]);
  }

  Future<void> _loadCategories() async {
    if (_categories.isNotEmpty) return;
    final res = await ApiService.get(UrlApi.expenseCategories);
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _categories = rows
            .map((r) => ExpenseCategoryModel.fromJson(r as Map<String, dynamic>))
            .toList();
      });
    }
  }

  Future<void> _loadExpenses() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _error = null; });

    final params = <String, String>{
      'tourPlanId': '$_planIntId',
      'month':      _selectedMonth,
    };

    final res = await ApiService.get(UrlApi.expenses, queryParams: params);
    if (!mounted) return;

    if (res['success'] == true) {
      final data     = res['data'] as Map<String, dynamic>;
      final rows     = data['expenses'] as List<dynamic>? ?? [];
      final summaryJ = data['summary']  as Map<String, dynamic>? ?? {};
      setState(() {
        _expenses  = rows
            .map((r) => ExpenseModel.fromJson(r as Map<String, dynamic>))
            .toList();
        _summary   = ExpenseSummary.fromJson(summaryJ);
        _isLoading = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load expenses';
        _isLoading = false;
      });
    }
  }

  void _prevMonth() {
    final d = _monthDate;
    setState(() => _selectedMonth =
        _monthKey.format(DateTime(d.year, d.month - 1)));
    _loadExpenses();
  }

  void _nextMonth() {
    final d = _monthDate;
    setState(() => _selectedMonth =
        _monthKey.format(DateTime(d.year, d.month + 1)));
    _loadExpenses();
  }

  bool get _canGoNext =>
      _monthDate.isBefore(DateTime(DateTime.now().year, DateTime.now().month));

  void _openReportForm() {
    context.pushNamed(
      'tourPlanExpenseReport',
      pathParameters: {'planId': widget.plan.id},
      extra: {
        'plan':       widget.plan,
        'categories': _categories,
      },
    ).then((saved) { if (saved == true) _loadExpenses(); });
  }

  void _onAddTap() => _openReportForm();

  void _onExpenseTap(ExpenseModel e) {
    context
        .pushNamed('expenseDetails', extra: e)
        .then((_) => _loadExpenses());
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(
            bottom: BorderSide(color: AppColors.separator, width: 0.5)),
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.chevron_left,
              color: AppColors.primary, size: 20),
        ),
        middle: Text(
          widget.plan.bloodBankName,
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700),
        ),
        trailing: GestureDetector(
          onTap: _onAddTap,
          child: const Icon(CupertinoIcons.plus,
              color: AppColors.primary, size: 22),
        ),
      ),
      child: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                CupertinoSliverRefreshControl(onRefresh: _loadExpenses),

                // ── Month navigation ─────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: _prevMonth,
                          child: const Icon(CupertinoIcons.chevron_left,
                              size: 18, color: AppColors.primary),
                        ),
                        Text(
                          _monthDisplay.format(_monthDate),
                          style: AppTypography.headline.copyWith(
                            color:      AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        GestureDetector(
                          onTap: _canGoNext ? _nextMonth : null,
                          child: Icon(CupertinoIcons.chevron_right,
                              size: 18,
                              color: _canGoNext
                                  ? AppColors.primary
                                  : AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Summary cards ────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: ExpenseSummaryCards(
                      summary:    _summary,
                      isLoading:  _isLoading,
                      scrollable: true,
                    ),
                  ),
                ),

                // ── Expense list ─────────────────────────────────────
                if (_isLoading)
                  const SliverFillRemaining(
                    child: Center(child: CupertinoActivityIndicator()),
                  )
                else if (_error != null)
                  SliverFillRemaining(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(CupertinoIcons.exclamationmark_circle,
                                size: 40, color: AppColors.danger),
                            const SizedBox(height: 12),
                            Text(_error!,
                                style: AppTypography.subheadline.copyWith(
                                    color: AppColors.textSecondary),
                                textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (_expenses.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72, height: 72,
                              decoration: BoxDecoration(
                                color:        AppColors.primary.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(CupertinoIcons.creditcard,
                                  size: 32, color: AppColors.primary),
                            ),
                            const SizedBox(height: 20),
                            Text('No expenses yet',
                                style: AppTypography.title3
                                    .copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            Text(
                              'Add your first expense for this tour plan.',
                              style: AppTypography.subheadline
                                  .copyWith(color: AppColors.textSecondary),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),
                            GestureDetector(
                              onTap: _onAddTap,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 24, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  'Add Expense',
                                  style: AppTypography.subheadline.copyWith(
                                    color:      CupertinoColors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize:   15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => ExpenseCard(
                          expense: _expenses[i],
                          onTap:   () => _onExpenseTap(_expenses[i]),
                        ),
                        childCount: _expenses.length,
                      ),
                    ),
                  ),
              ],
            ),

            // ── FAB ──────────────────────────────────────────────────
            Positioned(
              bottom: 24,
              right:  20,
              child: GestureDetector(
                onTap: _onAddTap,
                child: Container(
                  width:  56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color:      AppColors.primary.withOpacity(0.35),
                        blurRadius: 16,
                        offset:     const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(CupertinoIcons.plus,
                      color: CupertinoColors.white, size: 26),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
