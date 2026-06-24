import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/apple_card.dart';
import '../dashboard_card_config.dart';

/// Apple-style tappable feature card in the Quick Actions grid.
class FeatureGridCard extends StatelessWidget {
  final FeatureCardConfig config;

  const FeatureGridCard({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: config.title,
      button: true,
      child: AppleCard(
        padding: const EdgeInsets.all(18),
        borderRadius: 16,
        onTap: () => context.goNamed(config.routeName),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon container
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: config.color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(config.icon, color: config.color, size: 20),
            ),
            const Spacer(),
            // Title
            Text(
              config.title,
              style: AppTypography.subheadline.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            // Subtitle
            Text(
              config.subtitle,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
