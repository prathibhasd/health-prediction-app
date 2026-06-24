import 'dart:ui';
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Full-screen frosted-glass dialog to confirm DCR submission.
/// Shows summary stats and a gradient Submit button.
class SubmitDcrDialog extends StatelessWidget {
  final DateTime date;
  final int totalVisits;
  final int totalUnits;
  final int sourcingContacts;
  final bool isSubmitting;
  final VoidCallback onConfirm;

  const SubmitDcrDialog({
    super.key,
    required this.date,
    required this.totalVisits,
    required this.totalUnits,
    required this.sourcingContacts,
    required this.isSubmitting,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.appleSurface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.appleLabelPrimary.withOpacity(0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.appleBlue.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  CupertinoIcons.checkmark_seal,
                  size: 28,
                  color: AppColors.appleBlue,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Submit Daily Call Report',
                style: AppTypography.title3.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Once submitted, reports cannot be edited\nwithout manager approval.',
                style: AppTypography.footnote.copyWith(color: AppColors.appleLabelSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              // Summary row
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.appleBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _StatItem(label: 'Visits', value: '$totalVisits'),
                    _Divider(),
                    _StatItem(label: 'Units', value: '$totalUnits'),
                    _Divider(),
                    _StatItem(label: 'Contacts', value: '$sourcingContacts'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Submit button
              GestureDetector(
                onTap: isSubmitting ? null : onConfirm,
                child: Container(
                  width: double.infinity,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isSubmitting
                          ? [AppColors.appleGray, AppColors.appleGray2]
                          : [AppColors.appleBlue, const Color(0xFF5856D6)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: isSubmitting
                        ? const CupertinoActivityIndicator(color: AppColors.appleSurface)
                        : Text(
                            'Submit DCR',
                            style: AppTypography.headline.copyWith(
                              color: AppColors.appleSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Cancel
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: double.infinity,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.appleBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      'Cancel',
                      style: AppTypography.subheadline.copyWith(
                        color: AppColors.appleLabelPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTypography.title2.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 32, color: AppColors.appleSecondary);
  }
}
