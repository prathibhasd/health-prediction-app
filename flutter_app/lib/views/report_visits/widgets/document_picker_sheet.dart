import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/collection_report_model.dart';

/// Bottom sheet listing attached documents with an "Add Photo / Add File" option.
/// In read-only mode the add buttons are hidden.
class DocumentPickerSheet extends StatelessWidget {
  final List<CollectionDocument> documents;
  final bool readOnly;
  final VoidCallback? onAddPhoto;
  final VoidCallback? onAddFile;
  final ValueChanged<CollectionDocument>? onRemove;

  const DocumentPickerSheet({
    super.key,
    required this.documents,
    this.readOnly = false,
    this.onAddPhoto,
    this.onAddFile,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.appleSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.appleSecondary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(
                  'Documents',
                  style: AppTypography.headline.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (!readOnly)
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(CupertinoIcons.xmark_circle_fill,
                        color: AppColors.appleGray2, size: 22),
                  ),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.appleSecondary),
          if (documents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No documents attached.',
                style: AppTypography.subheadline.copyWith(color: AppColors.appleLabelSecondary),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: documents.length,
              separatorBuilder: (_, __) => Container(
                height: 1,
                margin: const EdgeInsets.only(left: 52),
                color: AppColors.appleSecondary,
              ),
              itemBuilder: (_, i) => _DocRow(
                doc: documents[i],
                readOnly: readOnly,
                onRemove: onRemove != null ? () => onRemove!(documents[i]) : null,
              ),
            ),
          if (!readOnly) ...[
            Container(height: 1, color: AppColors.appleSecondary),
            _AddButton(
              icon: CupertinoIcons.camera,
              label: 'Add Photo',
              onTap: onAddPhoto,
            ),
            Container(height: 1, margin: const EdgeInsets.only(left: 52), color: AppColors.appleSecondary),
            _AddButton(
              icon: CupertinoIcons.doc_text,
              label: 'Add File',
              onTap: onAddFile,
            ),
          ],
          SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
        ],
      ),
    );
  }
}

class _DocRow extends StatelessWidget {
  final CollectionDocument doc;
  final bool readOnly;
  final VoidCallback? onRemove;

  const _DocRow({required this.doc, required this.readOnly, this.onRemove});

  IconData get _icon {
    switch (doc.fileType) {
      case 'receipt': return CupertinoIcons.money_dollar_circle;
      case 'form':    return CupertinoIcons.doc_text_fill;
      case 'photo':   return CupertinoIcons.photo;
      default:        return CupertinoIcons.doc_fill;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.appleBlue.withOpacity(0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(_icon, size: 18, color: AppColors.appleBlue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.filename,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.appleLabelPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  doc.fileType,
                  style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary),
                ),
              ],
            ),
          ),
          if (!readOnly && onRemove != null)
            GestureDetector(
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(CupertinoIcons.trash, size: 18, color: AppColors.appleRed),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _AddButton({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.appleGreen.withOpacity(0.10),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: AppColors.appleGreen),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTypography.subheadline.copyWith(color: AppColors.appleGreen),
            ),
          ],
        ),
      ),
    );
  }
}
