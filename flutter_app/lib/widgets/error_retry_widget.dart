// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

/// Displays an error message with a [Try Again] button.
///
/// Usage:
/// ```dart
/// if (_error != null)
///   ErrorRetryWidget(error: _error!, onRetry: _loadData),
/// ```
class ErrorRetryWidget extends StatelessWidget {
  final String       error;
  final VoidCallback onRetry;

  const ErrorRetryWidget({
    super.key,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width:  60,
              height: 60,
              decoration: BoxDecoration(
                color:        AppColors.danger.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(CupertinoIcons.exclamationmark_circle,
                  size: 28, color: AppColors.danger),
            ),
            const SizedBox(height: 16),
            Text(
              error,
              style: AppTypography.subheadline.copyWith(
                color:    AppColors.textSecondary,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color:        AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border:       Border.all(
                      color: AppColors.primary.withOpacity(0.30)),
                ),
                child: Text('Try Again',
                    style: AppTypography.subheadline.copyWith(
                      color:      AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize:   14,
                    )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
