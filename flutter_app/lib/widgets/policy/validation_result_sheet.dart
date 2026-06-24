// lib/widgets/policy/validation_result_sheet.dart
//
// ValidationResultSheet — non-dismissible modal bottom-sheet shown after the
// 6-layer policy engine runs, before final expense submission.
//
// Usage:
//   final action = await ValidationResultSheet.show(
//     context,
//     report:  policyService.validateAll(payload),
//     onFixIssues: () { /* scroll to first error in form */ },
//   );
//   if (action == ValidationSheetAction.submit) { ... }
//   if (action == ValidationSheetAction.submitWithWarnings) { ... }
//   // null / fixIssues → user went back to fix things
//
// The sheet never dismisses on its own — it always returns a typed action so
// the caller knows what to do next.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/services/policy_service.dart'
    show
        LayerResult,
        ValidationLayerLabel,
        ValidationReport,
        ValidationStatus;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Return value
// ─────────────────────────────────────────────────────────────────────────────

enum ValidationSheetAction {
  /// All checks passed — caller should proceed with submission.
  submit,
  /// Warnings only — user chose to submit anyway.
  submitWithWarnings,
  /// One or more hard failures — user tapped "Fix Issues" to go back.
  fixIssues,
}

// ─────────────────────────────────────────────────────────────────────────────
// Public entry-point
// ─────────────────────────────────────────────────────────────────────────────

class ValidationResultSheet extends StatelessWidget {
  final ValidationReport report;

  const ValidationResultSheet({super.key, required this.report});

  /// Shows the sheet and returns the user's chosen action (or null if the
  /// Android back button was used — treat as [fixIssues]).
  static Future<ValidationSheetAction?> show(
    BuildContext context, {
    required ValidationReport report,
  }) {
    return showModalBottomSheet<ValidationSheetAction>(
      context:            context,
      isDismissible:      false,
      enableDrag:         false,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => ValidationResultSheet(report: report),
    );
  }

  @override
  Widget build(BuildContext context) => _ValidationResultSheetBody(report: report);
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet body
// ─────────────────────────────────────────────────────────────────────────────

class _ValidationResultSheetBody extends StatelessWidget {
  final ValidationReport report;

  const _ValidationResultSheetBody({required this.report});

  // ── Helpers ────────────────────────────────────────────────────────────────

  void _pop(BuildContext ctx, ValidationSheetAction action) =>
      Navigator.of(ctx).pop(action);

  // ── Chip counts  ───────────────────────────────────────────────────────────

  String get _chipLabel {
    if (report.allPassed)   return '${report.passedCount} passed';
    if (report.anyFailed)   return '${report.failedCount} failed';
    return '${report.warningCount} warning${report.warningCount > 1 ? "s" : ""}';
  }

  Color get _chipColor {
    if (report.anyFailed) return AppColors.danger;
    if (report.anyWarning) return AppColors.warning;
    return AppColors.success;
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Container(
      height: screenH * 0.55,
      decoration: const BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Handle ────────────────────────────────────────────────────────
          const _Handle(),

          // ── Title row ─────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                Text(
                  'Policy check',
                  style: AppTypography.title3.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                _CountChip(label: _chipLabel, color: _chipColor),
                const Spacer(),
                // Summary pass/fail mini-badges
                _MiniBadge(
                  count: report.passedCount,
                  color: AppColors.success,
                  icon:  CupertinoIcons.checkmark_circle_fill,
                ),
                const SizedBox(width: 6),
                if (report.failedCount > 0) ...[
                  _MiniBadge(
                    count: report.failedCount,
                    color: AppColors.danger,
                    icon:  CupertinoIcons.xmark_circle_fill,
                  ),
                  const SizedBox(width: 6),
                ],
                if (report.warningCount > 0)
                  _MiniBadge(
                    count: report.warningCount,
                    color: AppColors.warning,
                    icon:  CupertinoIcons.exclamationmark_circle_fill,
                  ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.separator),

          // ── Layer rows (scrollable) ────────────────────────────────────────
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.zero,
              itemCount:   report.layers.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, indent: 56, color: AppColors.separator),
              itemBuilder: (_, i) => _LayerRow(result: report.layers[i]),
            ),
          ),

          const Divider(height: 1, color: AppColors.separator),

