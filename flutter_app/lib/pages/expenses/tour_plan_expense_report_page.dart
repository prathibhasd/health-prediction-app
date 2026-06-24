// Consolidated expense report form for one tour plan.
// All categories on one screen — single Submit saves everything at once.
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/expense_model.dart';
import '../../models/tour_plan_model.dart';
import '../../url_api.dart';
import '../../views/expenses/widgets/expense_report_attachments_section.dart';
import '../../views/expenses/widgets/gst_rate_picker.dart';

// ── State per category row ─────────────────────────────────────────────────────

class _CategoryEntry {
  final ExpenseCategoryModel category;
  final TextEditingController amountCtrl;
  final TextEditingController descCtrl;
  double gstRate;

  _CategoryEntry({required this.category})
      : amountCtrl = TextEditingController(),
        descCtrl = TextEditingController(),
        gstRate = 0;

  bool get hasAmount {
    final v = double.tryParse(amountCtrl.text.replaceAll(',', '')) ?? 0;
    return v > 0;
  }

  double get parsedAmount => double.tryParse(amountCtrl.text.replaceAll(',', '')) ?? 0;

  void dispose() {
    amountCtrl.dispose();
    descCtrl.dispose();
  }
}

// ── Page ──────────────────────────────────────────────────────────────────────

class TourPlanExpenseReportPage extends StatefulWidget {
  final TourPlanModel plan;
  final List<ExpenseCategoryModel> categories;

  const TourPlanExpenseReportPage({
    super.key,
    required this.plan,
    required this.categories,
  });

  @override
  State<TourPlanExpenseReportPage> createState() => _TourPlanExpenseReportPageState();
}

class _TourPlanExpenseReportPageState extends State<TourPlanExpenseReportPage> {
  late List<_CategoryEntry> _entries;
  DateTime _date = DateTime.now();
  bool _isSaving = false;
  String? _error;
  List<PlatformFile> _attachments = [];
  String? _attachmentError;

  static const _allowedExtensions = ['jpg', 'jpeg', 'png', 'pdf', 'doc', 'docx'];
  static const _maxFileSizeBytes = 5 * 1024 * 1024;

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  void initState() {
    super.initState();
    // Use the tour plan's date as the default expense date
    _date = widget.plan.date;
    _entries = widget.categories.map((c) => _CategoryEntry(category: c)).toList();
  }

  @override
  void dispose() {
    for (final e in _entries) {
      e.dispose();
    }
    super.dispose();
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    final filled = _entries.where((e) => e.hasAmount).toList();
    if (filled.isEmpty) {
      setState(() => _error = 'Please enter an amount for at least one category.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final planIntId = int.tryParse(widget.plan.id) ?? 0;
    final dateStr = DateFormat('yyyy-MM-dd').format(_date);

    final itemMaps = filled
        .map((e) => <String, String>{
              'categoryId': '${e.category.id}',
              'amount': '${e.parsedAmount}',
              'gstRate': '${e.gstRate}',
              'description': e.descCtrl.text.trim(),
            })
        .toList();

    final fields = <String, String>{
      'tourPlanId': '$planIntId',
      'expenseDate': dateStr,
      'items': jsonEncode(itemMaps),
    };

    final attachmentDocs = <MapEntry<String, Uint8List>>[];
    for (final f in _attachments) {
      if (f.bytes != null) {
        attachmentDocs.add(MapEntry(f.name, f.bytes!));
      }
    }
    if (attachmentDocs.length != _attachments.length) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _attachmentError =
            'Some files could not be read. Re-select files (enable file access) or try smaller files.';
      });
      return;
    }

