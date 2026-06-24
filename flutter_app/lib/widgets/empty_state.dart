// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Centered empty state with icon, title, optional message and action button.
///
/// Usage:
/// ```dart
/// EmptyState(
///   icon:        CupertinoIcons.tray,
///   title:       'No DCRs Found',
///   message:     'There are no reports for this period.',
///   actionLabel: 'Refresh',
///   onAction:    () => _load(),
/// )
/// ```
class EmptyState extends StatelessWidget {
  final IconData  icon;
  final String    title;
  final String?   message;
  final String?   actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width:  72,
              height: 72,
              decoration: BoxDecoration(
                color:        AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: AppTypography.headline.copyWith(
                color:      AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize:   17,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: AppTypography.subheadline.copyWith(
                  color:    AppColors.textSecondary,
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              GestureDetector(
                onTap: onAction,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color:        AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    actionLabel!,
                    style: AppTypography.subheadline.copyWith(
                      color:      CupertinoColors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
