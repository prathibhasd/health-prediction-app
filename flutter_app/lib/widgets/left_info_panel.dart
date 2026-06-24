import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Blue gradient branding panel.
///
/// [compact] = true → used as mobile top-header (rounded bottom, no headline,
/// SafeArea applied only to top).
/// [compact] = false → full desktop/tablet left column filling available height.
class LeftInfoPanel extends StatelessWidget {
  final bool compact;

  const LeftInfoPanel({super.key, this.compact = false});

  static const _gradientColors = [Color(0xFF1E4DB7), Color(0xFF0F2A66)];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _gradientColors,
        ),
        borderRadius: compact
            ? const BorderRadius.only(
                bottomLeft: Radius.circular(52),
                bottomRight: Radius.circular(52),
              )
            : null,
      ),
      child: compact ? _buildCompact() : _buildFull(),
    );
  }

  // ── Full layout (desktop / tablet) ──────────────────────────────────────────

  Widget _buildFull() {
    return const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(44, 52, 44, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BrandRow(),
            SizedBox(height: 52),

            Text(
              'Smart sales,\nbetter results.',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.22,
                letterSpacing: -0.6,
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Manage your field team, track visits,\n'
              'and streamline approvals — all in one place.',
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: Colors.white60,
                height: 1.65,
              ),
            ),
            SizedBox(height: 44),

            _FeatureItem(text: 'Real-time visit tracking'),
            SizedBox(height: 16),
            _FeatureItem(text: 'Tour plan management'),
            SizedBox(height: 16),
            _FeatureItem(text: 'Expense & approval workflow'),

            Spacer(),

            Text(
              '© 2026 PlasmaGen. All rights reserved.',
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 12,
                color: Colors.white24,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Compact layout (mobile header) ──────────────────────────────────────────

  Widget _buildCompact() {
    return const SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(28, 28, 28, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _BrandRow(small: true),
            SizedBox(height: 22),
            _FeatureItem(text: 'Real-time visit tracking', small: true),
            SizedBox(height: 10),
            _FeatureItem(text: 'Tour plan management', small: true),
            SizedBox(height: 10),
            _FeatureItem(text: 'Expense & approval workflow', small: true),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _BrandRow extends StatelessWidget {
  final bool small;
  const _BrandRow({this.small = false});

  @override
  Widget build(BuildContext context) {
    final iconSize = small ? 44.0 : 56.0;
    final titleSize = small ? 20.0 : 26.0;
    final subtitleSize = small ? 11.0 : 13.0;
    final iconRadius = small ? 13.0 : 16.0;
    final iconInner = small ? 20.0 : 26.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: iconSize,
          height: iconSize,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(iconRadius),
            border: Border.all(
              color: Colors.white.withOpacity(0.28),
              width: 1,
            ),
          ),
          child: Icon(
            CupertinoIcons.drop_fill,
            color: Colors.white,
            size: iconInner,
          ),
        ),
        SizedBox(width: small ? 12 : 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PlasmaGen',
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: titleSize,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '2026',
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: subtitleSize,
                fontWeight: FontWeight.w500,
                color: Colors.white54,
                letterSpacing: 2.8,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final String text;
  final bool small;

  const _FeatureItem({required this.text, this.small = false});

  @override
  Widget build(BuildContext context) {
    final dotSize = small ? 20.0 : 24.0;
    final checkSize = small ? 10.0 : 12.0;
    final textSize = small ? 13.0 : 15.0;

    return Row(
      children: [
        Container(
          width: dotSize,
          height: dotSize,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.14),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withOpacity(0.24),
              width: 1,
            ),
          ),
          child: Icon(
            CupertinoIcons.checkmark,
            color: Colors.white,
            size: checkSize,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          text,
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: textSize,
            fontWeight: FontWeight.w400,
            color: Colors.white.withOpacity(0.70),
          ),
        ),
      ],
    );
  }
}
