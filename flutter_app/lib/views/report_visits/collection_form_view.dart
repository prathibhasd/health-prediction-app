import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show InputBorder, InputDecoration, TextField;
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/collection_report_model.dart';
import 'widgets/collection_unit_row.dart';
import 'widgets/document_picker_sheet.dart';

/// Shared add / edit form for a collection report.
/// Used by UpdateCollectionsPage (add) and CollectionsEditPage (edit).
///
/// All state is owned by the parent page — this is a pure stateless view.
class CollectionFormView extends StatelessWidget {
  final String bloodBankName;
  final String visitType;

  final int wholeBloodUnits;
  final int plateletsUnits;
  final int plasmaUnits;
  final int packedRbcUnits;
  final int newDonorsRegistered;
  final int repeatDonors;
  final int donorFollowups;

  final TextEditingController remarksController;

  final List<CollectionDocument> documents;

  final ValueChanged<int> onWholeBloodChanged;
  final ValueChanged<int> onPlateletsChanged;
  final ValueChanged<int> onPlasmaChanged;
  final ValueChanged<int> onPackedRbcChanged;
  final ValueChanged<int> onNewDonorsChanged;
  final ValueChanged<int> onRepeatDonorsChanged;
  final ValueChanged<int> onDonorFollowupsChanged;

  final VoidCallback? onAddPhoto;
  final VoidCallback? onAddFile;
  final ValueChanged<CollectionDocument>? onRemoveDocument;

  const CollectionFormView({
    super.key,
    required this.bloodBankName,
    required this.visitType,
    required this.wholeBloodUnits,
    required this.plateletsUnits,
    required this.plasmaUnits,
    required this.packedRbcUnits,
    required this.newDonorsRegistered,
    required this.repeatDonors,
    required this.donorFollowups,
    required this.remarksController,
    required this.documents,
    required this.onWholeBloodChanged,
    required this.onPlateletsChanged,
    required this.onPlasmaChanged,
    required this.onPackedRbcChanged,
    required this.onNewDonorsChanged,
    required this.onRepeatDonorsChanged,
    required this.onDonorFollowupsChanged,
    this.onAddPhoto,
    this.onAddFile,
    this.onRemoveDocument,
  });

  int get _totalUnits =>
      wholeBloodUnits + plateletsUnits + plasmaUnits + packedRbcUnits;

  bool get _isCollection => visitType == 'collection';

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Context header
        _SectionCard(
          child: Row(
            children: [
              Container(
                width: 4,
                height: 48,
                decoration: BoxDecoration(
                  color: _isCollection ? AppColors.appleBlue : AppColors.appleGreen,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bloodBankName,
                      style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      _isCollection ? 'Collection Visit' : 'Sourcing Visit',
                      style: AppTypography.footnote.copyWith(
                        color: _isCollection ? AppColors.appleBlue : AppColors.appleGreen,
                      ),
                    ),
                  ],
                ),
              ),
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
                  value: wholeBloodUnits,
                  onChanged: onWholeBloodChanged,
                  accentColor: AppColors.appleRed,
                ),
                _RowDivider(),
                CollectionUnitRow(
                  label: 'Platelets',
                  value: plateletsUnits,
                  onChanged: onPlateletsChanged,
                  accentColor: AppColors.appleOrange,
                ),
                _RowDivider(),
                CollectionUnitRow(
                  label: 'Plasma',
                  value: plasmaUnits,
                  onChanged: onPlasmaChanged,
                  accentColor: AppColors.appleBlue,
                ),
                _RowDivider(),
                CollectionUnitRow(
                  label: 'Packed RBC',
                  value: packedRbcUnits,
                  onChanged: onPackedRbcChanged,
                  accentColor: AppColors.applePurple,
                ),
              ],
            ),
          ),
          // Live total
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Total: ',
                  style: AppTypography.subheadline.copyWith(color: AppColors.appleLabelSecondary),
                ),
                Text(
                  '$_totalUnits units',
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.appleLabelPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],

        const _SectionHeader(title: 'Donor Activity'),
        _SectionCard(
          child: Column(
            children: [
              CollectionUnitRow(
                label: 'New Donors Registered',
                value: newDonorsRegistered,
                onChanged: onNewDonorsChanged,
                accentColor: AppColors.appleGreen,
              ),
              _RowDivider(),
              CollectionUnitRow(
                label: 'Repeat Donors',
                value: repeatDonors,
                onChanged: onRepeatDonorsChanged,
                accentColor: AppColors.appleGreen,
              ),
              _RowDivider(),
              CollectionUnitRow(
                label: 'Donor Follow-ups',
                value: donorFollowups,
                onChanged: onDonorFollowupsChanged,
                accentColor: AppColors.appleGreen,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        const _SectionHeader(title: 'Remarks'),
        _SectionCard(
          child: TextField(
            controller: remarksController,
            maxLines: 3,
            style: AppTypography.body.copyWith(color: AppColors.appleLabelPrimary),
            decoration: InputDecoration(
              hintText: 'Optional notes about this visit…',
              hintStyle: AppTypography.body.copyWith(color: AppColors.appleLabelTertiary),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 12),

        const _SectionHeader(title: 'Documents'),
        _SectionCard(
          child: DocumentPickerSheet(
            documents: documents,
            readOnly: false,
            onAddPhoto: onAddPhoto,
            onAddFile: onAddFile,
            onRemove: onRemoveDocument,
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
    return Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 2), color: AppColors.appleSecondary);
  }
}
