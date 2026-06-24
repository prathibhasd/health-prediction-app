// Phase 7 — DCR Approvals | Manager workflow
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/dcr_model.dart';
import 'dcr_status_chip.dart';

// ── Status colour bar helper ──────────────────────────────────────────────────
// Matches the same gradient-bar convention used in VisitTypeBadge (Manage Visits).

List<Color> _statusGradient(DcrStatus status) {
  switch (status) {
    case DcrStatus.pending:
      return const [Color(0xFFFF9500), Color(0xFFFFD60A)]; // orange → yellow
    case DcrStatus.approved:
      return const [Color(0xFF34C759), Color(0xFF30D158)]; // green
    case DcrStatus.rejected:
      return const [Color(0xFFFF3B30), Color(0xFFFF6B6B)]; // red
  }
}

// ── DcrCard — mobile / tablet full card ──────────────────────────────────────

/// Full DCR card matching the Manage Visits card style exactly:
/// • 4 px gradient left bar (status colour, topLeft + bottomLeft radius 12)
/// • ClipRRect → IntrinsicHeight → Row(stretch) so bar fills full height
/// • White card, borderRadius 14, subtle shadow
/// • Chevron on right
class DcrCard extends StatelessWidget {
  final DcrSubmission dcr;
  final bool          isSelected;
  final VoidCallback  onTap;

  const DcrCard({
    super.key,
    required this.dcr,
    this.isSelected = false,
    required this.onTap,
  });

