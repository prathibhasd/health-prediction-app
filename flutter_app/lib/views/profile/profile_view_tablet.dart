// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/user_profile_model.dart';
import 'widgets/profile_avatar.dart';
import 'widgets/profile_cover_banner.dart';
import 'widgets/profile_edit_form.dart';
import 'widgets/profile_info_rows.dart';
import 'widgets/social_links_row.dart';

/// Tablet — cover banner + 2-column card layout (left: avatar/info, right: form).
class ProfileViewTablet extends StatelessWidget {
  final UserProfile? profile;
  final bool         isLoading;
  final bool         isSaving;
  final bool         isEditMode;
  final String?      error;
  final TextEditingController displayNameCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController bioCtrl;
  final TextEditingController cityCtrl;
  final TextEditingController countryCtrl;
  final TextEditingController instagramCtrl;
  final TextEditingController facebookCtrl;
  final TextEditingController twitterCtrl;
  final TextEditingController linkedinCtrl;
  final DateTime? dobEdit;
  final String?   timezoneEdit;
  final String?   languageEdit;
  final ValueChanged<DateTime?> onDobChanged;
  final ValueChanged<String?>   onTimezoneChanged;
  final ValueChanged<String?>   onLanguageChanged;
  final VoidCallback            onEnterEdit;
  final VoidCallback            onCancelEdit;
  final VoidCallback            onSave;
  final Future<void> Function() onRefresh;
  final ValueChanged<String>    onAvatarUpdated;
  final ValueChanged<String>    onCoverUpdated;

  const ProfileViewTablet({
    super.key,
    required this.profile,
    required this.isLoading,
    required this.isSaving,
    required this.isEditMode,
    required this.error,
    required this.displayNameCtrl,
    required this.phoneCtrl,
    required this.bioCtrl,
    required this.cityCtrl,
    required this.countryCtrl,
    required this.instagramCtrl,
    required this.facebookCtrl,
    required this.twitterCtrl,
    required this.linkedinCtrl,
    required this.dobEdit,
    required this.timezoneEdit,
    required this.languageEdit,
    required this.onDobChanged,
    required this.onTimezoneChanged,
    required this.onLanguageChanged,
    required this.onEnterEdit,
    required this.onCancelEdit,
    required this.onSave,
    required this.onRefresh,
    required this.onAvatarUpdated,
    required this.onCoverUpdated,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (isLoading && profile == null) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null && profile == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(error!,
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          CupertinoButton(onPressed: onRefresh, child: const Text('Retry')),
        ]),
      );
    }
    if (profile == null) return const SizedBox.shrink();
    final p = profile!;

    return Column(
      children: [
        // Top bar
        _buildTopBar(context, p),
        // Content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Left column — avatar + identity + info
                SizedBox(
                  width: 300,
                  child: _buildLeftCard(p),
                ),
                const SizedBox(width: 16),
                // Right column — edit form / info detail
                Expanded(child: _buildRightCard(context, p)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(BuildContext context, UserProfile p) => Container(
    height:  56,
    color:   AppColors.cardBackground,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).maybePop(),
          child: const Icon(CupertinoIcons.chevron_left,
              size: 17, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Text(isEditMode ? 'Edit Profile' : 'Profile',
            style: AppTypography.headline.copyWith(
              color: AppColors.textPrimary, fontWeight: FontWeight.w700,
            )),
        const Spacer(),
        if (isEditMode) ...[
          CupertinoButton(
            padding:  EdgeInsets.zero,
            onPressed: onCancelEdit,
            child: Text('Cancel',
                style: AppTypography.body.copyWith(
                  color: AppColors.danger, fontSize: 15,
                )),
          ),
          const SizedBox(width: 12),
          CupertinoButton(
            padding:  EdgeInsets.zero,
            onPressed: isSaving ? null : onSave,
            child: isSaving
                ? const CupertinoActivityIndicator()
                : Text('Save',
                    style: AppTypography.body.copyWith(
                      color:      AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize:   15,
                    )),
          ),
        ] else
          GestureDetector(
            onTap: onEnterEdit,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color:        AppColors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(CupertinoIcons.pencil,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text('Edit Profile',
                    style: AppTypography.caption.copyWith(
                      color:      AppColors.primary,
                      fontWeight: FontWeight.w600,
                    )),
              ]),
            ),
          ),
      ],
    ),
  );

  Widget _buildLeftCard(UserProfile p) => Container(
    decoration: BoxDecoration(
      color:        AppColors.cardBackground,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0,2)),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Cover + avatar
        ClipRRect(
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(16)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProfileCoverBanner(
                coverUrl: p.coverUrl,
                height:   100,
                onUpload: isEditMode ? onCoverUpdated : null,
              ),
              Positioned(
                bottom: -32,
                left:   20,
                child: ProfileAvatar(
                  avatarUrl: p.avatarUrl,
                  initials:  p.initials,
                  size:      64,
                  onUpload:  isEditMode ? onAvatarUpdated : null,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 44),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.preferredName,
                  style: AppTypography.headline.copyWith(
                    color:      AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize:   17,
                  )),
              const SizedBox(height: 2),
              Text(p.roleName,
                  style: AppTypography.subheadline.copyWith(
                    color:    AppColors.textSecondary,
                    fontSize: 14,
                  )),
              if (p.locationLabel != null) ...[
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(CupertinoIcons.location,
                      size: 11, color: AppColors.textTertiary),
                  const SizedBox(width: 3),
                  Text(p.locationLabel!,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textTertiary,
                      )),
                ]),
              ],
              if (p.bio?.isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Text(p.bio!,
                    style: AppTypography.caption.copyWith(
                      color:    AppColors.textSecondary,
                      fontSize: 13,
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis),
              ],
              if (p.hasSocialLinks) ...[
                const SizedBox(height: 16),
                SocialLinksRow(profile: p),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildRightCard(BuildContext context, UserProfile p) => Container(
    decoration: BoxDecoration(
      color:        AppColors.cardBackground,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0,2)),
      ],
    ),
    padding: const EdgeInsets.all(20),
    child: isEditMode
        ? ProfileEditForm(
            displayNameCtrl:   displayNameCtrl,
            phoneCtrl:         phoneCtrl,
            bioCtrl:           bioCtrl,
            cityCtrl:          cityCtrl,
            countryCtrl:       countryCtrl,
            instagramCtrl:     instagramCtrl,
            facebookCtrl:      facebookCtrl,
            twitterCtrl:       twitterCtrl,
            linkedinCtrl:      linkedinCtrl,
            dobEdit:           dobEdit,
            timezoneEdit:      timezoneEdit,
            languageEdit:      languageEdit,
            onDobChanged:      onDobChanged,
            onTimezoneChanged: onTimezoneChanged,
            onLanguageChanged: onLanguageChanged,
          )
        : ProfileInfoRows(profile: p),
  );
}