    try {
      final res = await ApiService.postMultipartFull(
        UrlApi.expensesReportBatch,
        fields,
        documents: attachmentDocs,
      );

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (res['success'] == true) {
        context.pop(true);
      } else {
        setState(() => _error = res['error']?.toString() ?? 'Failed to save expense report');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Error: $e';
      });
    }
  }

  Future<void> _pickAttachments() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
        allowMultiple: true,
        withData: true,
      );
      if (!mounted) return;
      if (result == null || result.files.isEmpty) return;

      final valid = <PlatformFile>[];
      String? err;
      for (final file in result.files) {
        if (file.size > _maxFileSizeBytes) {
          err = '${file.name} exceeds 5 MB limit';
          break;
        }
        valid.add(file);
      }
      setState(() {
        if (err != null) {
          _attachmentError = err;
          _attachments = [..._attachments, ...valid];
        } else {
          _attachmentError = null;
          _attachments = [..._attachments, ...valid];
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Failed to pick files: $e');
    }
  }

  void _removeAttachmentAt(int index) {
    setState(() {
      _attachments.removeAt(index);
      _attachmentError = null;
    });
  }

  // ── Date picker ────────────────────────────────────────────────────────────

  void _pickDate() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 280,
        color: AppColors.cardBackground,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CupertinoButton(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.pop(context),
                ),
                CupertinoButton(
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w600)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: _date,
                maximumDate: DateTime.now(),
                onDateTimeChanged: (d) => setState(() => _date = d),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(bottom: BorderSide(color: AppColors.separator, width: 0.5)),
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.xmark, color: AppColors.primary, size: 18),
        ),
        middle: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Expense Report', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700)),
            Text(widget.plan.bloodBankName, style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      ),
      child: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              children: [
                // ── Date row ─────────────────────────────────────────
                _SectionCard(
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Row(
                        children: [
                          const Icon(CupertinoIcons.calendar, size: 18, color: AppColors.primary),
                          const SizedBox(width: 12),
                          Text('Expense Date',
                              style: AppTypography.subheadline
                                  .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
                          const Spacer(),
                          Text(_dateFmt.format(_date),
                              style: AppTypography.subheadline
                                  .copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 6),
                          const Icon(CupertinoIcons.chevron_right, size: 12, color: AppColors.textTertiary),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Categories header ─────────────────────────────────
                Text('Add Expenses',
                    style: AppTypography.footnote
                        .copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
                const SizedBox(height: 8),

                // ── Category rows ─────────────────────────────────────
                _SectionCard(
                  child: Column(
                    children: [
                      for (int i = 0; i < _entries.length; i++) ...[
                        if (i > 0)
                          Container(
                            height: 0.5,
                            margin: const EdgeInsets.only(left: 16),
                            color: AppColors.separator,
                          ),
                        _CategoryRow(
                          entry: _entries[i],
                          onChanged: () => setState(() {}),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                Text(
                  'Attachments (optional)',
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                ),
                const SizedBox(height: 8),
                _SectionCard(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: ExpenseReportAttachmentsSection(
                      files: _attachments,
                      errorMessage: _attachmentError,
                      onAdd: _pickAttachments,
                      onRemoveAt: _removeAttachmentAt,
                    ),
                  ),
                ),

                // ── Error ─────────────────────────────────────────────
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(CupertinoIcons.exclamationmark_circle, size: 16, color: AppColors.danger),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!, style: AppTypography.footnote.copyWith(color: AppColors.danger)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),

            // ── Sticky submit button ──────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                decoration: const BoxDecoration(
                  color: AppColors.cardBackground,
                  border: Border(top: BorderSide(color: AppColors.separator, width: 0.5)),
                ),
                child: GestureDetector(
                  onTap: _isSaving ? null : _submit,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: _isSaving ? null : const LinearGradient(colors: AppColors.gradientBlueIndigo),
                      color: _isSaving ? AppColors.separator : null,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: _isSaving
                          ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                          : Text(
                              'Submit Expense Report',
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
    );
  }
}

// ── _CategoryRow ──────────────────────────────────────────────────────────────

class _CategoryRow extends StatefulWidget {
  final _CategoryEntry entry;
  final VoidCallback onChanged;

  const _CategoryRow({required this.entry, required this.onChanged});

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow> {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    widget.entry.amountCtrl.addListener(_onAmountChanged);
  }

  @override
  void dispose() {
    widget.entry.amountCtrl.removeListener(_onAmountChanged);
    super.dispose();
  }

  void _onAmountChanged() {
    final hasAmount = widget.entry.hasAmount;
    if (hasAmount && !_expanded) {
      setState(() => _expanded = true);
    }
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final color = e.category.color;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ─────────────────────────────────────────
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(CupertinoIcons.creditcard, size: 16, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    e.category.name,
                    style: AppTypography.subheadline.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Amount field
                SizedBox(
                  width: 110,
                  child: CupertinoTextField(
                    controller: e.amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    placeholder: '₹ Amount',
                    textAlign: TextAlign.right,
                    style: AppTypography.subheadline.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    placeholderStyle: AppTypography.subheadline.copyWith(
                      color: AppColors.textTertiary,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.systemBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.separator),
                    ),
                  ),
                ),
              ],
            ),

            // ── Expanded: GST + description ────────────────────────
            if (_expanded) ...[
              const SizedBox(height: 12),
              Text('GST Rate',
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              GstRatePicker(
                selected: e.gstRate,
                onChanged: (r) {
                  setState(() => e.gstRate = r);
                  widget.onChanged();
                },
              ),
              const SizedBox(height: 10),
              CupertinoTextField(
                controller: e.descCtrl,
                placeholder: 'Description (optional)',
                maxLines: 2,
                minLines: 1,
                style: AppTypography.footnote.copyWith(color: AppColors.textPrimary),
                placeholderStyle: AppTypography.footnote.copyWith(color: AppColors.textTertiary),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.systemBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.separator),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── _SectionCard ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }
}
