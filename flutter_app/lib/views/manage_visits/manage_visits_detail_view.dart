import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/visit_model.dart';
import 'widgets/dcr_status_chip.dart';
import 'widgets/dcr_timeline_widget.dart';
import 'widgets/document_chip.dart';
import 'widgets/visit_type_badge.dart';

/// Full-page visit detail view — mobile & tablet layout.
/// Read-only. Edit DCR button navigates to DcrEditPage.
class ManageVisitsDetailView extends StatelessWidget {
  final VisitModel visit;
  final bool isSubmitting;
  final VoidCallback onEditDcr;
  final VoidCallback? onSubmitDcr;
  final VoidCallback? onDeleteVisit;

  const ManageVisitsDetailView({
    super.key,
    required this.visit,
    required this.isSubmitting,
    required this.onEditDcr,
    this.onSubmitDcr,
    this.onDeleteVisit,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // DCR Timeline
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionTitle('DCR Workflow'),
                        const SizedBox(height: 16),
                        DcrTimelineWidget(
                          status: visit.dcrStatus,
                          submittedAt: visit.submittedAt,
                          approvedAt: visit.approvedAt,
                          rejectedReason: visit.rejectedReason,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Visit Details
                  _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionTitle('Visit Details'),
                        const SizedBox(height: 14),
                        _DetailRow(
                          icon: CupertinoIcons.calendar,
                          label: 'Date',
                          value: DateFormat('EEEE, d MMMM yyyy')
                              .format(visit.visitDate),
                        ),
                        _DetailRow(
                          icon: CupertinoIcons.location_fill,
                          label: 'Location',
                          value: '${visit.bloodBankName}, ${visit.city}',
                        ),
                        if (visit.distanceKm != null)
                          _DetailRow(
                            icon: CupertinoIcons.arrow_right_arrow_left,
                            label: 'Distance',
                            value: '${visit.distanceKm!.toStringAsFixed(1)} km',
                          ),
                        _DetailRow(
                          icon: visit.visitType.icon,
                          label: 'Type',
                          value: visit.visitType.label,
                          valueColor: visit.visitType.color,
                        ),
                        if (visit.purpose.isNotEmpty)
                          _DetailRow(
                            icon: CupertinoIcons.doc_text,
                            label: 'Purpose',
                            value: visit.purpose,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Donor Stats
                  if (visit.donorsContacted != null ||
                      visit.collectedUnits != null)
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionTitle('Collection Stats'),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              if (visit.donorsContacted != null)
                                _StatTile(
                                  label: 'Contacted',
                                  value:
                                      '${visit.donorsContacted}',
                                  color: AppColors.appleBlue,
                                ),
                              if (visit.donorsDonated != null) ...[
                                const SizedBox(width: 12),
                                _StatTile(
                                  label: 'Donated',
                                  value: '${visit.donorsDonated}',
                                  color: AppColors.appleGreen,
                                ),
                              ],
                              if (visit.collectedUnits != null) ...[
                                const SizedBox(width: 12),
                                _StatTile(
                                  label: 'Units',
                                  value:
                                      '${visit.collectedUnits} / ${visit.targetUnits ?? '?'}',
                                  color: AppColors.appleOrange,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  if (visit.donorsContacted != null ||
                      visit.collectedUnits != null)
                    const SizedBox(height: 16),

                  // Notes
                  if (visit.notes != null && visit.notes!.isNotEmpty)
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionTitle('Notes'),
                          const SizedBox(height: 10),
                          Text(
                            visit.notes!,
                            style: AppTypography.body.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.5,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (visit.notes != null && visit.notes!.isNotEmpty)
                    const SizedBox(height: 16),

                  // Rejection reason
                  if (visit.rejectedReason != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.07),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.danger.withOpacity(0.20)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(CupertinoIcons.exclamationmark_circle,
                              size: 16, color: AppColors.danger),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Rejection Reason',
                                  style: TextStyle(
                                    fontFamily: '.SF Pro Text',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.danger,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  visit.rejectedReason!,
                                  style: const TextStyle(
                                    fontFamily: '.SF Pro Text',
                                    fontSize: 13,
                                    color: AppColors.danger,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (visit.rejectedReason != null) const SizedBox(height: 16),

                  // Documents
                  if (visit.documents.isNotEmpty)
                    _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SectionTitle('Documents'),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: visit.documents
                                .map((d) => DocumentChip(filename: d))
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                  if (visit.documents.isNotEmpty) const SizedBox(height: 16),

                  // Action buttons
                  _buildActions(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: AppColors.cardBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: GestureDetector(
        onTap: () => context.pop(),
        child: const Icon(CupertinoIcons.chevron_left,
            color: AppColors.primary, size: 20),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            visit.bloodBankName,
            style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            visit.city,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VisitTypePill(type: visit.visitType, small: true),
              const SizedBox(width: 6),
              DcrStatusChip(status: visit.dcrStatus, small: true),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final canEdit = visit.dcrStatus == DCRStatus.draft ||
        visit.dcrStatus == DCRStatus.rejected;
    final canSubmit = visit.dcrStatus == DCRStatus.draft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canEdit)
          _PrimaryButton(
            label: 'Edit DCR',
            icon: CupertinoIcons.pencil,
            onTap: onEditDcr,
          ),
        if (canSubmit) ...[
          const SizedBox(height: 10),
          _PrimaryButton(
            label: isSubmitting ? 'Submitting…' : 'Submit DCR',
            icon: CupertinoIcons.paperplane_fill,
            color: AppColors.success,
            onTap: isSubmitting ? null : onSubmitDcr,
          ),
        ],
        if (onDeleteVisit != null) ...[
          const SizedBox(height: 10),
          _PrimaryButton(
            label: 'Delete Visit',
            icon: CupertinoIcons.trash,
            color: AppColors.danger,
            outlined: true,
            onTap: () => _confirmDelete(context),
          ),
        ],
      ],
    );
  }

  void _confirmDelete(BuildContext context) {
    showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Delete Visit'),
        content: const Text('This will permanently delete the visit record.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    ).then((confirmed) {
      if (confirmed == true) onDeleteVisit?.call();
    });
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontFamily: '.SF Pro Text',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textTertiary,
        letterSpacing: 0.7,
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: AppColors.textTertiary),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  final bool outlined;

  const _PrimaryButton({
    required this.label,
    required this.icon,
    this.onTap,
    this.color = AppColors.primary,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: onTap == null ? 0.5 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            color: outlined ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(14),
            border: outlined ? Border.all(color: color, width: 1.5) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 16, color: outlined ? color : Colors.white),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: outlined ? color : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