  static final _dateFmt = DateFormat('EEE, d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withOpacity(0.05)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color:      Color(0x0F000000),
              blurRadius: 8,
              offset:     Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── LEFT COLOUR BAR (matches VisitTypeBadge exactly) ──────
                _DcrStatusBar(status: dcr.status),

                // ── CARD CONTENT ─────────────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row 1: Agent name + Status chip
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _AgentAvatar(initials: dcr.agentInitials),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dcr.agentName,
                                    style: AppTypography.subheadline.copyWith(
                                      color:      AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize:   15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (dcr.tourPlanName != null) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        const Icon(
                                          CupertinoIcons.location,
                                          size:  11,
                                          color: AppColors.textTertiary,
                                        ),
                                        const SizedBox(width: 3),
                                        Expanded(
                                          child: Text(
                                            dcr.tourPlanName!,
                                            style: AppTypography.footnote
                                                .copyWith(fontSize: 12),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            DcrStatusChip(status: dcr.status),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Row 2: Date + blood bank / visit counts
                        Row(
                          children: [
                            const Icon(CupertinoIcons.calendar,
                                size: 11, color: AppColors.textTertiary),
                            const SizedBox(width: 3),
                            Text(
                              _dateFmt.format(dcr.submissionDate),
                              style: AppTypography.caption.copyWith(
                                color:      AppColors.textTertiary,
                                fontSize:   11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (dcr.bloodBankCount > 0 || dcr.totalVisits > 0) ...[
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${dcr.bloodBankCount} Banks · ${dcr.totalVisits} Visits',
                                  style: const TextStyle(
                                    fontFamily: '.SF Pro Text',
                                    fontSize:   10,
                                    fontWeight: FontWeight.w600,
                                    color:      AppColors.success,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        // Row 3: Submitted time (secondary line)
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(CupertinoIcons.clock,
                                size: 11, color: AppColors.textTertiary),
                            const SizedBox(width: 3),
                            Text(
                              'Submitted ${dcr.submittedTimeAgo}',
                              style: AppTypography.caption.copyWith(
                                color:    AppColors.textTertiary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        // Rejection remark preview
                        if (dcr.status == DcrStatus.rejected &&
                            dcr.rejectionRemarks != null) ...[
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color:        AppColors.danger.withOpacity(0.06),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: AppColors.danger.withOpacity(0.20)),
                            ),
                            child: Row(
                              children: [
                                const Icon(CupertinoIcons.xmark_circle,
                                    size: 12, color: AppColors.danger),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    dcr.rejectionRemarks!,
                                    style: AppTypography.caption.copyWith(
                                      color:   AppColors.danger,
                                      fontSize: 11,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // ── CHEVRON (matches VisitCard exactly) ──────────────────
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

// ── DcrCardCompact — web data table row ──────────────────────────────────────

/// Web table row with the same 4 px status bar on the left,
/// matching VisitCardCompact's compact bar pattern.
class DcrCardCompact extends StatefulWidget {
  final DcrSubmission  dcr;
  final bool           isSelected;
  final bool           isChecked;
  final bool           showCheckbox;
  final VoidCallback   onTap;
  final ValueChanged<bool> onCheckChanged;

  const DcrCardCompact({
    super.key,
    required this.dcr,
    required this.isSelected,
    required this.isChecked,
    required this.showCheckbox,
    required this.onTap,
    required this.onCheckChanged,
  });

  @override
  State<DcrCardCompact> createState() => _DcrCardCompactState();
}

class _DcrCardCompactState extends State<DcrCardCompact> {
  bool _hovered = false;
  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    final d  = widget.dcr;
    final bg = widget.isSelected
        ? AppColors.primary.withOpacity(0.06)
        : _hovered
            ? AppColors.systemBackground
            : Colors.transparent;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color:   bg,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              // ── 4 px STATUS BAR (matches VisitCardCompact bar width) ──
              SizedBox(
                width:  4,
                height: 36,
                child:  _DcrStatusBar(status: d.status),
              ),
              const SizedBox(width: 12),

              // Checkbox
              if (widget.showCheckbox) ...[
                SizedBox(
                  width: 20,
                  child: Checkbox(
                    value:    widget.isChecked,
                    onChanged: (v) => widget.onCheckChanged(v ?? false),
                    activeColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.separator),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 10),
              ] else
                const SizedBox(width: 30),

              // Agent avatar + name
              SizedBox(
                width: 160,
                child: Row(
                  children: [
                    _AgentAvatar(initials: d.agentInitials, size: 28),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        d.agentName,
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize:   13,
                          fontWeight: FontWeight.w600,
                          color:      AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              // Tour plan
              Expanded(
                child: Text(
                  d.tourPlanName ?? '—',
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize:   12,
                    color:      AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Date
              SizedBox(
                width: 100,
                child: Text(
                  _dateFmt.format(d.submissionDate),
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize:   12,
                    color:      AppColors.textSecondary,
                  ),
                ),
              ),
              // Blood banks
              SizedBox(
                width: 90,
                child: Text(
                  '${d.bloodBankCount}',
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize:   13,
                    fontWeight: FontWeight.w600,
                    color:      AppColors.danger,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              // Visits
              SizedBox(
                width: 70,
                child: Text(
                  '${d.totalVisits}',
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize:   13,
                    color:      AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              // Submitted
              SizedBox(
                width: 100,
                child: Text(
                  d.submittedTimeAgo,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize:   12,
                    color:      AppColors.textSecondary,
                  ),
                ),
              ),
              // Status chip
              SizedBox(
                width: 90,
                child: DcrStatusChip(status: d.status, small: true),
              ),
              // Review button
              SizedBox(
                width: 70,
                child: Align(
                  alignment: Alignment.centerRight,
                  child:     _ReviewButton(onTap: widget.onTap),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── _DcrStatusBar — the 4 px gradient left bar ───────────────────────────────
// Identical structure to VisitTypeBadge. Width 4, gradient top→bottom,
// rounded only on left corners (topLeft + bottomLeft = 12 px).

class _DcrStatusBar extends StatelessWidget {
  final DcrStatus status;
  const _DcrStatusBar({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _statusGradient(status),
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
        ),
        borderRadius: const BorderRadius.only(
          topLeft:    Radius.circular(12),
          bottomLeft: Radius.circular(12),
        ),
      ),
    );
  }
}

// ── Private helpers ───────────────────────────────────────────────────────────

class _AgentAvatar extends StatelessWidget {
  final String initials;
  final double size;

  const _AgentAvatar({required this.initials, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        gradient:     const LinearGradient(
          colors: AppColors.gradientBlueIndigo,
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size / 2),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: '.SF Pro Display',
            fontSize:   size * 0.38,
            fontWeight: FontWeight.w700,
            color:      CupertinoColors.white,
          ),
        ),
      ),
    );
  }
}

class _ReviewButton extends StatefulWidget {
  final VoidCallback onTap;
  const _ReviewButton({required this.onTap});

  @override
  State<_ReviewButton> createState() => _ReviewButtonState();
}

class _ReviewButtonState extends State<_ReviewButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _hovered
                ? AppColors.primary
                : AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            'Review',
            style: AppTypography.caption.copyWith(
              color:      _hovered ? CupertinoColors.white : AppColors.primary,
              fontWeight: FontWeight.w600,
              fontSize:   12,
            ),
          ),
        ),
      ),
    );
  }
}
