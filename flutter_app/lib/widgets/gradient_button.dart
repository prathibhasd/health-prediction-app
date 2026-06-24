import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Apple-style gradient button with hover glow, press scale, and loading state.
class GradientButton extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final bool isLoading;
  final double height;
  final double borderRadius;
  final List<Color> colors;

  const GradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.height = 52,
    this.borderRadius = 16,
    this.colors = const [Color(0xFF007AFF), Color(0xFF0051FF)],
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _active => widget.onTap != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: _active ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: _active ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _active ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: _active ? () => setState(() => _pressed = false) : null,
        onTap: _active ? widget.onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: widget.height,
          transform: Matrix4.identity()
            ..scale(_pressed ? 0.965 : (_hovered ? 1.012 : 1.0)),
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isLoading
                  ? widget.colors.map((c) => c.withOpacity(0.55)).toList()
                  : widget.colors,
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: widget.colors.first
                    .withOpacity(_hovered ? 0.52 : (_pressed ? 0.28 : 0.34)),
                blurRadius: _hovered ? 28 : 16,
                offset: const Offset(0, 6),
                spreadRadius: _hovered ? 2 : 0,
              ),
            ],
          ),
          child: Center(
            child: widget.isLoading
                ? const CupertinoActivityIndicator(color: Colors.white)
                : Text(
                    widget.label,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -0.1,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
