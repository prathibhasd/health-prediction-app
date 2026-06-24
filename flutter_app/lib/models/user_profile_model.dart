// Phase 9 — Profile & Polish
import 'package:intl/intl.dart';

// ── UserProfile ───────────────────────────────────────────────────────────────

class UserProfile {
  final int     id;
  final String  fullName;
  final String? displayName;
  final String  username;
  final String  email;
  final String? phone;
  final String? avatarUrl;
  final String? coverUrl;
  final String? bio;
  final String? city;
  final String? country;
  final DateTime? dateOfBirth;
  final String  timezone;
  final String  language;
  final int     roleId;
  final String  roleName;
  final String? socialInstagram;
  final String? socialFacebook;
  final String? socialTwitter;
  final String? socialLinkedin;
  final DateTime  createdAt;
  final DateTime? profileUpdatedAt;

  const UserProfile({
    required this.id,
    required this.fullName,
    this.displayName,
    required this.username,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.coverUrl,
    this.bio,
    this.city,
    this.country,
    this.dateOfBirth,
    required this.timezone,
    required this.language,
    required this.roleId,
    required this.roleName,
    this.socialInstagram,
    this.socialFacebook,
    this.socialTwitter,
    this.socialLinkedin,
    required this.createdAt,
    this.profileUpdatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> j) {
    return UserProfile(
      id:               (j['id'] as num).toInt(),
      fullName:         j['full_name']?.toString() ?? '',
      displayName:      j['display_name']?.toString(),
      username:         j['username']?.toString() ?? '',
      email:            j['email']?.toString() ?? '',
      phone:            j['phone']?.toString(),
      avatarUrl:        j['avatar_url']?.toString(),
      coverUrl:         j['cover_url']?.toString(),
      bio:              j['bio']?.toString(),
      city:             j['city']?.toString(),
      country:          j['country']?.toString(),
      dateOfBirth:      j['date_of_birth'] != null
          ? DateTime.tryParse(j['date_of_birth'].toString())
          : null,
      timezone:         j['timezone']?.toString() ?? 'Asia/Kolkata',
      language:         j['language']?.toString() ?? 'en',
      roleId:           (j['role_id'] as num?)?.toInt() ?? 8,
      roleName:         j['role_name']?.toString() ?? 'Field Agent',
      socialInstagram:  j['social_instagram']?.toString(),
      socialFacebook:   j['social_facebook']?.toString(),
      socialTwitter:    j['social_twitter']?.toString(),
      socialLinkedin:   j['social_linkedin']?.toString(),
      createdAt:        DateTime.tryParse(j['created_at']?.toString() ?? '') ?? DateTime.now(),
      profileUpdatedAt: j['profile_updated_at'] != null
          ? DateTime.tryParse(j['profile_updated_at'].toString())
          : null,
    );
  }

  UserProfile copyWith({
    String?  displayName,
    String?  phone,
    String?  avatarUrl,
    String?  coverUrl,
    String?  bio,
    String?  city,
    String?  country,
    DateTime? dateOfBirth,
    String?  timezone,
    String?  language,
    String?  socialInstagram,
    String?  socialFacebook,
    String?  socialTwitter,
    String?  socialLinkedin,
    DateTime? profileUpdatedAt,
  }) {
    return UserProfile(
      id:               id,
      fullName:         fullName,
      displayName:      displayName      ?? this.displayName,
      username:         username,
      email:            email,
      phone:            phone            ?? this.phone,
      avatarUrl:        avatarUrl        ?? this.avatarUrl,
      coverUrl:         coverUrl         ?? this.coverUrl,
      bio:              bio              ?? this.bio,
      city:             city             ?? this.city,
      country:          country          ?? this.country,
      dateOfBirth:      dateOfBirth      ?? this.dateOfBirth,
      timezone:         timezone         ?? this.timezone,
      language:         language         ?? this.language,
      roleId:           roleId,
      roleName:         roleName,
      socialInstagram:  socialInstagram  ?? this.socialInstagram,
      socialFacebook:   socialFacebook   ?? this.socialFacebook,
      socialTwitter:    socialTwitter    ?? this.socialTwitter,
      socialLinkedin:   socialLinkedin   ?? this.socialLinkedin,
      createdAt:        createdAt,
      profileUpdatedAt: profileUpdatedAt ?? this.profileUpdatedAt,
    );
  }

  // ── Computed helpers ────────────────────────────────────────────────────────

  /// The name shown in the UI (display_name takes priority over full_name).
  String get preferredName => displayName?.isNotEmpty == true ? displayName! : fullName;

  /// Two-letter initials for avatar fallback.
  String get initials {
    final parts = preferredName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return preferredName.isNotEmpty ? preferredName[0].toUpperCase() : '?';
  }

  /// Location string combining city + country.
  String? get locationLabel {
    if (city != null && country != null) return '$city, $country';
    return city ?? country;
  }

  /// Formatted join date.
  String get joinedLabel =>
      DateFormat('d MMM yyyy').format(createdAt);

  /// Formatted date of birth.
  String? get dobLabel =>
      dateOfBirth != null ? DateFormat('d MMM yyyy').format(dateOfBirth!) : null;

  /// Whether user is manager / admin.
  bool get isManager => roleId == 1 || roleId == 2;

  /// Whether any social link is set.
  bool get hasSocialLinks =>
      (socialInstagram?.isNotEmpty ?? false) ||
      (socialFacebook?.isNotEmpty  ?? false) ||
      (socialTwitter?.isNotEmpty   ?? false) ||
      (socialLinkedin?.isNotEmpty  ?? false);

  Map<String, String?> toEditBody() => {
    'displayName':    displayName,
    'phone':          phone,
    'bio':            bio,
    'city':           city,
    'country':        country,
    'dateOfBirth':    dateOfBirth != null
        ? DateFormat('yyyy-MM-dd').format(dateOfBirth!)
        : null,
    'timezone':       timezone,
    'language':       language,
    'socialInstagram': socialInstagram,
    'socialFacebook':  socialFacebook,
    'socialTwitter':   socialTwitter,
    'socialLinkedin':  socialLinkedin,
  };
}

// ── AppVersion ────────────────────────────────────────────────────────────────

class AppVersion {
  final String  version;
  final bool    isLatest;
  final String? releaseNotes;
  final bool    forceUpdate;
  final String? minVersion;

  const AppVersion({
    required this.version,
    required this.isLatest,
    this.releaseNotes,
    required this.forceUpdate,
    this.minVersion,
  });

  factory AppVersion.fromJson(Map<String, dynamic> j) => AppVersion(
    version:      j['version']?.toString() ?? '1.0.0',
    isLatest:     j['isLatest'] as bool? ?? true,
    releaseNotes: j['releaseNotes']?.toString(),
    forceUpdate:  j['forceUpdate'] as bool? ?? false,
    minVersion:   j['minVersion']?.toString(),
  );
}
