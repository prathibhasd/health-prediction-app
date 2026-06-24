// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/expense_model.dart';
import 'widgets/category_picker.dart';
import 'widgets/gst_preview_card.dart';
import 'widgets/gst_rate_picker.dart';

/// Shared form used by both AddExpensePage (mobile full-screen) and
/// the web/tablet inline add panel. Stateless — parent owns all state.
class AddExpenseForm extends StatelessWidget {
  final List<ExpenseCategoryModel> categories;
  final int? selectedCategoryId;
  final TextEditingController amountCtrl;
  final double gstRate;
  final DateTime expenseDate;
  final TextEditingController descriptionCtrl;
  final TextEditingController receiptUrlCtrl;
  final List<PlatformFile> selectedAttachments;
  final String? attachmentError;

  // Callbacks
  final ValueChanged<ExpenseCategoryModel> onCategoryChanged;
  final ValueChanged<double> onGstRateChanged;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onAddAttachments;
  final ValueChanged<PlatformFile> onRemoveAttachment;

  // Mobile vs web: on mobile we use a grid picker; on web a dropdown
  final bool useMobilePicker;

  const AddExpenseForm({
    super.key,
    required this.categories,
    required this.selectedCategoryId,
    required this.amountCtrl,
    required this.gstRate,
    required this.expenseDate,
    required this.descriptionCtrl,
    required this.receiptUrlCtrl,
    required this.selectedAttachments,
    this.attachmentError,
    required this.onCategoryChanged,
    required this.onGstRateChanged,
    required this.onDateChanged,
    required this.onAddAttachments,
    required this.onRemoveAttachment,
    this.useMobilePicker = true,
  });

  double get _parsedAmount => double.tryParse(amountCtrl.text.replaceAll(',', '')) ?? 0;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // ── Category ─────────────────────────────────────────────────
        const _SectionHeader(title: 'Category'),
        const SizedBox(height: 10),
        if (useMobilePicker)
          CategoryPicker(
            categories: categories,
            selectedId: selectedCategoryId,
            onSelected: onCategoryChanged,
          )
        else
          CategoryDropdown(
            categories: categories,
            selectedId: selectedCategoryId,
            onSelected: onCategoryChanged,
          ),

        const SizedBox(height: 20),

        // ── Amount ───────────────────────────────────────────────────
        const _SectionHeader(title: 'Amount'),
        const SizedBox(height: 10),
        _AmountField(controller: amountCtrl),

        const SizedBox(height: 20),

        // ── GST Rate ─────────────────────────────────────────────────
        const _SectionHeader(title: 'GST Rate'),
        const SizedBox(height: 10),
        GstRatePicker(selected: gstRate, onChanged: onGstRateChanged),

        // GST preview card (shown when amount > 0)
        if (_parsedAmount > 0) ...[
          const SizedBox(height: 12),
          GstPreviewCard(amount: _parsedAmount, gstRate: gstRate),
        ],

        const SizedBox(height: 20),

        // ── Date ─────────────────────────────────────────────────────
        const _SectionHeader(title: 'Expense Date'),
        const SizedBox(height: 10),
        _DateField(
          date: expenseDate,
          onChanged: onDateChanged,
        ),

        const SizedBox(height: 20),

        // ── Description ──────────────────────────────────────────────
        const _SectionHeader(title: 'Description'),
        const SizedBox(height: 10),
        _TextArea(
          controller: descriptionCtrl,
          placeholder: 'Optional notes about this expense',
          maxLines: 4,
        ),

        const SizedBox(height: 20),

        // ── Receipt URL ──────────────────────────────────────────────
        const _SectionHeader(title: 'Receipt URL (optional)'),
        const SizedBox(height: 10),
        _TextField(
          controller: receiptUrlCtrl,
          placeholder: 'https://…',
          keyboardType: TextInputType.url,
        ),

        const SizedBox(height: 20),

        // ── Attachments ──────────────────────────────────────────────
        const _SectionHeader(title: 'Add Attachments (optional)'),
        const SizedBox(height: 10),
        _AttachmentsSection(
          selectedFiles: selectedAttachments,
          errorMessage: attachmentError,
          onAddAttachments: onAddAttachments,
          onRemoveAttachment: onRemoveAttachment,
        ),
      ],
    );
  }
}

