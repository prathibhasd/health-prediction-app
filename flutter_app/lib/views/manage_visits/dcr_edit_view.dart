import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/visit_model.dart';
import 'widgets/dcr_status_chip.dart';

/// DCR edit form — allows editing purpose, notes, collected units, and
/// attaching documents. Shared between mobile and tablet.
class DcrEditView extends StatelessWidget {
  final VisitModel visit;
  final TextEditingController purposeCtrl;
  final TextEditingController notesCtrl;
  final TextEditingController collectedUnitsCtrl;
  final TextEditingController targetUnitsCtrl;
  final TextEditingController donorsContactedCtrl;
  final TextEditingController donorsDonatedCtrl;
  final bool isSaving;
  final VoidCallback onSave;
  final VoidCallback onSubmit;

  const DcrEditView({
    super.key,
    required this.visit,
    required this.purposeCtrl,
    required this.notesCtrl,
    required this.collectedUnitsCtrl,
    required this.targetUnitsCtrl,
    required this.donorsContactedCtrl,
    required this.donorsDonatedCtrl,
    required this.isSaving,
    required this.onSave,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Visit context card (read-only)
            _ContextCard(visit: visit),
            const SizedBox(height: 20),

            // Purpose
            _FormSection(
              title: 'Purpose',
              child: _FormField(
                controller: purposeCtrl,
                hint: 'Describe the purpose of this visit',
                maxLines: 3,
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(height: 16),

            // Collection Stats
            _FormSection(
              title: 'Collection Stats',
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _FormField(
                          controller: collectedUnitsCtrl,
                          hint: 'Collected',
                          label: 'Units Collected',
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _FormField(
                          controller: targetUnitsCtrl,
                          hint: 'Target',
                          label: 'Target Units',
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _FormField(
                          controller: donorsContactedCtrl,
                          hint: 'Contacted',
                          label: 'Donors Contacted',
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _FormField(
                          controller: donorsDonatedCtrl,
                          hint: 'Donated',
                          label: 'Donors Donated',
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            _FormSection(
              title: 'Notes',
              child: _FormField(
                controller: notesCtrl,
                hint: 'Add any additional notes (optional)',
                maxLines: 4,
                textInputAction: TextInputAction.done,
              ),
            ),
            const SizedBox(height: 28),

            // Action buttons
            _buildActions(),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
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
            'Edit DCR',
            style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            visit.bloodBankName,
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
          padding: const EdgeInsets.only(right: 16),
          child: DcrStatusChip(status: visit.dcrStatus),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Save Draft
        GestureDetector(
          onTap: isSaving ? null : onSave,
          child: AnimatedOpacity(
            opacity: isSaving ? 0.5 : 1.0,
            duration: const Duration(milliseconds: 150),
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.appleGray6,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.separator),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isSaving) ...[
                    const CupertinoActivityIndicator(radius: 8),
                    const SizedBox(width: 8),
                  ] else
                    const Icon(CupertinoIcons.floppy_disk,
                        size: 16, color: AppColors.textPrimary),
                  const SizedBox(width: 8),
                  const Text(
                    'Save Draft',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Submit DCR
        GestureDetector(
          onTap: isSaving ? null : onSubmit,
          child: AnimatedOpacity(
            opacity: isSaving ? 0.5 : 1.0,
            duration: const Duration(milliseconds: 150),
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF007AFF), Color(0xFF0051FF)],
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.30),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.paperplane_fill,
                      size: 16, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Submit DCR',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _ContextCard extends StatelessWidget {
  final VisitModel visit;

  const _ContextCard({required this.visit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: visit.visitType.gradientColors),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(visit.visitType.icon, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  visit.bloodBankName,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${visit.city} · ${visit.visitType.label}',
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  final String title;
  final Widget child;

  const _FormSection({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textTertiary,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        child,
      ],
    );
  }
}

class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String? label;
  final int maxLines;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;

  const _FormField({
    required this.controller,
    required this.hint,
    this.label,
    this.maxLines = 1,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 5),
        ],
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.separator),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08000000),
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 14,
                color: AppColors.textTertiary,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ),
      ],
    );
  }
}
