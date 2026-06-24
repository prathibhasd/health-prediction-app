import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/daily_visit_report_model.dart';

/// Full-width banner showing the current DCR status for the selected date.
/// Shows null state when no DCR exists yet (date has no reports submitted).
class DcrStatusBanner extends StatelessWidget {
  final DailyVisitReportModel? dcr;
  final VoidCallback? onSubmitTap;

  const DcrStatusBanner({super.key, this.dcr, this.onSubmitTap});

  @override
  Widget build(BuildContext context) {
    if (dcr == null) return const SizedBox.shrink();

    final status = dcr!.dcrStatus;
    final (bg, fg, icon) = switch (status) {
      DCRSubmitStatus.draft     => (AppColors.appleGray.withOpacity(0.12),  AppColors.appleGray,   CupertinoIcons.doc),
      DCRSubmitStatus.submitted => (AppColors.appleBlue.withOpacity(0.10),  AppColors.appleBlue,   CupertinoIcons.checkmark_circle),
      DCRSubmitStatus.approved  => (AppColors.appleGreen.withOpacity(0.10), AppColors.appleGreen,  CupertinoIcons.checkmark_seal_fill),
      DCRSubmitStatus.rejected  => (AppColors.appleRed.withOpacity(0.10),   AppColors.appleRed,    CupertinoIcons.xmark_circle_fill),
    };

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DCR — ${status.label}',
                  style: AppTypography.subheadline.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${dcr!.totalVisits} visits · ${dcr!.totalCollectionUnits} units collected',
                  style: AppTypography.footnote.copyWith(color: fg.withOpacity(0.75)),
                ),
              ],
            ),
          ),
          if (status == DCRSubmitStatus.draft && onSubmitTap != null)
            GestureDetector(
              onTap: onSubmitTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: fg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Submit DCR',
                  style: AppTypography.footnote.copyWith(
                    color: AppColors.appleSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (dcr!.rejectionRemarks != null && status == DCRSubmitStatus.rejected)
            const Icon(CupertinoIcons.info_circle, size: 16, color: AppColors.appleRed),
        ],
      ),
    );
  }
}
