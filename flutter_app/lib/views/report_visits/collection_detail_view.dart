import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import 'widgets/collection_unit_row.dart';
import 'widgets/document_picker_sheet.dart';

/// Read-only detail view for a single collection report.
/// Used by ViewCollectionsPage (and the tablet/web right panel).
class CollectionDetailView extends StatelessWidget {
  final CollectionReportModel report;
  final VoidCallback? onEditTap;

  const CollectionDetailView({
    super.key,
    required this.report,
    this.onEditTap,
  });

  bool get _isCollection => report.visitType == 'collection';
  Color get _typeColor => _isCollection ? AppColors.appleBlue : AppColors.appleGreen;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Header card
        _SectionCard(
          child: Row(
            children: [
              Container(
                width: 4,
                height: 56,
                decoration: BoxDecoration(
                  color: _typeColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.bloodBankName,
                      style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_isCollection ? 'Collection' : 'Sourcing'} · ${report.city}',
                      style: AppTypography.footnote.copyWith(color: _typeColor),
                    ),
                    Text(
                      DateFormat('d MMM yyyy').format(report.reportDate),
                      style: AppTypography.caption.copyWith(color: AppColors.appleLabelSecondary),
                    ),
                  ],
                ),
              ),
              _StatusBadge(status: report.status),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (_isCollection) ...[
          const _SectionHeader(title: 'Blood Units Collected'),
          _SectionCard(
            child: Column(
              children: [
                CollectionUnitRow(
                  label: 'Whole Blood',
                  value: report.wholeBloodUnits,
                  readOnly: true,
                  accentColor: AppColors.appleRed,
                ),
                _RowDivider(),
                CollectionUnitRow(
                  label: 'Platelets',
                  value: report.plateletsUnits,
                  readOnly: true,
                  accentColor: AppColors.appleOrange,
                ),
                _RowDivider(),
                CollectionUnitRow(
                  label: 'Plasma',
                  value: report.plasmaUnits,
                  readOnly: true,
                  accentColor: AppColors.appleBlue,
                ),
                _RowDivider(),
                CollectionUnitRow(
                  label: 'Packed RBC',
                  value: report.packedRbcUnits,
                  readOnly: true,
                  accentColor: AppColors.applePurple,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4, top: 4, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Total: ',
                    style: AppTypography.subheadline.copyWith(color: AppColors.appleLabelSecondary)),
                Text(
                  '${report.totalUnits} units',
                  style: AppTypography.subheadline.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.appleLabelPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],

        const _SectionHeader(title: 'Donor Activity'),
        _SectionCard(
          child: Column(
            children: [
              CollectionUnitRow(
                label: 'New Donors Registered',
                value: report.newDonorsRegistered,
                readOnly: true,
                accentColor: AppColors.appleGreen,
              ),
              _RowDivider(),
              CollectionUnitRow(
                label: 'Repeat Donors',
                value: report.repeatDonors,
                readOnly: true,
                accentColor: AppColors.appleGreen,
              ),
              _RowDivider(),
              CollectionUnitRow(
                label: 'Donor Follow-ups',
                value: report.donorFollowups,
                readOnly: true,
                accentColor: AppColors.appleGreen,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (report.remarks != null && report.remarks!.isNotEmpty) ...[
          const _SectionHeader(title: 'Remarks'),
          _SectionCard(
            child: Text(
              report.remarks!,
              style: AppTypography.body.copyWith(color: AppColors.appleLabelPrimary),
            ),
          ),
          const SizedBox(height: 12),
        ],

        const _SectionHeader(title: 'Documents'),
        _SectionCard(
          child: DocumentPickerSheet(
            documents: report.documents,
            readOnly: true,
          ),
        ),
        const SizedBox(height: 16),

        if (report.isEditable && onEditTap != null)
          GestureDetector(
            onTap: onEditTap,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.appleBlue, Color(0xFF5856D6)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(CupertinoIcons.pencil, color: AppColors.appleSurface, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Edit Report',
                    style: AppTypography.headline.copyWith(
                      color: AppColors.appleSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 32),
      ],
    );
  }
}

// ── Internal helpers ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6, top: 2),
      child: Text(
        title.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: AppColors.appleLabelSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.appleSurface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.appleLabelPrimary.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RowDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
        height: 1,
        margin: const EdgeInsets.symmetric(vertical: 2),
        color: AppColors.appleSecondary);
  }
}

class _StatusBadge extends StatelessWidget {
  final CollectionReportStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: status.color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: AppTypography.caption.copyWith(
          color: status.color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
