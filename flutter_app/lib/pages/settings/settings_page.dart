// lib/pages/settings/settings_page.dart
//
// SettingsPage — unified settings screen shown at /settings.
// Sections:
//   1. Policy Sync      — PolicySyncSettingsSection (version, company, stale banner)
//   2. Admin links      — entity features, user-report mapping, work-location mapping, KM mapping
//   3. Account          — profile link, logout

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../widgets/policy/policy_sync_settings_section.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.chevron_left,
              color: AppColors.primary, size: 20),
        ),
        title: Text(
          'Settings',
          style: AppTypography.headline
              .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          // ── Policy sync ───────────────────────────────────────────────────
          _SectionHeader(label: 'Policy'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: PolicySyncSettingsSection(),
          ),
          const SizedBox(height: 16),

          // ── Admin ─────────────────────────────────────────────────────────
          _SectionHeader(label: 'Admin'),
          _SettingsTile(
            icon: CupertinoIcons.building_2_fill,
            label: 'Entity Feature Settings',
            onTap: () => context.goNamed('entityFeatureSettings'),
          ),
          _SettingsTile(
            icon: CupertinoIcons.person_2_fill,
            label: 'User Report Mapping',
            onTap: () => context.goNamed('userReportMappings'),
          ),
          _SettingsTile(
            icon: CupertinoIcons.map_pin_ellipse,
            label: 'Work Location Mapping',
            onTap: () => context.goNamed('workLocationMappings'),
          ),
          _SettingsTile(
            icon: CupertinoIcons.car_fill,
            label: 'KM Mapping',
            onTap: () => context.goNamed('userKmMapping'),
          ),
          _SettingsTile(
            icon: CupertinoIcons.doc_text_fill,
            label: 'T&E Policy Configuration',
            onTap: () => context.goNamed('policyWizard'),
          ),
          const SizedBox(height: 16),

          // ── Account ───────────────────────────────────────────────────────
          _SectionHeader(label: 'Account'),
          _SettingsTile(
            icon: CupertinoIcons.person_circle_fill,
            label: 'Profile',
            onTap: () => context.goNamed('profile'),
          ),
          _SettingsTile(
            icon: CupertinoIcons.square_arrow_left,
            label: 'Log out',
            labelColor: AppColors.danger,
            onTap: () => _confirmLogout(context),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to access the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Log out',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ApiService.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pg_user');
    if (context.mounted) context.goNamed('login');
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData    icon;
  final String      label;
  final Color?      labelColor;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBackground,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 20,
                  color: labelColor ?? AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.body.copyWith(
                    color: labelColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
              Icon(CupertinoIcons.chevron_right,
                  size: 14, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
