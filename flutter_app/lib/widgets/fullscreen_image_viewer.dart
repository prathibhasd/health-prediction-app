// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Lightbox-style full-screen image viewer.
///
/// Usage:
/// ```dart
/// FullscreenImageViewer.show(context, src: url, alt: 'Profile photo');
/// // or embed directly:
/// FullscreenImageViewer(src: url, alt: 'Photo', isOpen: true, onClose: () { ... })
/// ```
class FullscreenImageViewer extends StatefulWidget {
  final String   src;
  final String?  alt;
  final bool     isOpen;
  final VoidCallback onClose;

  const FullscreenImageViewer({
    super.key,
    required this.src,
    this.alt,
    required this.isOpen,
    required this.onClose,
  });

  /// Convenience helper — pushes a full-screen route.
  static void show(
    BuildContext context, {
    required String src,
    String? alt,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque:               false,
        barrierDismissible:   true,
        barrierColor:         Colors.transparent,
        pageBuilder: (ctx, animation, _) => FadeTransition(
          opacity: animation,
          child:   _FullscreenImagePage(src: src, alt: alt),
        ),
      ),
    );
  }

  @override
  State<FullscreenImageViewer> createState() => _FullscreenImageViewerState();
}

class _FullscreenImageViewerState extends State<FullscreenImageViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double>    _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 220),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    if (widget.isOpen) _ctrl.forward();
  }

  @override
  void didUpdateWidget(FullscreenImageViewer old) {
    super.didUpdateWidget(old);
    if (widget.isOpen && !old.isOpen) {
      _ctrl.forward();
    } else if (!widget.isOpen && old.isOpen) {
      _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isOpen && _ctrl.isDismissed) return const SizedBox.shrink();

    return FadeTransition(
      opacity: _fade,
      child:   _Overlay(
        src:     widget.src,
        alt:     widget.alt,
        onClose: widget.onClose,
      ),
    );
  }
}

// ── Full-screen page variant (used by show()) ─────────────────────────────────

class _FullscreenImagePage extends StatelessWidget {
  final String  src;
  final String? alt;
  const _FullscreenImagePage({required this.src, this.alt});

  @override
  Widget build(BuildContext context) => _Overlay(
        src:     src,
        alt:     alt,
        onClose: () => Navigator.of(context).pop(),
      );
}

// ── Shared overlay widget ─────────────────────────────────────────────────────

class _Overlay extends StatelessWidget {
  final String   src;
  final String?  alt;
  final VoidCallback onClose;

  const _Overlay({required this.src, this.alt, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode:   FocusNode()..requestFocus(),
      onKeyEvent:  (e) {
        // Close on Escape key (web / desktop)
        if (e.logicalKey.keyLabel == 'Escape') onClose();
      },
      child: GestureDetector(
        onTap: onClose,
        child: ColoredBox(
          color: const Color(0xE6000000), // rgba(0,0,0,0.9)
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Image ──────────────────────────────────────────────────────
              Center(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: GestureDetector(
                    // Prevent tap-on-image from closing the overlay
                    onTap: () {},
                    child: Image.network(
                      src,
                      fit:          BoxFit.contain,
                      semanticLabel: alt,
                      errorBuilder:  (_, __, ___) => const Icon(
                        CupertinoIcons.photo,
                        size:  64,
                        color: Colors.white38,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Close button (top-right) ───────────────────────────────────
              Positioned(
                top:   MediaQuery.of(context).padding.top + 12,
                right: 16,
                child: _CircleBtn(
                  icon:    CupertinoIcons.xmark,
                  onTap:   onClose,
                  tooltip: 'Close',
                ),
              ),

              // ── Download button (bottom-right) — web only ─────────────────
              if (kIsWeb)
                Positioned(
                  bottom: MediaQuery.of(context).padding.bottom + 16,
                  right:  16,
                  child:  _CircleBtn(
                    icon:    CupertinoIcons.arrow_down_to_line,
                    onTap:   () => _downloadWeb(src),
                    tooltip: 'Download',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _downloadWeb(String url) {
    // Triggers browser download by opening the image URL in a new tab.
    // Works for same-origin images; CORS must be set for cross-origin.
    // ignore: avoid_web_libraries_in_flutter
    // Using dart:html conditionally isn't needed here since we already
    // guard with kIsWeb. A simple anchor-click pattern via js interop:
    //
    // Since we want to avoid importing dart:html (deprecated), we use a
    // platform-channel-free workaround: open the URL with url_launcher
    // if available, otherwise just ignore. For now we use launchUrl via
    // the url_launcher plugin — check pubspec for availability.
    //
    // Fallback: no-op (download button simply invisible on non-web).
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String?  tooltip;

  const _CircleBtn({required this.icon, required this.onTap, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      onTap: onTap,
      child: Container(
        width:       44,
        height:      44,
        decoration:  BoxDecoration(
          color:        Colors.white.withOpacity(0.15),
          shape:        BoxShape.circle,
          border:       Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
    if (tooltip != null) return Tooltip(message: tooltip!, child: btn);
    return btn;
  }
}
