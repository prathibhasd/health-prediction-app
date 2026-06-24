import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/collection_report_model.dart';

/// Hover-aware compact row for tablet/web list panels.
class VisitReportCardCompact extends StatefulWidget {
  final CollectionReportModel report;
  final bool isSelected;
  final VoidCallback onTap;

  const VisitReportCardCompact({
    super.key,
    required this.report,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<VisitReportCardCompact> createState() => _VisitReportCardCompactState();
}

class _VisitReportCardCompactState extends State<VisitReportCardCompact> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isCollection = widget.report.visitType == 'collection';
    final typeColor = isCollection ? AppColors.appleBlue : AppColors.appleGreen;
    final statusColor = widget.report.status.color;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          color: widget.isSelected
              ? typeColor.withOpacity(0.08)
              : _hovered
                  ? AppColors.appleBackground
                  : AppColors.appleSurface,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 36,
                decoration: BoxDecoration(
                  color: typeColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.report.bloodBankName,
                      style: AppTypography.subheadline.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.appleLabelPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${isCollection ? 'Collection' : 'Sourcing'} · ${widget.report.city}',
                      style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${widget.report.totalUnits} units',
                    style: AppTypography.footnote.copyWith(
                      color: typeColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      widget.report.status.label,
                      style: AppTypography.caption.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
