// lib/widgets/policy/policy_sync_settings_section.dart
//
// PolicySyncSettingsSection — "Policy sync" section in the Settings screen.
//
// Shows:
//   • Policy version tile   (e.g. "v4 — synced 2 Apr 2026")
//   • Company tile
//   • Designation tile
//   • Amber stale-policy banner (if > 7 days old)
//   • "Force sync now" outlined button
//
// Drop it anywhere in a settings page:
//   PolicySyncSettingsSection()

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/services/policy_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class PolicySyncSettingsSection extends StatefulWidget {
  const PolicySyncSettingsSection({super.key});

  @override
  State<PolicySyncSettingsSection> createState() =>
      _PolicySyncSettingsSectionState();
}

class _PolicySyncSettingsSectionState
    extends State<PolicySyncSettingsSection> {
  final _svc = PolicyService();

  // Resolved async strings
  String  _versionLabel = '…';
  String  _companyName  = '…';
  String  _designation  = '…';
  bool    _syncing      = false;
  bool    _isStale      = false;

  @override
  void initState() {
    super.initState();
    _svc.isStale.addListener(_onStaleChanged);
    _svc.status.addListener(_onStatusChanged);
    _loadLabels();
  }

  @override
  void dispose() {
    _svc.isStale.removeListener(_onStaleChanged);
    _svc.status.removeListener(_onStatusChanged);
    super.dispose();
  }

  void _onStaleChanged() => setState(() => _isStale = _svc.isStale.value);

  void _onStatusChanged() {
    final syncing = _svc.status.value == PolicySyncStatus.syncing;
    if (!mounted) return;
    setState(() => _syncing = syncing);
    if (_svc.status.value == PolicySyncStatus.done) _loadLabels();
  }

  Future<void> _loadLabels() async {
    final v = await _svc.versionLabel();
    final c = await _svc.companyName();
    final d = await _svc.designationName();
    if (!mounted) return;
    setState(() {
      _versionLabel = v;
      _companyName  = c;
      _designation  = d;
      _isStale      = _svc.isStale.value;
    });
  }

  Future<void> _forceSync() async {
    setState(() => _syncing = true);
    await _svc.forceSync();
    await _loadLabels();
    if (!mounted) return;
    setState(() => _syncing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section header ─────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
          child: Text(
            'POLICY SYNC',
            style: AppTypography.caption.copyWith(
              color:         AppColors.textSecondary,
              fontWeight:    FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),

        // ── Tile card ─────────────────────────────────────────────────────
        Container(
          margin:     const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color:        Colors.white,
            borderRadius: BorderRadius.circular(12),
            border:       Border.all(color: AppColors.separator),
          ),
          child: Column(
            children: [
              _InfoTile(
                label: 'Policy version',
                trailing: _VersionChip(label: _versionLabel),
                first: true,
              ),
              _InfoTile(
                label:    'Company',
                trailing: _TrailingText(_companyName),
              ),
              _InfoTile(
                label:    'Designation',
                trailing: _TrailingText(_designation),
                last:     true,
              ),
            ],
          ),
        ),

        // ── Stale warning banner ───────────────────────────────────────────
        if (_isStale)
          _StaleBanner(
            onSync: _syncing ? null : _forceSync,
          ),

        // ── Force sync button ──────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _syncing ? null : _forceSync,
              icon: _syncing
                  ? const SizedBox(
                      width: 14, height: 14,
                      child: CupertinoActivityIndicator(),
                    )
                  : const Icon(CupertinoIcons.arrow_clockwise, size: 15),
              label: Text(_syncing ? 'Syncing…' : 'Force sync now'),
              style: OutlinedButton.styleFrom(
                foregroundColor:  AppColors.primary,
                side:             const BorderSide(color: AppColors.primary),
                padding:          const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize:   14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final String  label;
  final Widget  trailing;
  final bool    first;
  final bool    last;

  const _InfoTile({
    required this.label,
    required this.trailing,
    this.first = false,
    this.last  = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          title: Text(
            label,
            style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
          ),
          trailing: trailing,
          dense: true,
        ),
        if (!last)
          const Divider(
            height: 1,
            indent: 16,
            endIndent: 0,
            color: AppColors.separator,
          ),
      ],
    );
  }
}

/// Grey chip with monospace version string.
class _VersionChip extends StatelessWidget {
  final String label;
  const _VersionChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        AppColors.tableHeader,
        borderRadius: BorderRadius.circular(8),
        border:       Border.all(color: AppColors.separator),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize:   12,
          fontFamily: 'Courier',
          fontWeight: FontWeight.w600,
          color:      AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _TrailingText extends StatelessWidget {
  final String text;
  const _TrailingText(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.footnote.copyWith(color: AppColors.textSecondary),
    overflow: TextOverflow.ellipsis,
  );
}

/// Amber stale-policy banner with an inline sync icon button.
class _StaleBanner extends StatelessWidget {
  final VoidCallback? onSync;
  const _StaleBanner({this.onSync});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin:  const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color:        AppColors.warning.withOpacity(0.10),
        borderRadius: BorderRadius.circular(10),
        border:       Border.all(color: AppColors.warning.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.exclamationmark_triangle_fill,
            size:  16,
            color: AppColors.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Policy data may be outdated. Tap to sync.',
              style: AppTypography.footnote.copyWith(
                color: AppColors.warning,
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onSync,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color:        AppColors.warning.withOpacity(0.15),
                shape:        BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.arrow_clockwise,
                size:  15,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
