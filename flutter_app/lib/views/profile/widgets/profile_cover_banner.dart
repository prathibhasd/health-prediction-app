// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_typography.dart';

/// Full-width cover photo banner.
/// Falls back to a primary→indigo gradient when [coverUrl] is null.
/// If [onUpload] is provided an "Upload Cover" button is shown (edit mode).
class ProfileCoverBanner extends StatelessWidget {
  final String?            coverUrl;
  final double             height;
  final ValueChanged<String>? onUpload; // null = view mode

  const ProfileCoverBanner({
    super.key,
    this.coverUrl,
    this.height = 140,
    this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width:  double.infinity,
          height: height,
          decoration: BoxDecoration(
            gradient: coverUrl == null || coverUrl!.isEmpty
                ? const LinearGradient(
                    colors: [Color(0xFF0071E3), Color(0xFF5856D6)],
                    begin:  Alignment.topLeft,
                    end:    Alignment.bottomRight,
                  )
                : null,
            image: coverUrl != null && coverUrl!.isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(coverUrl!),
                    fit:   BoxFit.cover,
                  )
                : null,
          ),
        ),
        if (onUpload != null)
          Positioned(
            top:   12,
            right: 12,
            child: GestureDetector(
              onTap: () => _pickUrl(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color:        CupertinoColors.white.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: CupertinoColors.white.withOpacity(0.40),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.camera,
                        size: 13, color: CupertinoColors.white),
                    const SizedBox(width: 5),
                    Text('Upload Cover',
                        style: AppTypography.caption.copyWith(
                          color:      CupertinoColors.white,
                          fontWeight: FontWeight.w600,
                          fontSize:   12,
                        )),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _pickUrl(BuildContext context) async {
    final ctrl = TextEditingController();
    final url  = await showCupertinoDialog<String>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title:   const Text('Cover Photo URL'),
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
