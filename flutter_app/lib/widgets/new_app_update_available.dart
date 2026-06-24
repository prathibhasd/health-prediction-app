// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_service.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../models/user_profile_model.dart';
import '../url_api.dart';

/// Checks for a new app version on mount and shows:
/// • Bottom sheet (mobile / tablet)
/// • Top banner (web)
///
/// Dismissed versions are stored in SharedPreferences so the
/// prompt does not re-appear until a newer version is released.
///
/// Usage — place inside a Stack on the dashboard:
/// ```dart
/// Stack(children: [
///   dashboardContent,
///   NewAppUpdateAvailable(platform: 'web', currentVersion: '1.0.0'),
/// ])
/// ```
class NewAppUpdateAvailable extends StatefulWidget {
  final String platform;       // 'ios' | 'android' | 'web'
  final String currentVersion; // e.g. '1.0.0'

  const NewAppUpdateAvailable({
    super.key,
    required this.platform,
    required this.currentVersion,
  });

  @override
  State<NewAppUpdateAvailable> createState() => _NewAppUpdateAvailableState();
}

class _NewAppUpdateAvailableState extends State<NewAppUpdateAvailable>
    with SingleTickerProviderStateMixin {
  AppVersion? _version;
  bool        _dismissed = false;

  static const _prefKey = 'pg_dismissed_version';

  @override
  void initState() {
    super.initState();
    _checkVersion();
  }

  Future<void> _checkVersion() async {
    final res = await ApiService.get(
      UrlApi.profileAppVersion,
      queryParams: {
        'platform': widget.platform,
        'current':  widget.currentVersion,
      },
    );
    if (!mounted) return;
    if (res['success'] == true) {
      final v = AppVersion.fromJson(res['data'] as Map<String, dynamic>);
      if (v.isLatest) return; // already on latest

      // Check if user already dismissed this exact version
      final prefs   = await SharedPreferences.getInstance();
      final skipped = prefs.getString(_prefKey);
      if (skipped == v.version) return;

      if (mounted) setState(() => _version = v);
    }
  }

  Future<void> _dismiss() async {
    final prefs = await SharedPreferences.getInstance();
    if (_version != null) {
      await prefs.setString(_prefKey, _version!.version);
    }
    if (mounted) setState(() => _dismissed = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed || _version == null) return const SizedBox.shrink();

    // Force update blocks dismissal
    final canDismiss = !_version!.forceUpdate;
    final isWeb      = widget.platform == 'web';

    return isWeb
        ? _WebBanner(
            version:     _version!,
            canDismiss:  canDismiss,
            onDismiss:   _dismiss,
          )
        : _BottomSheet(
            version:    _version!,
            canDismiss: canDismiss,
            onDismiss:  _dismiss,
          );
  }
}

// ── Web top banner ────────────────────────────────────────────────────────────

class _WebBanner extends StatefulWidget {
  final AppVersion   version;
  final bool         canDismiss;
  final VoidCallback onDismiss;
  const _WebBanner({
    required this.version,
    required this.canDismiss,
    required this.onDismiss,
  });

  @override
  State<_WebBanner> createState() => _WebBannerState();
}

class _WebBannerState extends State<_WebBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 320));
    _slide = Tween<Offset>(
      begin: const Offset(0, -1), end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Positioned(
    top: 0, left: 0, right: 0,
    child: SlideTransition(
      position: _slide,
      child: Container(
        color:   AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            const Icon(CupertinoIcons.arrow_down_circle_fill,
                size: 16, color: CupertinoColors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Version ${widget.version.version} is available. '
                '${widget.version.releaseNotes ?? ''}',
                style: AppTypography.caption.copyWith(
                  color: CupertinoColors.white, fontSize: 13,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            GestureDetector(
              onTap: () {},
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color:        CupertinoColors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('Update Now',
                    style: AppTypography.caption.copyWith(
                      color:      AppColors.primary,
                      fontWeight: FontWeight.w700,
                    )),
              ),
            ),
            if (widget.canDismiss) ...[
              const SizedBox(width: 10),
              GestureDetector(
                onTap: widget.onDismiss,
                child: const Icon(CupertinoIcons.xmark,
                    size: 14, color: CupertinoColors.white),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

// ── Mobile bottom sheet ───────────────────────────────────────────────────────

class _BottomSheet extends StatefulWidget {
  final AppVersion   version;
  final bool         canDismiss;
  final VoidCallback onDismiss;
  const _BottomSheet({
    required this.version,
    required this.canDismiss,
    required this.onDismiss,
  });

  @override
  State<_BottomSheet> createState() => _BottomSheetState();
}

class _BottomSheetState extends State<_BottomSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset>   _slide;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this,
        duration: const Duration(milliseconds: 340));
    _slide = Tween<Offset>(
      begin: const Offset(0, 1), end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Positioned(
    bottom: 0, left: 0, right: 0,
    child: SlideTransition(
      position: _slide,
      child: Container(
        decoration: const BoxDecoration(
          color:        AppColors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color:      Color(0x22000000),
              blurRadius: 24,
              offset:     Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 36, height: 4,
              decoration: BoxDecoration(
                color:        AppColors.separator,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Icon(CupertinoIcons.arrow_down_circle_fill,
                size: 40, color: AppColors.primary),
            const SizedBox(height: 12),
            Text('Update Available',
                style: AppTypography.title2.copyWith(
                  color:      AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: 6),
            Text(
              'Version ${widget.version.version} is ready to install.',
              style: AppTypography.subheadline.copyWith(
                color:    AppColors.textSecondary,
                fontSize: 15,
              ),
              textAlign: TextAlign.center,
            ),
            if (widget.version.releaseNotes?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(
                widget.version.releaseNotes!,
                style: AppTypography.caption.copyWith(
                  color:    AppColors.textTertiary,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  decoration: BoxDecoration(
                    color:        AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text('Update Now',
                        style: AppTypography.headline.copyWith(
                          color:      CupertinoColors.white,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ),
              ),
            ),
            if (widget.canDismiss) ...[
              const SizedBox(height: 12),
              CupertinoButton(
                onPressed: widget.onDismiss,
                child: Text('Later',
                    style: AppTypography.body.copyWith(
                      color:    AppColors.textSecondary,
                      fontSize: 15,
                    )),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
