import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'custom_text_field.dart';
import 'gradient_button.dart';

/// White login form card used on the right side of split layouts (desktop /
/// tablet) and as the overlapping card on mobile.
///
/// [showLogo] = true  → shows logo + PlasmaGen header + divider inside card
///              (used on desktop / tablet where the info panel is off to the side)
/// [showLogo] = false → skips header section
///              (used on mobile where the info panel is above the card)
class LoginCard extends StatelessWidget {
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final bool isLoading;
  final String? errorMessage;
  final bool obscurePassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;
  final bool showLogo;

  const LoginCard({
    super.key,
    required this.usernameController,
    required this.passwordController,
    required this.isLoading,
    required this.errorMessage,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onLogin,
    this.showLogo = true,
  });

  static const _btnColors = [Color(0xFF1E6BFF), Color(0xFF0047FF)];

  @override
  Widget build(BuildContext context) {
    final pad = showLogo ? 32.0 : 24.0;
    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.09),
            blurRadius: 40,
            offset: const Offset(0, 16),
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Optional logo header ─────────────────────────────────────────
          if (showLogo) ...[
            Center(
              child: Column(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E4DB7), Color(0xFF0F2A66)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1E4DB7).withOpacity(0.32),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                          spreadRadius: -2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      CupertinoIcons.drop_fill,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'PlasmaGen',
                    style: TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    '2026',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                      letterSpacing: 3.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Divider(height: 1, thickness: 1, color: Color(0xFFF0F0F5)),
            const SizedBox(height: 24),
          ],

          // ── Welcome text ─────────────────────────────────────────────────
          const Text(
            'Welcome back',
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Sign in to your account',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),

          // ── Username ─────────────────────────────────────────────────────
          CustomTextField(
            controller: usernameController,
            placeholder: 'Username',
            prefixIcon: CupertinoIcons.person,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),

          // ── Password ─────────────────────────────────────────────────────
          CustomTextField(
            controller: passwordController,
            placeholder: 'Password',
            prefixIcon: CupertinoIcons.lock,
            obscureText: obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onLogin(),
            suffixIcon: GestureDetector(
              onTap: onTogglePassword,
              child: Icon(
                obscurePassword
                    ? CupertinoIcons.eye
                    : CupertinoIcons.eye_slash,
                color: AppColors.textSecondary,
                size: 18,
              ),
            ),
          ),

          // ── Error banner ─────────────────────────────────────────────────
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.danger.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.danger.withOpacity(0.22),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.exclamationmark_circle,
                    color: AppColors.danger,
                    size: 15,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 13,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // ── Sign In button ────────────────────────────────────────────────
          GradientButton(
            label: 'Sign In',
            isLoading: isLoading,
            onTap: isLoading ? null : onLogin,
            height: 52,
            borderRadius: 14,
            colors: _btnColors,
          ),
        ],
      ),
    );
  }
}