// ── Private helpers ───────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) => Text(
        title,
        style: AppTypography.footnote.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          fontSize: 12,
          letterSpacing: 0.5,
        ),
      );
}

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  const _AmountField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.systemBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.separator),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(
              '₹',
              style: AppTypography.title2.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Container(width: 1, height: 40, color: AppColors.separator),
          Expanded(
            child: CupertinoTextField(
              controller: controller,
              placeholder: '0.00',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              style: AppTypography.title2.copyWith(
                color: AppColors.textPrimary,
              ),
              placeholderStyle: AppTypography.title2.copyWith(
                color: AppColors.textTertiary,
              ),
              decoration: null,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  static final _fmt = DateFormat('d MMM yyyy');

  const _DateField({required this.date, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.systemBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.separator),
        ),
        child: Row(
          children: [
            const Icon(CupertinoIcons.calendar, size: 17, color: AppColors.primary),
            const SizedBox(width: 10),
            Text(
              _fmt.format(date),
              style: AppTypography.subheadline.copyWith(
                color: AppColors.textPrimary,
                fontSize: 15,
              ),
            ),
            const Spacer(),
            const Icon(CupertinoIcons.chevron_right, size: 13, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    DateTime picked = date;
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
                  onPressed: () => Navigator.of(context).pop(),
                ),
                CupertinoButton(
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w600)),
                  onPressed: () {
                    onChanged(picked);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: date,
                maximumDate: DateTime.now(),
                onDateTimeChanged: (d) => picked = d,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  final TextEditingController controller;
  final String placeholder;
  final TextInputType? keyboardType;

  const _TextField({
    required this.controller,
    required this.placeholder,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.systemBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.separator),
      ),
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        keyboardType: keyboardType,
        style: AppTypography.subheadline.copyWith(
          color: AppColors.textPrimary,
          fontSize: 15,
        ),
        placeholderStyle: AppTypography.subheadline.copyWith(
          color: AppColors.textTertiary,
          fontSize: 15,
        ),
        decoration: null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }
}

class _TextArea extends StatelessWidget {
  final TextEditingController controller;
  final String placeholder;
  final int maxLines;

  const _TextArea({
    required this.controller,
    required this.placeholder,
    required this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.systemBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.separator),
      ),
      child: CupertinoTextField(
        controller: controller,
        placeholder: placeholder,
        maxLines: maxLines,
        style: AppTypography.subheadline.copyWith(
          color: AppColors.textPrimary,
          fontSize: 15,
        ),
        placeholderStyle: AppTypography.subheadline.copyWith(
          color: AppColors.textTertiary,
          fontSize: 15,
        ),
        decoration: null,
        padding: const EdgeInsets.all(14),
      ),
    );
  }
}

// ── Attachments Section ──────────────────────────────────────────────

class _AttachmentsSection extends StatelessWidget {
  final List<PlatformFile> selectedFiles;
  final String? errorMessage;
  final VoidCallback onAddAttachments;
  final ValueChanged<PlatformFile> onRemoveAttachment;

  const _AttachmentsSection({
    required this.selectedFiles,
    required this.errorMessage,
    required this.onAddAttachments,
    required this.onRemoveAttachment,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Upload button
        GestureDetector(
          onTap: onAddAttachments,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.systemBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.primary, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(CupertinoIcons.cloud_upload, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Upload Attachments',
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Error message
        if (errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            errorMessage!,
            style: AppTypography.caption.copyWith(
              color: CupertinoColors.destructiveRed,
              fontSize: 12,
            ),
          ),
        ],

        // Selected files list
        if (selectedFiles.isNotEmpty) ...[
          const SizedBox(height: 12),
          _AttachmentsGrid(
            files: selectedFiles,
            onRemove: onRemoveAttachment,
          ),
        ],
      ],
    );
  }
}

// ── Attachments Grid ─────────────────────────────────────────────────

class _AttachmentsGrid extends StatelessWidget {
  final List<PlatformFile> files;
  final ValueChanged<PlatformFile> onRemove;

  const _AttachmentsGrid({
    required this.files,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.systemBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.separator),
      ),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: files
            .map((file) => _AttachmentCard(
                  file: file,
                  onRemove: () => onRemove(file),
                ))
            .toList(),
      ),
    );
  }
}

// ── Attachment Card ──────────────────────────────────────────────────

class _AttachmentCard extends StatelessWidget {
  final PlatformFile file;
  final VoidCallback onRemove;

  const _AttachmentCard({
    required this.file,
    required this.onRemove,
  });

  IconData _getFileIcon(String? extension) {
    if (extension == null) return CupertinoIcons.doc;
    final ext = extension.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif'].contains(ext)) {
      return CupertinoIcons.photo;
    } else if (ext == 'pdf') {
      return CupertinoIcons.doc_text;
    } else if (['doc', 'docx'].contains(ext)) {
      return CupertinoIcons.doc;
    }
    return CupertinoIcons.doc;
  }

  String get _displayName {
    final name = file.name;
    if (name.length > 20) {
      return '${name.substring(0, 17)}...';
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.separator),
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _getFileIcon(file.extension),
                size: 32,
                color: AppColors.primary,
              ),
              const SizedBox(height: 6),
              Text(
                _displayName,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                  fontSize: 11,
                  color: AppColors.textPrimary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _formatFileSize(file.size),
                  style: AppTypography.caption.copyWith(
                    fontSize: 10,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Remove button
        Positioned(
          top: -4,
          right: -4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              decoration: BoxDecoration(
                color: CupertinoColors.destructiveRed,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: const Icon(
                CupertinoIcons.xmark,
                color: CupertinoColors.white,
                size: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
