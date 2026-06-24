// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/user_profile_model.dart';

/// iOS-grouped-list style read-only info rows for the view mode.
class ProfileInfoRows extends StatelessWidget {
  final UserProfile profile;
  const ProfileInfoRows({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Personal'),
        _card([
          if (p.email.isNotEmpty)
            _row(CupertinoIcons.mail, 'Email', p.email),
          if (p.phone?.isNotEmpty == true)
            _row(CupertinoIcons.phone, 'Phone', p.phone!),
          if (p.dobLabel != null)
            _row(CupertinoIcons.gift, 'Date of Birth', p.dobLabel!),
          if (p.locationLabel != null)
            _row(CupertinoIcons.location, 'Location', p.locationLabel!),
          if (p.bio?.isNotEmpty == true)
            _row(CupertinoIcons.text_alignleft, 'Bio', p.bio!),
        ]),
        const SizedBox(height: 16),
        _sectionLabel('Account'),
        _card([
          _row(CupertinoIcons.person_badge_plus, 'Role', p.roleName),
          _row(CupertinoIcons.calendar_badge_plus, 'Joined', p.joinedLabel),
          _row(CupertinoIcons.globe, 'Timezone', p.timezone),
          _row(CupertinoIcons.textformat, 'Language',
              p.language.toUpperCase()),
        ]),
      ],
    );
  }

  Widget _sectionLabel(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
    child: Text(
      label.toUpperCase(),
      style: AppTypography.caption.copyWith(
        color:         AppColors.textTertiary,
        fontWeight:    FontWeight.w600,
        fontSize:      11,
        letterSpacing: 0.5,
      ),
    ),
  );

  Widget _card(List<Widget> rows) {
    final visible = rows.where((w) => w is! SizedBox).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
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
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 44),
                child: Container(height: 0.5, color: AppColors.separator),
              ),
          ],
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 12),
        Text(label,
            style: AppTypography.subheadline.copyWith(
              color:    AppColors.textSecondary,
              fontSize: 14,
            )),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: AppTypography.subheadline.copyWith(
              color:    AppColors.textPrimary,
              fontSize: 14,
            ),
            textAlign:  TextAlign.right,
            maxLines:   2,
            overflow:   TextOverflow.ellipsis,
          ),
        ),
      ],
    ),
  );
}
