import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/collection_report_model.dart';

/// Mobile card for a single collection report entry shown in the day list.
class VisitReportCard extends StatelessWidget {
  final CollectionReportModel report;
  final VoidCallback onTap;

  const VisitReportCard({
    super.key,
    required this.report,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCollection = report.visitType == 'collection';
    final typeColor = isCollection ? AppColors.appleBlue : AppColors.appleGreen;
    final statusColor = report.status.color;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.appleSurface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppColors.appleLabelPrimary.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Coloured type bar
            Container(
              width: 4,
              height: 76,
              decoration: BoxDecoration(
                color: typeColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.bloodBankName,
                            style: AppTypography.subheadline.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.appleLabelPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _StatusPill(status: report.status, color: statusColor),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          isCollection ? CupertinoIcons.drop_fill : CupertinoIcons.search,
                          size: 12,
                          color: typeColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isCollection ? 'Collection' : 'Sourcing',
                          style: AppTypography.caption.copyWith(color: typeColor, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 10),
                        const Icon(CupertinoIcons.location_solid, size: 11, color: AppColors.appleGray),
                        const SizedBox(width: 3),
                        Text(
                          report.city,
                          style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary),
                        ),
                        if (report.collectionTime != null) ...[
                          const SizedBox(width: 10),
                          const Icon(CupertinoIcons.clock, size: 11, color: AppColors.appleGray),
                          const SizedBox(width: 3),
                          Text(
                            report.collectionTime!,
                            style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Units badge
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${report.totalUnits}',
                    style: AppTypography.title2.copyWith(
                      color: typeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'units',
                    style: AppTypography.caption.copyWith(color: AppColors.appleGray),
                  ),
                ],
              ),
            ),
            const Icon(CupertinoIcons.chevron_right, size: 14, color: AppColors.appleGray2),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final CollectionReportStatus status;
  final Color color;

  const _StatusPill({required this.status, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
