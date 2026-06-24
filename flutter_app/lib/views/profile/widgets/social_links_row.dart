// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/user_profile_model.dart';

/// Horizontal row of social link chips (Instagram, Facebook, Twitter, LinkedIn).
class SocialLinksRow extends StatelessWidget {
  final UserProfile profile;
  const SocialLinksRow({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final links = <_SocialLink>[
      if (profile.socialInstagram?.isNotEmpty == true)
        _SocialLink(
          label:  'Instagram',
          handle: profile.socialInstagram!,
          icon:   CupertinoIcons.camera,
          color:  const Color(0xFFE1306C),
        ),
      if (profile.socialFacebook?.isNotEmpty == true)
        _SocialLink(
          label:  'Facebook',
          handle: profile.socialFacebook!,
          icon:   CupertinoIcons.person_2,
          color:  const Color(0xFF1877F2),
        ),
      if (profile.socialTwitter?.isNotEmpty == true)
        _SocialLink(
          label:  'Twitter',
          handle: profile.socialTwitter!,
          icon:   CupertinoIcons.at,
          color:  const Color(0xFF1DA1F2),
        ),
      if (profile.socialLinkedin?.isNotEmpty == true)
        _SocialLink(
          label:  'LinkedIn',
          handle: profile.socialLinkedin!,
          icon:   CupertinoIcons.briefcase,
          color:  const Color(0xFF0A66C2),
        ),
    ];

    if (links.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color:        AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color:      Color(0x08000000),
            blurRadius: 6,
            offset:     Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < links.length; i++) ...[
            _buildRow(links[i]),
            if (i < links.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 44),
                child: Container(height: 0.5, color: AppColors.separator),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(_SocialLink link) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    child: Row(
      children: [
        Container(
          width:  28,
          height: 28,
          decoration: BoxDecoration(
            color:        link.color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(link.icon, size: 14, color: link.color),
        ),
        const SizedBox(width: 12),
        Text(link.label,
            style: AppTypography.subheadline.copyWith(
              color:    AppColors.textSecondary,
              fontSize: 14,
            )),
        const Spacer(),
        Text(
          link.handle.startsWith('@') ? link.handle : '@${link.handle}',
          style: AppTypography.subheadline.copyWith(
            color:    AppColors.primary,
            fontSize: 14,
          ),
        ),
      ],
    ),
  );
}

class _SocialLink {
  final String   label;
  final String   handle;
  final IconData icon;
  final Color    color;
  const _SocialLink({
    required this.label,
    required this.handle,
    required this.icon,
    required this.color,
  });
}
