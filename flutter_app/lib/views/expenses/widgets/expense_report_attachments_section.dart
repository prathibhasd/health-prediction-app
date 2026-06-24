import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Multi-file picker + list for the tour-plan expense report screen.
class ExpenseReportAttachmentsSection extends StatelessWidget {
  final List<PlatformFile> files;
  final String? errorMessage;
  final VoidCallback onAdd;
  final void Function(int index) onRemoveAt;

  const ExpenseReportAttachmentsSection({
    super.key,
    required this.files,
    required this.errorMessage,
    required this.onAdd,
    required this.onRemoveAt,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: onAdd,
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
                const Icon(CupertinoIcons.paperclip, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  'Add attachments',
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
        if (files.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(files.length, (i) {
              final f = files[i];
              return _FileChip(
                label: f.name,
                onRemove: () => onRemoveAt(i),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _FileChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _FileChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final display = label.length > 28 ? '${label.substring(0, 25)}…' : label;
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.systemBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.separator),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(CupertinoIcons.doc, size: 14, color: AppColors.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              display,
              style: AppTypography.caption.copyWith(color: AppColors.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(CupertinoIcons.xmark_circle_fill, size: 18, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}
