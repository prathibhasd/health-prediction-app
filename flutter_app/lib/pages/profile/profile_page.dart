// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../../core/network/api_service.dart';
import '../../models/user_profile_model.dart';
import '../../url_api.dart';
import '../../views/profile/profile_view.dart';

/// State owner for the Profile feature (Phase 9).
/// Manages profile data, edit mode, save/cancel, and avatar/cover updates.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  UserProfile? _profile;
  bool         _isLoading   = false;
  bool         _isSaving    = false;
  bool         _isEditMode  = false;
  String?      _error;

  // ── Edit form controllers ──────────────────────────────────────────────────
  final _displayNameCtrl   = TextEditingController();
  final _phoneCtrl         = TextEditingController();
  final _bioCtrl           = TextEditingController();
  final _cityCtrl          = TextEditingController();
  final _countryCtrl       = TextEditingController();
  final _instagramCtrl     = TextEditingController();
  final _facebookCtrl      = TextEditingController();
  final _twitterCtrl       = TextEditingController();
  final _linkedinCtrl      = TextEditingController();
  DateTime? _dobEdit;
  String?   _timezoneEdit;
  String?   _languageEdit;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _displayNameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    _instagramCtrl.dispose();
    _facebookCtrl.dispose();
    _twitterCtrl.dispose();
    _linkedinCtrl.dispose();
    super.dispose();
  }

  // ── Data loading ───────────────────────────────────────────────────────────

  Future<void> _loadProfile() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.get(UrlApi.profile);
    if (!mounted) return;

    if (res['success'] == true) {
      final p = UserProfile.fromJson(res['data'] as Map<String, dynamic>);
      setState(() {
        _profile   = p;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error     = res['error']?.toString() ?? 'Failed to load profile';
        _isLoading = false;
      });
    }
  }

  // ── Edit mode ─────────────────────────────────────────────────────────────

  void _enterEditMode() {
    final p = _profile;
    if (p == null) return;
    _displayNameCtrl.text = p.displayName ?? '';
    _phoneCtrl.text       = p.phone       ?? '';
    _bioCtrl.text         = p.bio         ?? '';
    _cityCtrl.text        = p.city        ?? '';
    _countryCtrl.text     = p.country     ?? '';
    _instagramCtrl.text   = p.socialInstagram ?? '';
    _facebookCtrl.text    = p.socialFacebook  ?? '';
    _twitterCtrl.text     = p.socialTwitter   ?? '';
    _linkedinCtrl.text    = p.socialLinkedin  ?? '';
    _dobEdit       = p.dateOfBirth;
    _timezoneEdit  = p.timezone;
    _languageEdit  = p.language;
    setState(() => _isEditMode = true);
  }

  void _cancelEdit() {
    setState(() => _isEditMode = false);
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final body = <String, dynamic>{
      if (_displayNameCtrl.text.trim().isNotEmpty)
        'displayName': _displayNameCtrl.text.trim(),
      if (_phoneCtrl.text.trim().isNotEmpty)
        'phone': _phoneCtrl.text.trim(),
      if (_bioCtrl.text.trim().isNotEmpty)
        'bio': _bioCtrl.text.trim(),
      if (_cityCtrl.text.trim().isNotEmpty)
        'city': _cityCtrl.text.trim(),
      if (_countryCtrl.text.trim().isNotEmpty)
        'country': _countryCtrl.text.trim(),
      if (_dobEdit != null)
        'dateOfBirth': '${_dobEdit!.year}-${_dobEdit!.month.toString().padLeft(2,'0')}-${_dobEdit!.day.toString().padLeft(2,'0')}',
      if (_timezoneEdit != null) 'timezone': _timezoneEdit,
      if (_languageEdit != null) 'language': _languageEdit,
      if (_instagramCtrl.text.trim().isNotEmpty)
        'socialInstagram': _instagramCtrl.text.trim(),
      if (_facebookCtrl.text.trim().isNotEmpty)
        'socialFacebook': _facebookCtrl.text.trim(),
      if (_twitterCtrl.text.trim().isNotEmpty)
        'socialTwitter': _twitterCtrl.text.trim(),
      if (_linkedinCtrl.text.trim().isNotEmpty)
        'socialLinkedin': _linkedinCtrl.text.trim(),
    };

    final res = await ApiService.put(UrlApi.profile, body);
    if (!mounted) return;

    if (res['success'] == true) {
      final updated = UserProfile.fromJson(res['data'] as Map<String, dynamic>);
      setState(() {
        _profile    = updated;
        _isSaving   = false;
        _isEditMode = false;
      });
      _showToast('Profile saved');
    } else {
      setState(() => _isSaving = false);
      _showError(res['error']?.toString() ?? 'Failed to save profile');
    }
  }

  Future<void> _updateAvatar(String url) async {
    final res = await ApiService.post(UrlApi.profileAvatar, {'avatarUrl': url});
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() => _profile = _profile?.copyWith(avatarUrl: url));
    }
  }

  Future<void> _updateCover(String url) async {
    final res = await ApiService.post(UrlApi.profileCover, {'coverUrl': url});
    if (!mounted) return;
    if (res['success'] == true) {
      setState(() => _profile = _profile?.copyWith(coverUrl: url));
    }
  }

  // ── UI helpers ─────────────────────────────────────────────────────────────

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title:   const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child:     const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  void _showToast(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child:     const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProfileView(
      profile:           _profile,
      isLoading:         _isLoading,
      isSaving:          _isSaving,
      isEditMode:        _isEditMode,
      error:             _error,
      displayNameCtrl:   _displayNameCtrl,
      phoneCtrl:         _phoneCtrl,
      bioCtrl:           _bioCtrl,
      cityCtrl:          _cityCtrl,
      countryCtrl:       _countryCtrl,
      instagramCtrl:     _instagramCtrl,
      facebookCtrl:      _facebookCtrl,
      twitterCtrl:       _twitterCtrl,
      linkedinCtrl:      _linkedinCtrl,
      dobEdit:           _dobEdit,
      timezoneEdit:      _timezoneEdit,
      languageEdit:      _languageEdit,
      onDobChanged:      (d) => setState(() => _dobEdit = d),
      onTimezoneChanged: (t) => setState(() => _timezoneEdit = t),
      onLanguageChanged: (l) => setState(() => _languageEdit = l),
      onEnterEdit:       _enterEditMode,
      onCancelEdit:      _cancelEdit,
      onSave:            _saveProfile,
      onRefresh:         _loadProfile,
      onAvatarUpdated:   _updateAvatar,
      onCoverUpdated:    _updateCover,
    );
  }
}
