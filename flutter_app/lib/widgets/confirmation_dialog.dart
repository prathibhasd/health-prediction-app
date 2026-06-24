// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';

enum ConfirmationVariant { default_, warning, danger }

/// Apple-style confirmation dialog with optional danger/warning styling.
///
/// Usage:
/// ```dart
/// final confirmed = await ConfirmationDialog.show(
///   context,
///   title:        'Delete Photo',
///   message:      'This cannot be undone.',
///   confirmLabel: 'Delete',
///   variant:      ConfirmationVariant.danger,
/// );
/// if (confirmed == true) { ... }
/// ```
class ConfirmationDialog extends StatelessWidget {
  final String               title;
  final String               message;
  final String               confirmLabel;
  final String               cancelLabel;
  final ConfirmationVariant  variant;
  final VoidCallback         onConfirm;
  final VoidCallback         onCancel;

  const ConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.onConfirm,
    required this.onCancel,
    this.confirmLabel = 'Confirm',
    this.cancelLabel  = 'Cancel',
    this.variant      = ConfirmationVariant.default_,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel  = 'Cancel',
    ConfirmationVariant variant = ConfirmationVariant.default_,
  }) {
    return showCupertinoDialog<bool>(
      context: context,
      builder: (_) => ConfirmationDialog(
        title:        title,
        message:      message,
        confirmLabel: confirmLabel,
        cancelLabel:  cancelLabel,
        variant:      variant,
        onConfirm:    () => Navigator.of(context).pop(true),
        onCancel:     () => Navigator.of(context).pop(false),
      ),
    );
  }

  Color get _confirmColor {
    switch (variant) {
      case ConfirmationVariant.danger:  return AppColors.danger;
      case ConfirmationVariant.warning: return AppColors.warning;
      case ConfirmationVariant.default_: return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title:   Text(title,
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w700,
          )),
      content: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(message,
            style: AppTypography.subheadline.copyWith(
              color: AppColors.textSecondary, fontSize: 14,
            )),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: onCancel,
          child: Text(cancelLabel,
              style: AppTypography.body.copyWith(
                color: AppColors.primary,
              )),
        ),
        CupertinoDialogAction(
          isDestructiveAction: variant == ConfirmationVariant.danger,
          onPressed: onConfirm,
          child: Text(confirmLabel,
              style: AppTypography.body.copyWith(
                color:      _confirmColor,
                fontWeight: FontWeight.w600,
              )),
        ),
      ],
    );
  }
}