          // ── Bottom action area ────────────────────────────────────────────
          _BottomActionArea(report: report, onAction: (a) => _pop(context, a)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Layer row
// ─────────────────────────────────────────────────────────────────────────────

class _LayerRow extends StatelessWidget {
  final LayerResult result;

  const _LayerRow({required this.result});

  IconData get _icon => switch (result.status) {
    ValidationStatus.passed  => CupertinoIcons.checkmark_circle_fill,
    ValidationStatus.warning => CupertinoIcons.exclamationmark_circle_fill,
    ValidationStatus.failed  => CupertinoIcons.xmark_circle_fill,
  };

  Color get _iconColor => switch (result.status) {
    ValidationStatus.passed  => AppColors.success,
    ValidationStatus.warning => AppColors.warning,
    ValidationStatus.failed  => AppColors.danger,
  };

  Color get _rowBg => switch (result.status) {
    ValidationStatus.passed  => Colors.white,
    ValidationStatus.warning => AppColors.warning.withOpacity(0.03),
    ValidationStatus.failed  => AppColors.danger.withOpacity(0.03),
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _rowBg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status icon
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(_icon, size: 20, color: _iconColor),
                ),
                const SizedBox(width: 12),

                // Layer name + message
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.layer.displayName,
                        style: AppTypography.footnote.copyWith(
                          color:      AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        result.message,
                        style: AppTypography.subheadline.copyWith(
                          color: result.failed
                              ? AppColors.danger
                              : result.warning
                                  ? AppColors.warning
                                  : AppColors.textPrimary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Detail text (only for failed / warning rows)
          if (result.detail != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 16, 10),
              child: Text(
                result.detail!,
                style: AppTypography.caption.copyWith(
                  color: result.failed ? AppColors.danger : AppColors.warning,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom action area — three states
// ─────────────────────────────────────────────────────────────────────────────

class _BottomActionArea extends StatelessWidget {
  final ValidationReport                        report;
  final void Function(ValidationSheetAction)    onAction;

  const _BottomActionArea({required this.report, required this.onAction});

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewPadding.bottom;

    if (report.allPassed) return _SuccessArea(bottom: bottom, onAction: onAction);
    if (report.anyFailed) return _FailedArea(report: report, bottom: bottom, onAction: onAction);
    return _WarningArea(report: report, bottom: bottom, onAction: onAction);
  }
}

// ── All passed ────────────────────────────────────────────────────────────────

class _SuccessArea extends StatelessWidget {
  final double                               bottom;
  final void Function(ValidationSheetAction) onAction;

  const _SuccessArea({required this.bottom, required this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Green success card
          Container(
            width:   double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color:        AppColors.success,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.checkmark_shield_fill,
                  size:  18,
                  color: Colors.white,
                ),
                const SizedBox(width: 10),
                Text(
                  'Ready to submit',
                  style: AppTypography.subheadline.copyWith(
                    color:      Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  'All 6 checks passed',
                  style: AppTypography.caption.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Submit Now button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => onAction(ValidationSheetAction.submit),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:         const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize:   16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Submit Now'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hard failures ─────────────────────────────────────────────────────────────

class _FailedArea extends StatelessWidget {
  final ValidationReport                        report;
  final double                                  bottom;
  final void Function(ValidationSheetAction)    onAction;

  const _FailedArea({
    required this.report,
    required this.bottom,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final issues = report.failedLayers;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Red error card listing all failed layers
          Container(
            width:   double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color:        AppColors.danger.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(color: AppColors.danger.withOpacity(0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.xmark_shield_fill,
                      size:  16,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${issues.length} issue${issues.length > 1 ? "s" : ""} must be fixed',
                      style: AppTypography.footnote.copyWith(
                        color:      AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...issues.map((l) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 3),
                        child: Icon(
                          CupertinoIcons.circle_fill,
                          size:  5,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${l.layer.displayName}: ${l.message}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Fix Issues button — full width
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => onAction(ValidationSheetAction.fixIssues),
              icon:  const Icon(CupertinoIcons.arrow_left_circle, size: 16),
              label: const Text('Fix Issues'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                padding:         const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize:   15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Warnings only ─────────────────────────────────────────────────────────────

class _WarningArea extends StatelessWidget {
  final ValidationReport                        report;
  final double                                  bottom;
  final void Function(ValidationSheetAction)    onAction;

  const _WarningArea({
    required this.report,
    required this.bottom,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final warnings = report.warningLayers;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Amber card
          Container(
            width:   double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color:        AppColors.warning.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(color: AppColors.warning.withOpacity(0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.exclamationmark_shield_fill,
                      size:  16,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Submit with warnings?',
                      style: AppTypography.footnote.copyWith(
                        color:      AppColors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...warnings.map((l) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 3),
                        child: Icon(
                          CupertinoIcons.circle_fill,
                          size:  5,
                          color: AppColors.warning,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${l.layer.displayName}: ${l.message}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // [Cancel] [Submit Anyway] side by side
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onAction(ValidationSheetAction.fixIssues),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side:    const BorderSide(color: AppColors.separator),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize:   15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      onAction(ValidationSheetAction.submitWithWarnings),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.warning,
                    foregroundColor: Colors.white,
                    padding:         const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize:   15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: const Text('Submit Anyway'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small shared widgets
// ─────────────────────────────────────────────────────────────────────────────

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width:  40,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color:        AppColors.separator,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

class _CountChip extends StatelessWidget {
  final String label;
  final Color  color;

  const _CountChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color:        color.withOpacity(0.12),
      borderRadius: BorderRadius.circular(20),
      border:       Border.all(color: color.withOpacity(0.3)),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize:   11,
        fontWeight: FontWeight.w700,
        color:      color,
        letterSpacing: 0.2,
      ),
    ),
  );
}

class _MiniBadge extends StatelessWidget {
  final int      count;
  final Color    color;
  final IconData icon;

  const _MiniBadge({
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 3),
      Text(
        '$count',
        style: TextStyle(
          fontSize:   12,
          fontWeight: FontWeight.w700,
          color:      color,
        ),
      ),
    ],
  );
}
