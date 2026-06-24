import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors;
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/dcr_model.dart';

// ── Colour constants ──────────────────────────────────────────────────────────

const _kDcrBlue    = Color(0xFF1E3A8A);
const _kBlueMid    = Color(0xFF2563EB);
const _kOrange     = Color(0xFFEA580C);
const _kGreen      = Color(0xFF16A34A);
const _kRed        = Color(0xFFDC2626);

List<Color> _barGradient(DcrStatus status) {
  switch (status) {
    case DcrStatus.pending:  return const [Color(0xFFFF9500), Color(0xFFFFD60A)];
    case DcrStatus.approved: return const [Color(0xFF34C759), Color(0xFF30D158)];
    case DcrStatus.rejected: return const [Color(0xFFFF3B30), Color(0xFFFF6B6B)];
  }
}

// ── DcrApprovalCard ───────────────────────────────────────────────────────────

/// Card showing agent name, employee ID, visit date and three approval-status
/// pills: DCR SUBMITTED · MGR status · CA status.
class DcrApprovalCard extends StatelessWidget {
  final DcrSubmission dcr;
  final VoidCallback  onTap;

  const DcrApprovalCard({super.key, required this.dcr, required this.onTap});

  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color:        AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color:      Color(0x0D000000),
              blurRadius: 12,
              offset:     Offset(0, 3),
            ),
            BoxShadow(
              color:      Color(0x08000000),
              blurRadius: 4,
              offset:     Offset(0, 1),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Left colour bar ───────────────────────────────────
                Container(
                  width: 4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _barGradient(dcr.status),
                      begin:  Alignment.topCenter,
                      end:    Alignment.bottomCenter,
                    ),
                  ),
                ),
                // ── Card content ──────────────────────────────────────
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // ── Avatar ──────────────────────────────────────
                        _Avatar(initials: dcr.agentInitials),
                        const SizedBox(width: 12),

                        // ── Info column ──────────────────────────────────
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Row 1: name + all three pills
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      dcr.agentName,
                                      style: const TextStyle(
                                        fontFamily: '.SF Pro Display',
                                        fontSize:   14,
                                        fontWeight: FontWeight.w700,
                                        color:      AppColors.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const _StatusPill(
                                    label:  'DCR SUBMITTED',
                                    color:  _kDcrBlue,
                                    filled: true,
                                  ),
                                  const SizedBox(width: 4),
                                  _ApprovalPill(
                                      prefix: 'MGR',
                                      status: dcr.managerStatus),
                                  const SizedBox(width: 4),
                                  _ApprovalPill(
                                      prefix: 'CA',
                                      status: dcr.caStatus),
                                ],
                              ),
                              const SizedBox(height: 4),
                              // Row 2: ID + date
                              Row(
                                children: [
                                  const Icon(CupertinoIcons.person,
                                      size: 11,
                                      color: AppColors.textTertiary),
                                  const SizedBox(width: 3),
                                  Text(
                                    dcr.agentId != null
                                        ? '#${dcr.agentId}'
                                        : dcr.agentUsername.isNotEmpty
                                            ? '@${dcr.agentUsername}'
                                            : '—',
                                    style: const TextStyle(
                                      fontFamily: '.SF Pro Text',
                                      fontSize:   11,
                                      fontWeight: FontWeight.w500,
                                      color:      AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(CupertinoIcons.calendar,
                                      size: 11,
                                      color: AppColors.textTertiary),
                                  const SizedBox(width: 3),
                                  Text(
                                    dcr.visitDate != null
                                        ? _dateFmt.format(dcr.visitDate!)
                                        : _dateFmt.format(dcr.submissionDate),
                                    style: const TextStyle(
                                      fontFamily: '.SF Pro Text',
                                      fontSize:   11,
                                      color:      AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(CupertinoIcons.map_pin_ellipse,
                                      size: 11,
                                      color: AppColors.textTertiary),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${dcr.totalVisits} Visits',
                                    style: const TextStyle(
                                      fontFamily: '.SF Pro Text',
                                      fontSize:   11,
                                      fontWeight: FontWeight.w500,
                                      color:      AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),   // Expanded
              ],
            ),       // Row
          ),         // IntrinsicHeight
        ),           // ClipRRect
      ),             // Container
    );               // GestureDetector
  }
}

// ── _Avatar ───────────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final String initials;
  const _Avatar({required this.initials});

  @override
  Widget build(BuildContext context) => Container(
    width:  42,
    height: 42,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [_kDcrBlue, _kBlueMid],
        begin:  Alignment.topLeft,
        end:    Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(21),
    ),
    child: Center(
      child: Text(
        initials,
        style: const TextStyle(
          fontFamily: '.SF Pro Display',
          fontSize:   16,
          fontWeight: FontWeight.w700,
          color:      CupertinoColors.white,
        ),
      ),
    ),
  );
}

// ── _StatusPill ───────────────────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  final String label;
  final Color  color;
  final bool   filled;

  const _StatusPill({
    required this.label,
    required this.color,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color:        filled ? color.withOpacity(0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      border:       Border.all(color: color.withOpacity(0.4), width: 1),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontFamily: '.SF Pro Text',
        fontSize:   10,
        fontWeight: FontWeight.w700,
        color:      color,
        letterSpacing: 0.3,
      ),
    ),
  );
}

// ── _ApprovalPill ─────────────────────────────────────────────────────────────

class _ApprovalPill extends StatelessWidget {
  final String    prefix;
  final DcrStatus status;

  const _ApprovalPill({required this.prefix, required this.status});

  Color get _color {
    switch (status) {
      case DcrStatus.approved: return _kGreen;
      case DcrStatus.rejected: return _kRed;
      case DcrStatus.pending:  return _kOrange;
    }
  }

  String get _label {
    switch (status) {
      case DcrStatus.approved: return '$prefix: APPROVED';
      case DcrStatus.rejected: return '$prefix: REJECTED';
      case DcrStatus.pending:  return '$prefix: PENDING';
    }
  }

  @override
  Widget build(BuildContext context) => _StatusPill(label: _label, color: _color);
}
