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

/// Mobile — full-screen scrollable view/edit profile.
class ProfileViewMobile extends StatelessWidget {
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

  const ProfileViewMobile({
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
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        backgroundColor: AppColors.cardBackground,
        border: const Border(
          bottom: BorderSide(color: AppColors.separator, width: 0.5),
        ),
        middle: Text(
          isEditMode ? 'Edit Profile' : 'Profile',
          style: AppTypography.headline.copyWith(
            color: AppColors.textPrimary, fontWeight: FontWeight.w600,
          ),
        ),
        leading: isEditMode
            ? CupertinoButton(
                padding: EdgeInsets.zero,
                child: Text('Cancel',
                    style: AppTypography.body.copyWith(
                      color: AppColors.danger, fontSize: 16,
                    )),
                onPressed: onCancelEdit,
              )
            : null,
        trailing: isEditMode
            ? CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: isSaving ? null : onSave,
                child: isSaving
                    ? const CupertinoActivityIndicator()
                    : Text('Save',
                        style: AppTypography.body.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        )),
              )
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onEnterEdit,
                child: const Icon(CupertinoIcons.pencil,
                    color: AppColors.primary, size: 20),
              ),
      ),
      backgroundColor: AppColors.systemBackground,
      child: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (isLoading && profile == null) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null && profile == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(error!,
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            CupertinoButton(
              onPressed: onRefresh,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (profile == null) return const SizedBox.shrink();

    return isEditMode ? _buildEditContent(context) : _buildViewContent(context);
  }

  // ── VIEW MODE ─────────────────────────────────────────────────────────────

  Widget _buildViewContent(BuildContext context) {
    final p = profile!;
    return CustomScrollView(
      slivers: [
        // Cover + avatar header
        SliverToBoxAdapter(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProfileCoverBanner(coverUrl: p.coverUrl, height: 130),
              Positioned(
                bottom: -44,
                left: 20,
                child: ProfileAvatar(
                  avatarUrl: p.avatarUrl,
                  initials:  p.initials,
                  size:      88,
                ),
              ),
            ],
          ),
        ),
        // Name / role block
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.preferredName,
                    style: AppTypography.title2.copyWith(
                      color: AppColors.textPrimary, fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 2),
                Text(p.roleName,
                    style: AppTypography.subheadline.copyWith(
                      color: AppColors.textSecondary,
                    )),
                if (p.locationLabel != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(CupertinoIcons.location,
                          size: 12, color: AppColors.textTertiary),
                      const SizedBox(width: 4),
                      Text(p.locationLabel!,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textTertiary,
                          )),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        // Separator
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Divider(color: AppColors.separator, height: 0.5),
          ),
        ),
        // Info rows (iOS grouped style)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ProfileInfoRows(profile: p),
          ),
        ),
        // Social links
        if (p.hasSocialLinks) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text('Social',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textTertiary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  )),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SocialLinksRow(profile: p),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }

  // ── EDIT MODE ─────────────────────────────────────────────────────────────

  Widget _buildEditContent(BuildContext context) {
    final p = profile!;
    return CustomScrollView(
      slivers: [
        // Cover banner with upload affordance
        SliverToBoxAdapter(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProfileCoverBanner(
                coverUrl: p.coverUrl,
                height:   140,
                onUpload: onCoverUpdated,
              ),
              Positioned(
                bottom: -44,
                left:   20,
                child: ProfileAvatar(
                  avatarUrl: p.avatarUrl,
                  initials:  p.initials,
                  size:      88,
                  onUpload:  onAvatarUpdated,
                ),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.preferredName,
                    style: AppTypography.title2.copyWith(
                      color: AppColors.textPrimary, fontWeight: FontWeight.w700,
                    )),
                const SizedBox(height: 2),
                Text(p.roleName,
                    style: AppTypography.subheadline.copyWith(
                      color: AppColors.textSecondary,
                    )),
              ],
            ),
          ),
        ),
        // Edit form
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: ProfileEditForm(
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
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ],
    );
  }
}
