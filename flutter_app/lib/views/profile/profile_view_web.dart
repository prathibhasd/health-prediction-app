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

/// Web — top bar + two-column layout (main card + right info card).
class ProfileViewWeb extends StatelessWidget {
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

  const ProfileViewWeb({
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
      body: Column(
        children: [
          _buildTopBar(context),
          Container(height: 0.5, color: AppColors.separator),
          Expanded(child: _buildContent(context)),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) => Container(
    height:  58,
    color:   AppColors.cardBackground,
    padding: const EdgeInsets.symmetric(horizontal: 24),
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
          _TopBtn(
            label:  'Cancel',
            color:  AppColors.danger,
            onTap:  onCancelEdit,
          ),
          const SizedBox(width: 10),
          _TopBtn(
            label:     'Save Changes',
            color:     AppColors.primary,
            filled:    true,
            isLoading: isSaving,
            onTap:     onSave,
          ),
        ] else
          _TopBtn(
            icon:  CupertinoIcons.pencil,
            label: 'Edit Profile',
            color: AppColors.primary,
            onTap: onEnterEdit,
          ),
      ],
    ),
  );

  Widget _buildContent(BuildContext context) {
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: isEditMode
          ? _buildEditLayout(context, p)
          : _buildViewLayout(context, p),
    );
  }

  // ── VIEW LAYOUT ───────────────────────────────────────────────────────────

  Widget _buildViewLayout(BuildContext context, UserProfile p) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Main card (wider)
        Expanded(
          flex: 3,
          child: _buildMainViewCard(p),
        ),
        const SizedBox(width: 20),
        // Right panel (narrower)
        SizedBox(
          width: 280,
          child: Column(
            children: [
              _buildEmployeeInfoCard(p),
              const SizedBox(height: 16),
              _buildTeamCard(p),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMainViewCard(UserProfile p) => Container(
    decoration: BoxDecoration(
      color:        AppColors.cardBackground,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0,2)),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cover + avatar
        ClipRRect(
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(16)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProfileCoverBanner(coverUrl: p.coverUrl, height: 130),
              Positioned(
                bottom: -44,
                left:   28,
                child: ProfileAvatar(
                  avatarUrl: p.avatarUrl,
                  initials:  p.initials,
                  size:      88,
                ),
              ),
              // Edit button (pencil)
              Positioned(
                top:   10,
                right: 12,
                child: GestureDetector(
                  onTap: onEnterEdit,
                  child: Container(
                    width:  32,
                    height: 32,
                    decoration: BoxDecoration(
                      color:        CupertinoColors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: CupertinoColors.white.withOpacity(0.40),
                      ),
                    ),
                    child: const Icon(CupertinoIcons.pencil,
                        size: 15, color: CupertinoColors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 56),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Text(p.preferredName,
                    style: AppTypography.title2.copyWith(
                      color:      AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    )),
                const Spacer(),
              ]),
              const SizedBox(height: 2),
              Text(p.roleName,
                  style: AppTypography.subheadline.copyWith(
                    color: AppColors.textSecondary,
                  )),
              if (p.bio?.isNotEmpty == true) ...[
                const SizedBox(height: 10),
                Text(p.bio!,
                    style: AppTypography.body.copyWith(
                      color:    AppColors.textSecondary,
                      fontSize: 14,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis),
              ],
              const SizedBox(height: 20),
              Container(height: 0.5, color: AppColors.separator),
              const SizedBox(height: 16),
              ProfileInfoRows(profile: p),
              if (p.hasSocialLinks) ...[
                const SizedBox(height: 16),
                Text('Social',
                    style: AppTypography.caption.copyWith(
                      color:         AppColors.textTertiary,
                      fontWeight:    FontWeight.w600,
                      letterSpacing: 0.5,
                      fontSize:      11,
                    )),
                const SizedBox(height: 8),
                SocialLinksRow(profile: p),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildEmployeeInfoCard(UserProfile p) => Container(
    decoration: BoxDecoration(
      color:        AppColors.cardBackground,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(color: Color(0x0A000000), blurRadius: 8, offset: Offset(0,2)),
      ],
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Employee Info',
            style: AppTypography.headline.copyWith(
              color:      AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize:   15,
            )),
        const SizedBox(height: 14),
        Container(height: 0.5, color: AppColors.separator),
        const SizedBox(height: 14),
        _infoRow('Role',       p.roleName),
        const SizedBox(height: 10),
        _infoRow('Joined',     p.joinedLabel),
        const SizedBox(height: 10),
        _infoRow('Timezone',   p.timezone),
        const SizedBox(height: 10),
        _infoRow('Language',   p.language.toUpperCase()),
      ],
    ),
  );

  Widget _buildTeamCard(UserProfile p) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF0071E3), Color(0xFF5856D6)],
        begin:  Alignment.topLeft,
        end:    Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color:      Color(0x220071E3),
          blurRadius: 12,
          offset:     Offset(0, 4),
        ),
      ],
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(CupertinoIcons.person_3_fill,
            size: 28, color: CupertinoColors.white),
        const SizedBox(height: 12),
        Text('PlasmaGen 2026',
            style: AppTypography.headline.copyWith(
              color:      CupertinoColors.white,
              fontWeight: FontWeight.w700,
              fontSize:   16,
            )),
        const SizedBox(height: 4),
        Text('Active Plan · Blood Collection',
            style: AppTypography.caption.copyWith(
              color:   CupertinoColors.white.withOpacity(0.80),
              fontSize: 12,
            )),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color:        CupertinoColors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('View Details',
              style: AppTypography.caption.copyWith(
                color:      CupertinoColors.white,
                fontWeight: FontWeight.w600,
                fontSize:   13,
              )),
        ),
      ],
    ),
  );

  Widget _infoRow(String label, String value) => Row(children: [
    Text(label,
        style: AppTypography.caption.copyWith(
          color:    AppColors.textTertiary,
          fontSize: 12,
        )),
    const Spacer(),
    Text(value,
        style: AppTypography.caption.copyWith(
          color:      AppColors.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize:   12,
        )),
  ]);

  // ── EDIT LAYOUT ───────────────────────────────────────────────────────────

  Widget _buildEditLayout(BuildContext context, UserProfile p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Cover + avatar header card
        Container(
          decoration: BoxDecoration(
            color:        AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(color: Color(0x0A000000), blurRadius: 8,
                  offset: Offset(0, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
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
                  left:   28,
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
        ),
        const SizedBox(height: 60),
        // Edit form card
        Container(
          decoration: BoxDecoration(
            color:        AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(color: Color(0x0A000000), blurRadius: 8,
                  offset: Offset(0, 2)),
            ],
          ),
          padding: const EdgeInsets.all(24),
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
      ],
    );
  }
}

