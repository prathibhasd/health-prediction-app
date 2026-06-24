import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/visit_model.dart';
import 'dcr_status_chip.dart';
import 'dcr_timeline_widget.dart';
import 'document_chip.dart';
import 'visit_type_badge.dart';

/// Web slide-over panel — slides in from the right when a visit is selected.
/// Shows full visit details inline without navigation.
class SlideOverPanel extends StatelessWidget {
  final VisitModel visit;
  final VoidCallback onClose;
  final VoidCallback? onEdit;

  const SlideOverPanel({
    super.key,
    required this.visit,
    required this.onClose,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 380,
      decoration: const BoxDecoration(
        color: AppColors.cardBackground,
        border: Border(
          left: BorderSide(color: AppColors.separator, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 32,
            offset: Offset(-8, 0),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Section(
                    title: 'DCR Status',
                    child: DcrTimelineWidget(
                      status: visit.dcrStatus,
                      submittedAt: visit.submittedAt,
                      approvedAt: visit.approvedAt,
                      rejectedReason: visit.rejectedReason,
                    ),
                  ),
                  _Section(
                    title: 'Details',
                    child: _DetailsGrid(visit: visit),
                  ),
                  if (visit.purpose.isNotEmpty)
                    _Section(
                      title: 'Purpose',
                      child: Text(
                        visit.purpose,
                        style: AppTypography.footnote
                            .copyWith(color: AppColors.textPrimary, height: 1.5),
                      ),
                    ),
                  if (visit.notes != null && visit.notes!.isNotEmpty)
                    _Section(
                      title: 'Notes',
                      child: Text(
                        visit.notes!,
                        style: AppTypography.footnote
                            .copyWith(color: AppColors.textSecondary, height: 1.5),
                      ),
                    ),
                  if (visit.rejectedReason != null)
                    _Section(
                      title: 'Rejection Reason',
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.danger.withOpacity(0.20)),
                        ),
                        child: Text(
                          visit.rejectedReason!,
                          style: AppTypography.footnote.copyWith(
                            color: AppColors.danger,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  if (visit.documents.isNotEmpty)
                    _Section(
                      title: 'Documents',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: visit.documents
                            .map((d) => DocumentChip(filename: d))
                            .toList(),
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: _ActionButton(
                          label: 'View Detail',
                          icon: CupertinoIcons.arrow_right,
                          onTap: () => context.pushNamed(
                            'visitDetail',
                            pathParameters: {'visitId': visit.id},
                            extra: visit,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActionButton(
                          label: 'Edit DCR',
                          icon: CupertinoIcons.pencil,
                          primary: true,
                          onTap: onEdit ??
                              () => context.pushNamed(
                                    'dcrEdit',
                                    pathParameters: {'visitId': visit.id},
                                    extra: visit,
                                  ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.separator, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  visit.bloodBankName,
                  style: AppTypography.headline.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(CupertinoIcons.xmark_circle_fill,
                    color: AppColors.textTertiary, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(CupertinoIcons.location,
                  size: 11, color: AppColors.textTertiary),
              const SizedBox(width: 3),
              Text(visit.city,
                  style: AppTypography.footnote.copyWith(fontSize: 12)),
              const SizedBox(width: 10),
              VisitTypePill(type: visit.visitType),
              const SizedBox(width: 8),
              DcrStatusChip(status: visit.dcrStatus),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final Widget child;

  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textTertiary,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _DetailsGrid extends StatelessWidget {
  final VisitModel visit;

  const _DetailsGrid({required this.visit});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('EEE, d MMM yyyy');
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _DetailTile(
          icon: CupertinoIcons.calendar,
          label: 'Visit Date',
          value: fmt.format(visit.visitDate),
        ),
        if (visit.distanceKm != null)
          _DetailTile(
            icon: CupertinoIcons.location_fill,
            label: 'Distance',
            value: '${visit.distanceKm!.toStringAsFixed(1)} km',
          ),
        if (visit.donorsContacted != null)
          _DetailTile(
            icon: CupertinoIcons.person_2_fill,
            label: 'Contacted',
            value: '${visit.donorsContacted} donors',
          ),
        if (visit.donorsDonated != null)
          _DetailTile(
            icon: CupertinoIcons.heart_fill,
            label: 'Donated',
            value: '${visit.donorsDonated} donors',
          ),
        if (visit.collectedUnits != null)
          _DetailTile(
            icon: CupertinoIcons.drop_fill,
            label: 'Collected',
            value: '${visit.collectedUnits} / ${visit.targetUnits ?? '?'} units',
            color: AppColors.success,
          ),
      ],
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    this.color = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.appleGray6,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textTertiary),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 10,
                  color: AppColors.textTertiary,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool primary;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: primary ? AppColors.primary : AppColors.appleGray6,
          borderRadius: BorderRadius.circular(11),
          border: primary
              ? null
              : Border.all(color: AppColors.separator),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 14,
                color: primary ? Colors.white : AppColors.textPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primary ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
