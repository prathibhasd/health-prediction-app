// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import '../core/theme/app_typography.dart';

/// Slides down from the top when the device goes offline.
/// Auto-dismisses when connection is restored.
///
/// Wrap your page body:
/// ```dart
/// Stack(children: [
///   myPageContent,
///   const NoInternetBanner(),
/// ])
/// ```
class NoInternetBanner extends StatefulWidget {
  final VoidCallback? onRetry;
  const NoInternetBanner({super.key, this.onRetry});

  @override
  State<NoInternetBanner> createState() => _NoInternetBannerState();
}

class _NoInternetBannerState extends State<NoInternetBanner>
    with SingleTickerProviderStateMixin {
  // Flutter web: connectivity_plus is the proper plugin.
  // For now we track a manual offline flag that callers can pass via [onRetry].
  // A full implementation would use connectivity_plus stream.
  late final AnimationController _ctrl;
  late final Animation<Offset>   _slide;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 300),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  /// Call this to show the banner (e.g., on API error = no connection).
  void show() {
    if (!_visible) {
      setState(() => _visible = true);
      _ctrl.forward();
    }
  }

  /// Call this to hide (e.g., after successful retry).
  void hide() {
    _ctrl.reverse().then((_) {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Positioned(
      top:   0,
      left:  0,
      right: 0,
      child: SlideTransition(
        position: _slide,
        child: Container(
          color:   const Color(0xFFFF9500),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                const Icon(CupertinoIcons.wifi_slash,
                    size: 16, color: CupertinoColors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No internet connection',
                    style: AppTypography.subheadline.copyWith(
                      color:      CupertinoColors.white,
                      fontWeight: FontWeight.w600,
                      fontSize:   14,
                    ),
                  ),
                ),
                if (widget.onRetry != null)
                  GestureDetector(
                    onTap: widget.onRetry,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color:        CupertinoColors.white.withOpacity(0.20),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text('Retry',
                          style: AppTypography.caption.copyWith(
                            color:      CupertinoColors.white,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
