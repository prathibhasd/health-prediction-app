// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/expense_model.dart';
import '../../models/tour_plan_model.dart';
import '../../url_api.dart';
import '../../views/expenses/expenses_view.dart';

/// State owner for the Expenses feature.
/// Owns tour plan list, categories, expenses list, summary, and all form state.
class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  // ── Tour plan list (mobile — TourPlanModel with month filter) ─────
  List<TourPlanModel> _tourPlanModels = [];
  DateTime _plansMonth = DateTime.now();
  bool _plansLoading = false;

  // ── Tour plan selector (tablet/web — TourPlanRef) ─────────────────
  List<TourPlanRef> _tourPlans = [];
  int? _selectedTourPlanId;

  // ── Filter state ──────────────────────────────────────────────────
  String _selectedMonth = DateFormat('yyyy-MM').format(DateTime.now());
  String? _statusFilter;
  ExpenseModel? _selectedExpense;

  // ── Data ─────────────────────────────────────────────────────────
  List<ExpenseCategoryModel> _categories = [];
  List<ExpenseModel> _expenses = [];
  ExpenseSummary _summary = ExpenseSummary.zero;

  // ── Loading ──────────────────────────────────────────────────────
  bool _isLoading = false;
  String? _error;

  // ── Add-form state ───────────────────────────────────────────────
  int? _formCategoryId;
  final _amountCtrl = TextEditingController();
  double _gstRate = 0;
  DateTime _formDate = DateTime.now();
  final _descriptionCtrl = TextEditingController();
  final _receiptUrlCtrl = TextEditingController();
  List<PlatformFile> _selectedAttachments = [];
  String? _attachmentError;
  bool _isSaving = false;

  // ── Edit state ───────────────────────────────────────────────────
  bool _isEditMode = false;

  // ── Deadline warning banner ───────────────────────────────────────
  bool _shouldShowDeadlineWarning = false;
  int _daysUntilDeadline = 0;
  String? _monthlySubmissionStatus; // pending, submitted, approved, etc.

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descriptionCtrl.dispose();
    _receiptUrlCtrl.dispose();
    super.dispose();
  }

  // ── Data loading ─────────────────────────────────────────────────

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadCategories(),
      _loadTourPlanModels(),
      _loadTourPlans(),
      _loadMonthlySubmissionStatus(),
    ]);
  }

  /// Load the current month's submission status and calculate deadline warning.
  Future<void> _loadMonthlySubmissionStatus() async {
    final currentMonth = DateFormat('yyyy-MM').format(DateTime.now());
    final res = await ApiService.getExpenseMonthSummary(currentMonth);
    if (!mounted) return;

    if (res['success'] == true) {
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final status = data['status']?.toString() ?? 'pending';
      final isClosed = data['isClosed'] == true;

      // Calculate deadline warning:
      // Show warning if today is past 5th and month is NOT closed
      final now = DateTime.now();
      final shouldShow = now.day > 5 && !isClosed;
      final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);
      final daysLeft = lastDayOfMonth.difference(now).inDays;

      setState(() {
        _monthlySubmissionStatus = status;
        _shouldShowDeadlineWarning = shouldShow;
        _daysUntilDeadline = daysLeft.clamp(0, 31);
      });
    }
  }

  Future<void> _loadCategories() async {
    final res = await ApiService.get(UrlApi.expenseCategories);
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _categories = rows.map((r) => ExpenseCategoryModel.fromJson(r as Map<String, dynamic>)).toList();
      });
    }
  }

  /// Mobile: load full TourPlanModel list for the selected month.
  Future<void> _loadTourPlanModels() async {
    setState(() => _plansLoading = true);
    final res = await ApiService.get(UrlApi.tourPlans, queryParams: {
      'month': _plansMonth.month.toString(),
      'year': _plansMonth.year.toString(),
    });
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _tourPlanModels = rows.map((r) => TourPlanModel.fromJson(r as Map<String, dynamic>)).toList();
        _plansLoading = false;
      });
    } else {
      setState(() => _plansLoading = false);
    }
  }

  /// Tablet/web: load lightweight TourPlanRef selector list.
  Future<void> _loadTourPlans() async {
    final res = await ApiService.get(UrlApi.tourPlans);
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _tourPlans = rows.map((r) => TourPlanRef.fromJson(r as Map<String, dynamic>)).toList();
        if (_tourPlans.isNotEmpty && _selectedTourPlanId == null) {
          _selectedTourPlanId = _tourPlans.first.id;
          _loadExpenses();
        }
      });
    }
  }

  Future<void> _loadExpenses() async {
    if (_selectedTourPlanId == null) return;
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final params = <String, String>{
      'tourPlanId': '$_selectedTourPlanId',
      'month': _selectedMonth,
    };
    if (_statusFilter != null) params['status'] = _statusFilter!;

    final res = await ApiService.get(UrlApi.expenses, queryParams: params);
    if (!mounted) return;

    if (res['success'] == true) {
      final data = res['data'] as Map<String, dynamic>;
      final rows = data['expenses'] as List<dynamic>? ?? [];
      final summaryJ = data['summary'] as Map<String, dynamic>? ?? {};
      setState(() {
        _expenses = rows.map((r) => ExpenseModel.fromJson(r as Map<String, dynamic>)).toList();
        _summary = ExpenseSummary.fromJson(summaryJ);
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res['error']?.toString() ?? 'Failed to load expenses';
        _isLoading = false;
      });
    }
  }

  // ── Month navigation (mobile tour plan list) ──────────────────────

  void _prevPlansMonth() {
    setState(() => _plansMonth = DateTime(_plansMonth.year, _plansMonth.month - 1));
    _loadTourPlanModels();
  }

  void _nextPlansMonth() {
    setState(() => _plansMonth = DateTime(_plansMonth.year, _plansMonth.month + 1));
    _loadTourPlanModels();
  }

  // ── Form actions ──────────────────────────────────────────────────

  void _resetForm() {
    setState(() {
      _formCategoryId = null;
      _gstRate = 0;
      _formDate = DateTime.now();
      _isEditMode = false;
      _selectedAttachments = [];
      _attachmentError = null;
    });
    _amountCtrl.clear();
    _descriptionCtrl.clear();
    _receiptUrlCtrl.clear();
  }

  // ── File Picker & Validation ──────────────────────────────────────
  static const _allowedExtensions = ['jpg', 'jpeg', 'png', 'pdf', 'doc', 'docx'];
  static const _maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB

  Future<void> _pickAttachments() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
        allowMultiple: true,
      );

      if (!mounted) return;

      if (result != null && result.files.isNotEmpty) {
        List<PlatformFile> validFiles = [];
        String? error;

        for (final file in result.files) {
          // Validate file size (5 MB max)
          if (file.size > _maxFileSizeBytes) {
            error = '${file.name} exceeds 5 MB limit';
            break;
          }
          validFiles.add(file);
        }

        setState(() {
          if (error != null) {
            _attachmentError = error;
            _selectedAttachments = validFiles;
          } else {
            _attachmentError = null;
            _selectedAttachments = [
              ..._selectedAttachments,
              ...validFiles,
            ];
          }
        });
      }
    } catch (e) {
      debugPrint('File picker error: $e');
      if (!mounted) return;
      _showError('Failed to pick files: $e');
    }
  }

  void _removeAttachment(PlatformFile file) {
    setState(() {
      _selectedAttachments.removeWhere((f) => f.name == file.name);
      _attachmentError = null;
    });
  }

  Future<void> _submitExpense() async {
    if (_selectedTourPlanId == null || _formCategoryId == null) {
      _showError('Please select a tour plan and category.');
      return;
    }
    final amountStr = _amountCtrl.text.replaceAll(',', '');
    final amount = double.tryParse(amountStr) ?? 0;
    if (amount <= 0) {
      _showError('Please enter a valid amount greater than 0.');
      return;
    }

    setState(() => _isSaving = true);

    final body = {
      'tourPlanId': _selectedTourPlanId,
      'categoryId': _formCategoryId,
      'amount': amount,
      'gstRate': _gstRate,
      'expenseDate': DateFormat('yyyy-MM-dd').format(_formDate),
      'description': _descriptionCtrl.text.trim(),
      'receiptUrl': _receiptUrlCtrl.text.trim().isEmpty ? null : _receiptUrlCtrl.text.trim(),
    };

    try {
      // If there are attachments, use multipart request
      if (_selectedAttachments.isNotEmpty) {
        final attachmentDocs = <MapEntry<String, Uint8List>>[];
        for (final file in _selectedAttachments) {
          if (file.bytes != null) {
            attachmentDocs.add(MapEntry(file.name, file.bytes!));
          }
        }

        final res = _isEditMode && _selectedExpense != null
            ? await ApiService.putMultipartFull(
                UrlApi.expense(_selectedExpense!.id),
                body.cast<String, String>(),
                documents: attachmentDocs,
              )
            : await ApiService.postMultipartFull(
                UrlApi.expenses,
                body.cast<String, String>(),
                documents: attachmentDocs,
              );

        if (!mounted) return;
        setState(() => _isSaving = false);

        if (res['success'] == true) {
          _resetForm();
          setState(() => _selectedExpense = null);
          await _loadExpenses();
        } else {
          _showError(res['error']?.toString() ?? 'Failed to save expense');
        }
      } else {
        // No attachments, use regular request
        final res = _isEditMode && _selectedExpense != null
            ? await ApiService.put(UrlApi.expense(_selectedExpense!.id), body)
            : await ApiService.post(UrlApi.expenses, body, auth: true);

        if (!mounted) return;
        setState(() => _isSaving = false);

        if (res['success'] == true) {
          _resetForm();
          setState(() => _selectedExpense = null);
          await _loadExpenses();
        } else {
          _showError(res['error']?.toString() ?? 'Failed to save expense');
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError('Error: ${e.toString()}');
    }
  }

  Future<void> _deleteExpense() async {
    if (_selectedExpense == null) return;

    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Delete Expense'),
        content: const Text('This expense will be permanently deleted. Continue?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final res = await ApiService.delete(UrlApi.expense(_selectedExpense!.id));
    if (!mounted) return;

    if (res['success'] == true) {
      setState(() => _selectedExpense = null);
      await _loadExpenses();
    } else {
      _showError(res['error']?.toString() ?? 'Failed to delete expense');
    }
  }

  void _enterEditMode() {
    if (_selectedExpense == null) return;
    final e = _selectedExpense!;
    setState(() {
      _formCategoryId = e.categoryId;
      _gstRate = e.gstRate;
      _formDate = e.expenseDate;
      _isEditMode = true;
    });
    _amountCtrl.text = e.amount.toStringAsFixed(2);
    _descriptionCtrl.text = e.description ?? '';
    _receiptUrlCtrl.text = e.receiptUrl ?? '';
  }

  Future<void> _exportCsv() async {
    if (_selectedTourPlanId == null) return;
    final params = <String, String>{
      'tourPlanId': '$_selectedTourPlanId',
      'format': 'csv',
    };
    final res = await ApiService.get(UrlApi.expensesExport, queryParams: params);
    if (!mounted) return;
    if (res['success'] == false) {
      _showError(res['error']?.toString() ?? 'Export failed');
    }
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  // ── Navigation ────────────────────────────────────────────────────

  void _onMobileAddTap() {
    context.pushNamed(
      'addExpense',
      extra: {
        'tourPlanId': _selectedTourPlanId,
        'categories': _categories,
      },
    ).then((_) => _loadExpenses());
  }

  void _onTourPlanModelTap(TourPlanModel plan) {
    context.pushNamed(
      'tourPlanExpenses',
      pathParameters: {'planId': plan.id},
      extra: plan,
    );
  }

  void _onMobileExpenseTap(ExpenseModel e) {
    context.pushNamed('expenseDetails', extra: e).then((_) => _loadExpenses());
  }

  @override
  Widget build(BuildContext context) {
    return ExpensesView(
      // Mobile tour plan list
      tourPlanModels: _tourPlanModels,
      plansMonth: _plansMonth,
      plansLoading: _plansLoading,
      onPrevPlansMonth: _prevPlansMonth,
      onNextPlansMonth: _nextPlansMonth,
      onTourPlanModelTap: _onTourPlanModelTap,
      // Tablet/web tour plan selector
      tourPlans: _tourPlans,
      selectedTourPlanId: _selectedTourPlanId,
      selectedMonth: _selectedMonth,
      statusFilter: _statusFilter,
      categories: _categories,
      expenses: _expenses,
      summary: _summary,
      selectedExpense: _selectedExpense,
      isLoading: _isLoading,
      error: _error,
      formCategoryId: _formCategoryId,
      amountCtrl: _amountCtrl,
      gstRate: _gstRate,
      formDate: _formDate,
      descriptionCtrl: _descriptionCtrl,
      receiptUrlCtrl: _receiptUrlCtrl,
      isSaving: _isSaving,
      onTourPlanChanged: (id) {
        setState(() {
          _selectedTourPlanId = id;
          _selectedExpense = null;
        });
        _loadExpenses();
      },
      onMonthChanged: (m) {
        setState(() {
          _selectedMonth = m;
          _selectedExpense = null;
        });
        _loadExpenses();
      },
      onStatusFilterChanged: (s) {
        setState(() {
          _statusFilter = s;
          _selectedExpense = null;
        });
        _loadExpenses();
      },
      onExpenseTap: _onMobileExpenseTap,
      onExpenseSelected: (e) => setState(() => _selectedExpense = e),
      onAddTap: _onMobileAddTap,
      onCategoryChanged: (c) => setState(() => _formCategoryId = c.id),
      onGstRateChanged: (r) => setState(() => _gstRate = r),
      onFormDateChanged: (d) => setState(() => _formDate = d),
      onSubmit: _submitExpense,
      onEditExpense: _enterEditMode,
      onDeleteExpense: _deleteExpense,
      onExportCsv: _exportCsv,
      onRefresh: _loadExpenses,
      // Deadline warning
      shouldShowDeadlineWarning: _shouldShowDeadlineWarning,
      daysUntilDeadline: _daysUntilDeadline,
      monthlySubmissionStatus: _monthlySubmissionStatus,
    );
  }
}
