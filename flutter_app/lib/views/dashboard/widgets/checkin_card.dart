import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'glass_card.dart';

/// Glassmorphism check-in / check-out card — matches futuristic dashboard theme.
///
/// Visibility rules:
///   • Check-In button  → shown only when !isCheckedIn && !isNonFieldWork.
///   • Check-Out button → shown only when  isCheckedIn.
///   • If isNonFieldWork && !isCheckedIn, the action area is replaced with
///     an informational message so the card remains useful.
class CheckInCard extends StatelessWidget {
  final bool      isCheckedIn;
  final bool      isNonFieldWork;
  final bool      isLoading;
  final DateTime? checkInTime;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  const CheckInCard({
    super.key,
    required this.isCheckedIn,
    required this.isNonFieldWork,
    required this.isLoading,
    required this.checkInTime,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  static const _kGreen = Color(0xFF34D399);
  static const _kRed   = Color(0xFFF87171);

  String _formatElapsed() {
    if (checkInTime == null) return '00:00:00';
    final e = DateTime.now().difference(checkInTime!);
    final h = e.inHours.toString().padLeft(2, '0');
    final m = (e.inMinutes  % 60).toString().padLeft(2, '0');
    final s = (e.inSeconds  % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = isCheckedIn ? _kGreen : const Color(0xFFB0BEC5);

    return GlassCard(
      padding:      const EdgeInsets.all(14),
      borderRadius: 20,
      color:        Colors.white,
      border:       Border.all(color: const Color(0xFFE8EEF0), width: 1),
      shadows: [
        BoxShadow(
          color:      (isCheckedIn ? _kGreen : Colors.black).withOpacity(0.08),
          blurRadius: 16,
          offset:     const Offset(0, 4),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ────────────────────────────────────────────────
          Row(
            children: [
              Container(
                width:  40,
                height: 40,
                decoration: BoxDecoration(
                  color:        iconColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border:       Border.all(
                    color: iconColor.withOpacity(0.3), width: 0.5),
                ),
                child: Icon(
                  CupertinoIcons.location_solid,
                  color: iconColor,
                  size:  18,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Check-In Status',
                  style: TextStyle(
                    color:      Color(0xFF1E2D2F),
                    fontSize:   15,
                    fontWeight: FontWeight.w700,
                    fontFamily: '.SF Pro Display',
                  ),
                ),
              ),
              _StatusPill(isCheckedIn: isCheckedIn),
            ],
          ),

          // ── Elapsed timer (shown while checked in) ─────────────────
          if (isCheckedIn && checkInTime != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color:        _kGreen.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
                border:       Border.all(color: _kGreen.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.timer, size: 13, color: _kGreen),
                  const SizedBox(width: 6),
                  Text(
                    _formatElapsed(),
                    style: const TextStyle(
                      color:      _kGreen,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                      fontSize:   13,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // ── Action area ────────────────────────────────────────────
          SizedBox(
            width:  double.infinity,
            height: 44,
            child:  _buildActionArea(context),
          ),
        ],
      ),
    );
  }

  Widget _buildActionArea(BuildContext context) {
    // Loading spinner takes priority over everything.
    if (isLoading) {
      return const Center(
        child: CupertinoActivityIndicator(
          color:  Color(0xFF1F4E5F),
          radius: 11,
        ),
      );
    }

    // Already checked in → show Check-Out button.
    if (isCheckedIn) {
      return _GradientButton(
        label:  'Check Out',
        icon:   CupertinoIcons.square_arrow_left,
        colors: const [_kRed, Color(0xFFEF4444)],
        onTap:  onCheckOut,
      );
    }

    // Non-field-work is active → show disabled grey Check-In button.
    if (isNonFieldWork) {
      return _CheckInElevatedButton(onPressed: null);
    }

    // Default: Check-In button.
    return _CheckInElevatedButton(onPressed: onCheckIn);
  }
}

// ── _CheckInElevatedButton ────────────────────────────────────────────────────

/// Material ElevatedButton.icon styled to match the dashboard theme.
class _CheckInElevatedButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const _CheckInElevatedButton({required this.onPressed});

  static const _kGreen = Color(0xFF34D399);
  static const _kGrey  = Color(0xFFB0BEC5);

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final color    = disabled ? _kGrey : _kGreen;
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: _kGrey,
        disabledForegroundColor: Colors.white70,
        minimumSize: const Size(double.infinity, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 0,
      ).copyWith(
        elevation: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.pressed) ? 0 : (disabled ? 0 : 4),
        ),
        shadowColor: WidgetStateProperty.all(color.withOpacity(0.35)),
      ),
      icon:  const Icon(CupertinoIcons.location_solid, size: 18),
      label: const Text(
        'Check In',
        style: TextStyle(
          fontSize:      15,
          fontWeight:    FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

// ── _StatusPill ───────────────────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  final bool isCheckedIn;
  const _StatusPill({required this.isCheckedIn});

  static const _kGreen = Color(0xFF34D399);

  @override
  Widget build(BuildContext context) {
    final color = isCheckedIn ? _kGreen : const Color(0xFFB0BEC5);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width:  6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            isCheckedIn ? 'Active' : 'Inactive',
            style: TextStyle(
              color:      color,
              fontSize:   11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── _GradientButton ───────────────────────────────────────────────────────────

/// Gradient button used for Check-Out (keeps existing design language).
class _GradientButton extends StatelessWidget {
  final String       label;
  final IconData     icon;
  final List<Color>  colors;
  final VoidCallback onTap;

  const _GradientButton({
    required this.label,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.centerLeft,
            end:   Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color:      colors.first.withOpacity(0.35),
              blurRadius: 12,
              offset:     const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 17),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color:         Colors.white,
                fontSize:      15,
                fontWeight:    FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
