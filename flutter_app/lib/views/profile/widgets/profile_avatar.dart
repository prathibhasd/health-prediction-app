// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Circular avatar widget.
/// Shows [avatarUrl] if set; falls back to initials on [AppColors.primary].
/// If [onUpload] is provided an edit badge is shown (edit mode).
class ProfileAvatar extends StatelessWidget {
  final String?            avatarUrl;
  final String             initials;
  final double             size;
  final ValueChanged<String>? onUpload; // null = view mode

  const ProfileAvatar({
    super.key,
    required this.initials,
    this.avatarUrl,
    this.size = 88,
    this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width:  size,
          height: size,
          decoration: BoxDecoration(
            shape:       BoxShape.circle,
            color:       AppColors.primary,
            border:      Border.all(color: AppColors.cardBackground, width: 3),
            boxShadow: const [
              BoxShadow(
                color:      Color(0x1A000000),
                blurRadius: 8,
                offset:     Offset(0, 2),
              ),
            ],
            image: avatarUrl != null && avatarUrl!.isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(avatarUrl!),
                    fit:   BoxFit.cover,
                  )
                : null,
          ),
          child: avatarUrl == null || avatarUrl!.isEmpty
              ? Center(
                  child: Text(
                    initials,
                    style: AppTypography.title2.copyWith(
                      color:      CupertinoColors.white,
                      fontWeight: FontWeight.w700,
                      fontSize:   size * 0.34,
                    ),
                  ),
                )
              : null,
        ),
        if (onUpload != null)
          Positioned(
            right:  0,
            bottom: 0,
            child: GestureDetector(
              onTap: () => _pickUrl(context),
              child: Container(
                width:  size * 0.30,
                height: size * 0.30,
                decoration: BoxDecoration(
                  color:  AppColors.primary,
                  shape:  BoxShape.circle,
                  border: Border.all(color: AppColors.cardBackground, width: 2),
                ),
                child: Icon(
                  CupertinoIcons.camera_fill,
                  size:  size * 0.15,
                  color: CupertinoColors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _pickUrl(BuildContext context) async {
    // URL-based for web/cross-platform compatibility.
    // Mobile: replace with image_picker integration when native plugins are available.
    final ctrl = TextEditingController();
    final url  = await showCupertinoDialog<String>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title:   const Text('Avatar URL'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: CupertinoTextField(
            controller:  ctrl,
            placeholder: 'https://…',
            autofocus:   true,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(ctrl.text.trim()),
            child: const Text('Set'),
          ),
        ],
      ),
    );
    if (url != null && url.isNotEmpty) onUpload!(url);
  }
}
