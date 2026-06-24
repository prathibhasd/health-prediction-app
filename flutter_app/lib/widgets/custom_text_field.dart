import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Apple-style text field with animated focus border and optional suffix icon.
/// Height: 50px, border-radius: 14, subtle grey background.
class CustomTextField extends StatefulWidget {
  final TextEditingController controller;
  final String placeholder;
  final IconData prefixIcon;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.placeholder,
    required this.prefixIcon,
    this.obscureText = false,
    this.textInputAction,
    this.keyboardType,
    this.onSubmitted,
    this.suffixIcon,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField>
    with SingleTickerProviderStateMixin {
  late FocusNode _focus;
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _focus = FocusNode();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _ctrl.forward();
      } else {
        _ctrl.reverse();
      }
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      // TextField is built once and passed in as a stable child
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.obscureText,
        textInputAction: widget.textInputAction,
        keyboardType: widget.keyboardType,
        onSubmitted: widget.onSubmitted,
        // Vertically centers the text (and hint) within the fixed-height container.
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(
          fontFamily: '.SF Pro Text',
          fontSize: 15,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          // isDense removes Flutter's implicit top/bottom spacing reserved for
          // labels and helper text, which would otherwise push the text upward.
          isDense: true,
          hintText: widget.placeholder,
          hintStyle: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 15,
            color: AppColors.textTertiary,
          ),
          // Use Align so the icon is always vertically centered inside the
          // 50px icon-constraint box regardless of text/font metrics.
          prefixIcon: Align(
            alignment: Alignment.center,
            widthFactor: 1.0,
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 10),
              child: Icon(widget.prefixIcon,
                  color: AppColors.textSecondary, size: 18),
            ),
          ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 46, minHeight: 50),
          suffixIcon: widget.suffixIcon != null
              ? Align(
                  alignment: Alignment.center,
                  widthFactor: 1.0,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: widget.suffixIcon,
                  ),
                )
              : null,
          suffixIconConstraints:
              const BoxConstraints(minWidth: 44, minHeight: 50),
          border: InputBorder.none,
          // Horizontal only — no vertical padding; isDense + textAlignVertical
          // handle the vertical centering instead.
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16),
        ),
      ),
      builder: (context, child) {
        final t = _anim.value;
        return Container(
          height: 50,
          decoration: BoxDecoration(
            color: Color.lerp(
              const Color(0xFFF2F2F7),
              const Color(0xFFEDF4FF),
              t,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Color.lerp(
                Colors.transparent,
                AppColors.primary.withOpacity(0.55),
                t,
              )!,
              width: 1.5,
            ),
            boxShadow: t > 0
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.10 * t),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: child,
        );
      },
    );
  }
}
