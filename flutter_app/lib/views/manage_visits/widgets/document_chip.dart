import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';

/// Pill chip that represents a document attachment.
/// Shows a file icon and the filename (truncated if needed).
class DocumentChip extends StatelessWidget {
  final String filename;
  final VoidCallback? onTap;

  const DocumentChip({super.key, required this.filename, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isPdf = filename.toLowerCase().endsWith('.pdf');
    final icon = isPdf ? CupertinoIcons.doc_fill : CupertinoIcons.doc;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.appleGray6,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.separator),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppColors.primary),
            const SizedBox(width: 5),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                filename,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
