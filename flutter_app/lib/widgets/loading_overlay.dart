// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Semi-transparent loading overlay.
///
/// Contained usage (wrap a widget):
/// ```dart
/// Stack(children: [
///   myContent,
///   if (isLoading) const LoadingOverlay(),
/// ])
/// ```
///
/// Fullscreen usage:
/// ```dart
/// if (isLoading) const LoadingOverlay(fullscreen: true, message: 'Saving…'),
/// ```
class LoadingOverlay extends StatelessWidget {
  final bool    fullscreen;
  final String? message;

  const LoadingOverlay({
    super.key,
    this.fullscreen = false,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    final inner = Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color:        AppColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color:      Color(0x22000000),
              blurRadius: 20,
              offset:     Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CupertinoActivityIndicator(radius: 14),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(message!,
                  style: AppTypography.subheadline.copyWith(
                    color:    AppColors.textSecondary,
                    fontSize: 14,
                  )),
            ],
          ],
        ),
      ),
    );

    if (fullscreen) {
      return Container(
        color: const Color(0x80000000),
        child: inner,
      );
    }

    return Container(
      color: AppColors.systemBackground.withOpacity(0.60),
      child: inner,
    );
  }
}
