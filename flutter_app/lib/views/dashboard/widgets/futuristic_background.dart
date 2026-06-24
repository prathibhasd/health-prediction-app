import 'package:flutter/material.dart';

/// Full-screen gradient mesh background with soft neon glow blobs.
/// Place this as the bottom-most layer in a [Stack].
class FuturisticBackground extends StatelessWidget {
  final Widget child;

  const FuturisticBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A0E27), // deep navy
            Color(0xFF0F1035), // dark indigo-navy
            Color(0xFF0D1B2A), // deep blue-black
          ],
          stops: [0.0, 0.5, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // ── Glow blobs ─────────────────────────────────────────────
          const Positioned(
            top: -120,
            left: -80,
            child: _GlowBlob(color: Color(0xFF6366F1), radius: 320),
          ),
          const Positioned(
            top: 180,
            right: -140,
            child: _GlowBlob(color: Color(0xFF8B5CF6), radius: 260),
          ),
          const Positioned(
            bottom: -80,
            left: 160,
            child: _GlowBlob(color: Color(0xFF22D3EE), radius: 220),
          ),
          const Positioned(
            bottom: 200,
            right: 80,
            child: _GlowBlob(color: Color(0xFFF472B6), radius: 160),
          ),
          // ── Content ────────────────────────────────────────────────
          child,
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final Color color;
  final double radius;

  const _GlowBlob({required this.color, required this.radius});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withOpacity(0.18),
            color.withOpacity(0.06),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }
}
