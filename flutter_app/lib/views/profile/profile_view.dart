// Phase 9 — Profile & Polish
import 'package:flutter/widgets.dart';
import '../../core/utils/device_helper.dart';
import '../../models/user_profile_model.dart';
import 'profile_view_mobile.dart';
import 'profile_view_tablet.dart';
import 'profile_view_web.dart';

/// Dispatches to the correct platform-specific profile view.
class ProfileView extends StatelessWidget {
  // ── Data ──────────────────────────────────────────────────────────────────
  final UserProfile? profile;
  final bool         isLoading;
  final bool         isSaving;
  final bool         isEditMode;
  final String?      error;

  // ── Edit controllers ──────────────────────────────────────────────────────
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

  // ── Callbacks ─────────────────────────────────────────────────────────────
  final ValueChanged<DateTime?> onDobChanged;
  final ValueChanged<String?>   onTimezoneChanged;
  final ValueChanged<String?>   onLanguageChanged;
  final VoidCallback            onEnterEdit;
  final VoidCallback            onCancelEdit;
  final VoidCallback            onSave;
  final Future<void> Function() onRefresh;
  final ValueChanged<String>    onAvatarUpdated;
  final ValueChanged<String>    onCoverUpdated;

  const ProfileView({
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
    if (DeviceHelper.isWeb(context)) {
      return ProfileViewWeb(
        profile:           profile,
        isLoading:         isLoading,
        isSaving:          isSaving,
        isEditMode:        isEditMode,
        error:             error,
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
        onEnterEdit:       onEnterEdit,
        onCancelEdit:      onCancelEdit,
        onSave:            onSave,
        onRefresh:         onRefresh,
        onAvatarUpdated:   onAvatarUpdated,
        onCoverUpdated:    onCoverUpdated,
      );
    }
    if (DeviceHelper.isTablet(context)) {
      return ProfileViewTablet(
        profile:           profile,
        isLoading:         isLoading,
        isSaving:          isSaving,
        isEditMode:        isEditMode,
        error:             error,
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
        onEnterEdit:       onEnterEdit,
        onCancelEdit:      onCancelEdit,
        onSave:            onSave,
        onRefresh:         onRefresh,
        onAvatarUpdated:   onAvatarUpdated,
        onCoverUpdated:    onCoverUpdated,
      );
    }
    // Mobile
    return ProfileViewMobile(
      profile:           profile,
      isLoading:         isLoading,
      isSaving:          isSaving,
      isEditMode:        isEditMode,
      error:             error,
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
      onEnterEdit:       onEnterEdit,
      onCancelEdit:      onCancelEdit,
      onSave:            onSave,
      onRefresh:         onRefresh,
      onAvatarUpdated:   onAvatarUpdated,
      onCoverUpdated:    onCoverUpdated,
    );
  }
}
