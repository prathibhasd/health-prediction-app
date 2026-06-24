import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/visit_model.dart';
import 'dcr_status_chip.dart';
import 'visit_type_badge.dart';

/// Full visit card for the mobile/tablet list.
/// Left bar = visit type colour. Shows blood bank, city, date, units, status.
class VisitCard extends StatelessWidget {
  final VisitModel visit;
  final VoidCallback? onTap;

  const VisitCard({super.key, required this.visit, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Coloured left-bar type indicator
                VisitTypeBadge(type: visit.visitType),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top row: blood bank + status chip
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                visit.bloodBankName,
                                style: AppTypography.subheadline.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            DcrStatusChip(status: visit.dcrStatus),
                          ],
                        ),
                        const SizedBox(height: 3),
                        // City + type pill
                        Row(
                          children: [
                            const Icon(CupertinoIcons.location,
                                size: 11, color: AppColors.textTertiary),
                            const SizedBox(width: 3),
                            Text(
                              visit.city,
                              style: AppTypography.footnote
                                  .copyWith(fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            VisitTypePill(type: visit.visitType, small: true),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Bottom row: date + units
                        Row(
                          children: [
                            const Icon(CupertinoIcons.calendar,
                                size: 11, color: AppColors.textTertiary),
                            const SizedBox(width: 3),
                            Text(
                              DateFormat('EEE, d MMM yyyy')
                                  .format(visit.visitDate),
                              style: AppTypography.caption.copyWith(
                                color: AppColors.textTertiary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (visit.collectedUnits != null) ...[
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.success.withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${visit.collectedUnits} / ${visit.targetUnits ?? '?'} units',
                                  style: const TextStyle(
                                    fontFamily: '.SF Pro Text',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Chevron
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(CupertinoIcons.chevron_right,
                      size: 14, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
