import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/visit_model.dart';
import 'dcr_status_chip.dart';
import 'visit_type_badge.dart';

/// Compact visit card row — used in the web data table and tablet right panel.
class VisitCardCompact extends StatefulWidget {
  final VisitModel visit;
  final bool isSelected;
  final VoidCallback? onTap;

  const VisitCardCompact({
    super.key,
    required this.visit,
    this.isSelected = false,
    this.onTap,
  });

  @override
  State<VisitCardCompact> createState() => _VisitCardCompactState();
}

class _VisitCardCompactState extends State<VisitCardCompact> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isSelected
        ? AppColors.primary.withOpacity(0.06)
        : _hovered
            ? AppColors.systemBackground
            : AppColors.cardBackground;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: bg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              // Type bar
              SizedBox(
                width: 4,
                height: 36,
                child: VisitTypeBadge(type: widget.visit.visitType),
              ),
              const SizedBox(width: 12),
              // Blood bank name
              Expanded(
                flex: 3,
                child: Text(
                  widget.visit.bloodBankName,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // City
              Expanded(
                flex: 2,
                child: Text(
                  widget.visit.city,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Date
              SizedBox(
                width: 110,
                child: Text(
                  DateFormat('d MMM yyyy').format(widget.visit.visitDate),
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              // Units
              SizedBox(
                width: 80,
                child: Text(
                  widget.visit.collectedUnits != null
                      ? '${widget.visit.collectedUnits} / ${widget.visit.targetUnits ?? '?'}'
                      : '—',
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              // DCR status chip
              DcrStatusChip(status: widget.visit.dcrStatus, small: true),
            ],
          ),
        ),
      ),
    );
  }
}
