import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'glass_card.dart';

/// One of the four overview KPI cards.
/// Shows an icon, big number, label, trend chip, and a decorative sparkline.
class OverviewStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final List<Color> gradientColors;
  final String trendLabel; // e.g. "+12%"
  final bool trendPositive;
  final bool isLoading;

  const OverviewStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.gradientColors,
    this.trendLabel = '',
    this.trendPositive = true,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 20,
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE8EEF0), width: 1),
      shadows: [
        BoxShadow(
          color: gradientColors.first.withOpacity(0.12),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Icon + trend ───────────────────────────────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: gradientColors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: gradientColors.first.withOpacity(0.40),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 6),
              if (trendLabel.isNotEmpty)
                Flexible(
                  child: _TrendChip(
                    label: trendLabel,
                    positive: trendPositive,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // ── Value ──────────────────────────────────────────────────
          if (isLoading)
            const _Skeleton(width: 72, height: 30, radius: 8)
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF1E2D2F),
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                  fontFamily: '.SF Pro Display',
                ),
              ),
            ),

          const SizedBox(height: 4),

          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF5F6F73),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),

          const SizedBox(height: 14),

          // ── Sparkline ──────────────────────────────────────────────
          _MiniSparkline(colors: gradientColors),
        ],
      ),
    );
  }
}

// ── _TrendChip ────────────────────────────────────────────────────────────────
class _TrendChip extends StatelessWidget {
  final String label;
  final bool positive;
  const _TrendChip({required this.label, required this.positive});

  @override
  Widget build(BuildContext context) {
    final color = positive ? const Color(0xFF22D3EE) : const Color(0xFFF87171);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive ? CupertinoIcons.arrow_up_right : CupertinoIcons.arrow_down_right,
            size: 9,
            color: color,
          ),
          const SizedBox(width: 3),
          Flexible(
            fit: FlexFit.loose,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── _Skeleton (loading placeholder) ──────────────────────────────────────────
class _Skeleton extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  const _Skeleton({required this.width, required this.height, required this.radius});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF3F5),
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

// ── _MiniSparkline ────────────────────────────────────────────────────────────
class _MiniSparkline extends StatelessWidget {
  final List<Color> colors;
  const _MiniSparkline({required this.colors});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(double.infinity, 28),
        painter: _SparklinePainter(colors: colors),
      );
}

class _SparklinePainter extends CustomPainter {
  final List<Color> colors;
  static const _pts = [0.70, 0.42, 0.65, 0.28, 0.52, 0.18, 0.42, 0.58, 0.32, 0.48];

  const _SparklinePainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / (_pts.length - 1);
    final path = Path();

    for (int i = 0; i < _pts.length; i++) {
      final x = i * w;
      final y = size.height * _pts[i];
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final px = (i - 1) * w;
        final py = size.height * _pts[i - 1];
        path.cubicTo(
          px + w * 0.5,
          py,
          x - w * 0.5,
          y,
          x,
          y,
        );
      }
    }

    // Fill below line
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          colors: [colors.first.withOpacity(0.28), Colors.transparent],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill,
    );

    // Stroke
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(colors: colors).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
