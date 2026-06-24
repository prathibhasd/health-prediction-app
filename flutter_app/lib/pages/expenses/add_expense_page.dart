// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/expense_model.dart';
import '../../url_api.dart';
import '../../views/expenses/add_expense_form.dart';

/// Mobile full-screen page for adding a new expense.
/// Receives { tourPlanId: int?, categories: List<ExpenseCategoryModel> } via GoRouter extra.
class AddExpensePage extends StatefulWidget {
  final int? tourPlanId;
  final List<ExpenseCategoryModel> categories;

  /// When non-null, the form is in edit mode pre-populated with this expense.
  final ExpenseModel? editExpense;

  const AddExpensePage({
    super.key,
    required this.tourPlanId,
    required this.categories,
    this.editExpense,
  });

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  late List<ExpenseCategoryModel> _categories;
  int? _categoryId;
  double _gstRate = 0;
  DateTime _date = DateTime.now();
  final _amountCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _receiptUrlCtrl = TextEditingController();
  List<PlatformFile> _selectedAttachments = [];
  String? _attachmentError;
  bool _isSaving = false;

  bool get _isEdit => widget.editExpense != null;

  @override
  void initState() {
    super.initState();
    _categories = List.of(widget.categories);
    if (_categories.isEmpty) _fetchCategories();
    final e = widget.editExpense;
    if (e != null) {
      _categoryId = e.categoryId;
      _gstRate = e.gstRate;
      _date = e.expenseDate;
      _amountCtrl.text = e.amount.toStringAsFixed(2);
      _descriptionCtrl.text = e.description ?? '';
      _receiptUrlCtrl.text = e.receiptUrl ?? '';
    }
  }

  Future<void> _fetchCategories() async {
    final res = await ApiService.get(UrlApi.expenseCategories);
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _categories = rows.map((r) => ExpenseCategoryModel.fromJson(r as Map<String, dynamic>)).toList();
      });
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descriptionCtrl.dispose();
    _receiptUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (widget.tourPlanId == null) {
      _showError('No tour plan selected. Please go back and select one.');
      return;
    }
    if (_categoryId == null) {
      _showError('Please select a category.');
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
      'tourPlanId': widget.tourPlanId,
      'categoryId': _categoryId,
      'amount': amount,
      'gstRate': _gstRate,
      'expenseDate': DateFormat('yyyy-MM-dd').format(_date),
      'description': _descriptionCtrl.text.trim(),
      if (_receiptUrlCtrl.text.trim().isNotEmpty) 'receiptUrl': _receiptUrlCtrl.text.trim(),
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

        final res = _isEdit
            ? await ApiService.putMultipartFull(
                UrlApi.expense(widget.editExpense!.id),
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
          debugPrint('[Phase6] Expense added with attachments: ${res['data']?['id']}');
          Navigator.of(context).pop(true);
        } else {
          _showError(res['error']?.toString() ?? 'Failed to add expense');
        }
      } else {
        // No attachments, use regular request
        final res = _isEdit
            ? await ApiService.put(UrlApi.expense(widget.editExpense!.id), body)
            : await ApiService.post(UrlApi.expenses, body, auth: true);

        if (!mounted) return;
        setState(() => _isSaving = false);

        if (res['success'] == true) {
          debugPrint('[Phase6] Expense added: ${res['data']?['id']}');
          Navigator.of(context).pop(true);
        } else {
          _showError(res['error']?.toString() ?? 'Failed to add expense');
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError('Error: ${e.toString()}');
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

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(bottom: BorderSide(color: AppColors.separator, width: 0.5)),
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(CupertinoIcons.xmark, color: AppColors.primary, size: 18),
        ),
        middle: Text(
          _isEdit ? 'Edit Expense' : 'Add Expense',
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
        ),
        trailing: GestureDetector(
          onTap: _isSaving ? null : _save,
          child: _isSaving
              ? const CupertinoActivityIndicator()
              : Text(
                  'Save',
                  style: AppTypography.headline.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0F000000),
                      blurRadius: 24,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.hardEdge,
                child: Stack(
                  children: [
                    AddExpenseForm(
                      categories: _categories,
                      selectedCategoryId: _categoryId,
                      amountCtrl: _amountCtrl,
                      gstRate: _gstRate,
                      expenseDate: _date,
                      descriptionCtrl: _descriptionCtrl,
                      receiptUrlCtrl: _receiptUrlCtrl,
                      selectedAttachments: _selectedAttachments,
                      attachmentError: _attachmentError,
                      onCategoryChanged: (c) => setState(() => _categoryId = c.id),
                      onGstRateChanged: (r) => setState(() => _gstRate = r),
                      onDateChanged: (d) => setState(() => _date = d),
                      onAddAttachments: _pickAttachments,
                      onRemoveAttachment: _removeAttachment,
                    ),
                    // Sticky submit button
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                        color: AppColors.cardBackground,
                        child: GestureDetector(
                          onTap: _isSaving ? null : _save,
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: AppColors.gradientBlueIndigo,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Center(
                              child: _isSaving
                                  ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                                  : Text(
                                      _isEdit ? 'Update Expense' : 'Submit Expense',
                                      style: AppTypography.headline.copyWith(
                                        color: CupertinoColors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