// ── _TopBtn ───────────────────────────────────────────────────────────────────

class _TopBtn extends StatefulWidget {
  final IconData? icon;
  final String    label;
  final Color     color;
  final bool      filled;
  final bool      isLoading;
  final VoidCallback onTap;

  const _TopBtn({
    this.icon,
    required this.label,
    required this.color,
    this.filled    = false,
    this.isLoading = false,
    required this.onTap,
  });

  @override
  State<_TopBtn> createState() => _TopBtnState();
}

class _TopBtnState extends State<_TopBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.isLoading ? null : widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: widget.filled
                ? (_hovered
                    ? widget.color.withOpacity(0.85)
                    : widget.color)
                : (_hovered
                    ? widget.color.withOpacity(0.08)
                    : AppColors.cardBackground),
            borderRadius: BorderRadius.circular(8),
            border: widget.filled
                ? null
                : Border.all(color: AppColors.separator),
          ),
          child: widget.isLoading
              ? SizedBox(
                  width:  16,
                  height: 16,
                  child: CupertinoActivityIndicator(
                    color: widget.filled
                        ? CupertinoColors.white
                        : widget.color,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon,
                          size:  14,
                          color: widget.filled
                              ? CupertinoColors.white
                              : widget.color),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      widget.label,
                      style: AppTypography.caption.copyWith(
                        color: widget.filled
                            ? CupertinoColors.white
                            : widget.color,
                        fontWeight: FontWeight.w600,
                        fontSize:   13,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
