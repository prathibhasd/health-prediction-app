// Shared badge and chip widgets used by ExpenseDashboardScreen and ClaimDetailScreen.

import 'package:flutter/material.dart';
import '../../models/te_claim_model.dart';

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kAmber   = Color(0xFFF59E0B);
const Color _kGrey    = Color(0xFF6B7280);
const Color _kGreen   = Color(0xFF10B981);
const Color _kRed     = Color(0xFFEF4444);
const Color _kPurple  = Color(0xFF8B5CF6);

// ── ZoneBadge ─────────────────────────────────────────────────────────────────

class ZoneBadge extends StatelessWidget {
  final ClaimZone zone;
  const ZoneBadge({super.key, required this.zone});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (zone) {
      ClaimZone.hq         => (
          _kPrimary.withOpacity(0.10),
          _kPrimary,
          Icons.business_center_rounded,
        ),
      ClaimZone.exHq       => (
          _kAmber.withOpacity(0.12),
          _kAmber,
          Icons.directions_car_rounded,
        ),
      ClaimZone.outstation => (
          _kPurple.withOpacity(0.10),
          _kPurple,
          Icons.flight_takeoff_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Text(
            zone.label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );
  }
}

// ── StatusChip ────────────────────────────────────────────────────────────────

class StatusChip extends StatelessWidget {
  final ClaimStatus status;
  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (status) {
      ClaimStatus.submitted       => (
          const Color(0xFFF3F4F6),
          _kGrey,
          Icons.upload_file_rounded,
        ),
      ClaimStatus.managerApproved => (
          _kPrimary.withOpacity(0.10),
          _kPrimary,
          Icons.verified_rounded,
        ),
      ClaimStatus.processed       => (
          _kGreen.withOpacity(0.10),
          _kGreen,
          Icons.check_circle_rounded,
        ),
      ClaimStatus.rejected        => (
          _kRed.withOpacity(0.10),
          _kRed,
          Icons.cancel_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );
  }
}
