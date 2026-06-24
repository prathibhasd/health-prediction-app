import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class KpiCard extends StatefulWidget {
  final IconData icon;
  final List<Color> gradientColors;
  final String value;
  final String label;
  final String trendLabel;
  final bool trendPositive;
  final Color trendColor;
  final IconData trendIcon;
  final int animDelayMs;

  const KpiCard({
    super.key,
    required this.icon,
    required this.gradientColors,
    required this.value,
    required this.label,
    required this.trendLabel,
    required this.trendColor,
    required this.trendIcon,
    this.trendPositive = true,
    this.animDelayMs = 0,
  });

  @override
  State<KpiCard> createState() => _KpiCardState();
}

class _KpiCardState extends State<KpiCard>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  late AnimationController _fadeCtrl;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );
    _opacity = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut));
    Future.delayed(Duration(milliseconds: widget.animDelayMs), () {
      if (mounted) _fadeCtrl.forward();
    });
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Compact mode when card width is narrow (2-col mobile grid)
            final compact = constraints.maxWidth < 185;
            return MouseRegion(
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: AnimatedScale(
                scale: _hovered ? 1.025 : 1.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: _buildCard(compact),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCard(bool compact) {
    // All sizing tokens scale down in compact (mobile 2-col) mode
    final pad        = compact ? 14.0 : 20.0;
    final iconBox    = compact ? 36.0 : 44.0;
    final iconInner  = compact ? 16.0 : 20.0;
    final iconRadius = compact ? 11.0 : 14.0;
    final valSize    = compact ? 22.0 : 30.0;
    final labelSize  = compact ? 11.0 : 13.0;
    final gap1       = compact ? 10.0 : 16.0; // after icon
    final gap2       = compact ?  2.0 :  4.0; // between value & label
    final gap3       = compact ?  8.0 : 16.0; // before trend badge
    final badgePadH  = compact ?  6.0 :  8.0;
    final badgePadV  = compact ?  3.0 :  4.0;
    final badgeFont  = compact ? 10.0 : 11.0;

    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(_hovered ? 0.10 : 0.06),
            blurRadius: _hovered ? 24 : 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon pill
          Container(
            width: iconBox,
            height: iconBox,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: widget.gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(iconRadius),
            ),
            child: Icon(widget.icon, size: iconInner, color: Colors.white),
          ),
          SizedBox(height: gap1),
          // Value
          Text(
            widget.value,
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: valSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.0,
            ),
          ),
          SizedBox(height: gap2),
          // Label
          Text(
            widget.label,
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: labelSize,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: gap3),
          // Trend badge
          Container(
            padding: EdgeInsets.symmetric(
                horizontal: badgePadH, vertical: badgePadV),
            decoration: BoxDecoration(
              color: widget.trendColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.trendIcon,
                    size: badgeFont, color: widget.trendColor),
                const SizedBox(width: 3),
                Text(
                  widget.trendLabel,
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: badgeFont,
                    fontWeight: FontWeight.w600,
                    color: widget.trendColor,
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
