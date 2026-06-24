import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'glass_card.dart';

/// Non-Field Work card — shows an ElevatedButton.icon to mark today as
/// office / remote work.  Hidden entirely when the user is already checked in.
class NonFieldWorkCard extends StatelessWidget {
  final bool isNonFieldWork;
  final bool isCheckedIn;
  final bool isLoading;
  final VoidCallback onPressed;

  const NonFieldWorkCard({
    super.key,
    required this.isNonFieldWork,
    required this.isCheckedIn,
    required this.isLoading,
    required this.onPressed,
  });

  static const _kAmber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 20,
      color: Colors.white,
      border: Border.all(
        color: isNonFieldWork
            ? _kAmber.withOpacity(0.40)
            : const Color(0xFFE8EEF0),
        width: 1,
      ),
      shadows: [
        BoxShadow(
          color: isNonFieldWork
              ? _kAmber.withOpacity(0.12)
              : Colors.black.withOpacity(0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Active banner ──────────────────────────────────────────
          if (isNonFieldWork)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: const BoxDecoration(
                color: Color(0x1AF59E0B),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: const Row(
                children: [
                  Icon(
                    CupertinoIcons.exclamationmark_triangle_fill,
                    size: 13,
                    color: _kAmber,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Non-field work mode active',
                    style: TextStyle(
                      color:      _kAmber,
                      fontSize:   12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          // ── Main row ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color:        _kAmber.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _kAmber.withOpacity(0.3),
                      width: 0.5,
                    ),
                  ),
                  child: const Icon(
                    CupertinoIcons.briefcase_fill,
                    color: _kAmber,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Non-Field Work',
                        style: TextStyle(
                          color:      Color(0xFF1E2D2F),
                          fontSize:   15,
                          fontWeight: FontWeight.w700,
                          fontFamily: '.SF Pro Display',
                        ),
                      ),
                      Text(
                        'Mark today as office / remote work',
                        style: TextStyle(
                          color:    Color(0xFF5F6F73),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Button hidden when user is already checked in.
                if (!isCheckedIn)
                  isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CupertinoActivityIndicator(
                            color: Color(0xFF1F4E5F),
                          ),
                        )
                      : _NonFieldWorkButton(
                          isNonFieldWork: isNonFieldWork,
                          onPressed: onPressed,
                        ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── _NonFieldWorkButton ───────────────────────────────────────────────────────

class _NonFieldWorkButton extends StatelessWidget {
  final bool isNonFieldWork;
  final VoidCallback onPressed;

  const _NonFieldWorkButton({
    required this.isNonFieldWork,
    required this.onPressed,
  });

  static const _kRed  = Color(0xFFEF4444);
  static const _kGrey = Color(0xFF9E9E9E);

  @override
  Widget build(BuildContext context) {
    final color = isNonFieldWork ? _kGrey : _kRed;
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 0,
      ).copyWith(
        elevation: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.pressed) ? 0 : 3,
        ),
        shadowColor: WidgetStateProperty.all(color.withOpacity(0.35)),
      ),
      icon: const Icon(CupertinoIcons.briefcase_fill, size: 14),
      label: Text(
        isNonFieldWork ? 'Marked' : 'No-Field Work',
        style: const TextStyle(
          fontSize:   13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
