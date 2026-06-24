// lib/widgets/policy/policy_first_login_sheet.dart
//
// PolicyFirstLoginSheet — modal bottom-sheet shown on first login while
// the policy is being fetched and cached.
//
// Usage (call right after successful login, before navigating to dashboard):
//
//   await PolicyFirstLoginSheet.show(context);
//
// The sheet drives itself: it listens to PolicyService.status and
// auto-dismisses once all 3 steps complete. If the policy fetch errors it
// shows a retry option instead of auto-dismissing.
//
// Steps:
//   1. Fetching policy       (syncing)
//   2. Loading entitlements  (done when policy JSON parsed)
//   3. Ready                 (all set)

import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/services/policy_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Step model
// ─────────────────────────────────────────────────────────────────────────────

enum _StepState { pending, running, done, error }

class _SetupStep {
  final IconData  icon;
  final String    label;
  _StepState      state;

  _SetupStep({required this.icon, required this.label, this.state = _StepState.pending});
}

// ─────────────────────────────────────────────────────────────────────────────
// Public entry-point
// ─────────────────────────────────────────────────────────────────────────────

class PolicyFirstLoginSheet extends StatelessWidget {
  const PolicyFirstLoginSheet({super.key});

  /// Shows the sheet and returns after all steps complete (or user retries).
  /// Awaiting this ensures the policy is loaded before the caller navigates.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context:           context,
      isDismissible:     false,
      enableDrag:        false,
      backgroundColor:   Colors.transparent,
      isScrollControlled: true,
      builder:           (_) => const _PolicyFirstLoginSheetBody(),
    );
  }

  @override
  Widget build(BuildContext context) => const _PolicyFirstLoginSheetBody();
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet body (stateful — drives its own animation)
// ─────────────────────────────────────────────────────────────────────────────

class _PolicyFirstLoginSheetBody extends StatefulWidget {
  const _PolicyFirstLoginSheetBody();

  @override
  State<_PolicyFirstLoginSheetBody> createState() =>
      _PolicyFirstLoginSheetBodyState();
}

class _PolicyFirstLoginSheetBodyState
    extends State<_PolicyFirstLoginSheetBody>
    with SingleTickerProviderStateMixin {
  final _svc = PolicyService();

  late final AnimationController _slideCtrl;
  late final Animation<Offset>   _slideAnim;

  // Step list
  late final List<_SetupStep> _steps;

  bool _hasError   = false;
  bool _allDone    = false;

  @override
  void initState() {
    super.initState();

    _steps = [
      _SetupStep(icon: CupertinoIcons.cloud_download,  label: 'Fetching policy',        state: _StepState.running),
      _SetupStep(icon: CupertinoIcons.person_badge_plus, label: 'Loading entitlements',  state: _StepState.pending),
      _SetupStep(icon: CupertinoIcons.checkmark_shield, label: 'Ready',                  state: _StepState.pending),
    ];

    _slideCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 1),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));

    _slideCtrl.forward();

    _svc.status.addListener(_onStatusChanged);
    // Kick off sync (idempotent if already running)
    _svc.syncOnLogin();
  }

  @override
  void dispose() {
    _svc.status.removeListener(_onStatusChanged);
    _slideCtrl.dispose();
    super.dispose();
  }

  // ── Status listener ────────────────────────────────────────────────────────

  void _onStatusChanged() {
    if (!mounted) return;
    final status = _svc.status.value;

    switch (status) {
      case PolicySyncStatus.syncing:
        setState(() {
          _steps[0].state = _StepState.running;
          _steps[1].state = _StepState.pending;
          _steps[2].state = _StepState.pending;
          _hasError = false;
        });

      case PolicySyncStatus.done:
        setState(() {
          _steps[0].state = _StepState.done;
          _steps[1].state = _StepState.running;
          _hasError       = false;
        });
        // Small delay so user sees step 2 animate
        Future.delayed(const Duration(milliseconds: 500), () {
          if (!mounted) return;
          setState(() => _steps[1].state = _StepState.done);
          Future.delayed(const Duration(milliseconds: 400), () {
            if (!mounted) return;
            setState(() {
              _steps[2].state = _StepState.done;
              _allDone        = true;
            });
            // Auto-dismiss after user sees "Ready"
            Future.delayed(const Duration(milliseconds: 700), () {
              if (mounted) Navigator.of(context).pop();
            });
          });
        });

      case PolicySyncStatus.error:
        setState(() {
          _steps[0].state = _StepState.error;
          _hasError       = true;
        });

      case PolicySyncStatus.idle:
        break;
    }
  }

  // ── Retry ──────────────────────────────────────────────────────────────────

  Future<void> _retry() async {
    setState(() {
      for (final s in _steps) { s.state = _StepState.pending; }
      _steps[0].state = _StepState.running;
      _hasError       = false;
    });
    await _svc.syncOnLogin();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnim,
      child: Container(
        decoration: const BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          left:   24,
          right:  24,
          top:    24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Handle ────────────────────────────────────────────────────
            Center(
              child: Container(
                width:  40, height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color:        AppColors.separator,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // ── Title ─────────────────────────────────────────────────────
            Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color:        AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    CupertinoIcons.doc_text_search,
                    size:  20,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Setting up your expense policy',
                        style: AppTypography.headline.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'This takes just a moment…',
                        style: AppTypography.footnote,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // ── Step list ─────────────────────────────────────────────────
            ..._steps.asMap().entries.map((e) => _StepRow(
              step:     e.value,
              index:    e.key,
              isLast:   e.key == _steps.length - 1,
            )),

            // ── Error UI ──────────────────────────────────────────────────
            if (_hasError) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color:        AppColors.danger.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border:       Border.all(color: AppColors.danger.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.wifi_slash,
                      size:  16,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _svc.syncError.value ??
                            'Could not connect to the server. '
                            'Policy data may be unavailable offline.',
                        style: AppTypography.footnote.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side:   const BorderSide(color: AppColors.separator),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape:   RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Continue offline'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _retry,
                      icon:  const Icon(CupertinoIcons.arrow_clockwise, size: 15),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape:   RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],

            // ── All-done success note ─────────────────────────────────────
            if (_allDone && !_hasError) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color:        AppColors.success.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(10),
                  border:       Border.all(color: AppColors.success.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      size:  16,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Your policy is ready.',
                      style: AppTypography.footnote.copyWith(
                        color:      AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Single animated step row
// ─────────────────────────────────────────────────────────────────────────────

class _StepRow extends StatelessWidget {
  final _SetupStep step;
  final int        index;
  final bool       isLast;

  const _StepRow({
    required this.step,
    required this.index,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final Color  iconBg;
    final Color  iconFg;
    final Widget indicator;

    switch (step.state) {
      case _StepState.done:
        iconBg    = AppColors.success.withOpacity(0.12);
        iconFg    = AppColors.success;
        indicator = const Icon(
          CupertinoIcons.checkmark_circle_fill,
          size:  22,
          color: AppColors.success,
        );

      case _StepState.running:
        iconBg    = AppColors.primary.withOpacity(0.10);
        iconFg    = AppColors.primary;
        indicator = const SizedBox(
          width: 22, height: 22,
          child: CupertinoActivityIndicator(radius: 11),
        );

      case _StepState.error:
        iconBg    = AppColors.danger.withOpacity(0.10);
        iconFg    = AppColors.danger;
        indicator = const Icon(
          CupertinoIcons.xmark_circle_fill,
          size:  22,
          color: AppColors.danger,
        );

      case _StepState.pending:
        iconBg    = AppColors.tableHeader;
        iconFg    = AppColors.textTertiary;
        indicator = Icon(
          CupertinoIcons.circle,
          size:  22,
          color: AppColors.textTertiary.withOpacity(0.4),
        );
    }

    final Color textColor = switch (step.state) {
      _StepState.done    => AppColors.textPrimary,
      _StepState.running => AppColors.primary,
      _StepState.error   => AppColors.danger,
      _StepState.pending => AppColors.textTertiary,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 0),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Left column: icon + connector line ───────────────────────
            Column(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color:        iconBg,
                    shape:        BoxShape.circle,
                  ),
                  child: Icon(step.icon, size: 18, color: iconFg),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width:  2,
                      color:  AppColors.separator,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                    ),
                  ),
                if (isLast) const SizedBox(height: 4),
              ],
            ),

            const SizedBox(width: 14),

            // ── Right column: label + animated checkmark ─────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        step.label,
                        style: TextStyle(
                          fontSize:   14,
                          fontWeight: step.state == _StepState.running
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: textColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, anim) => ScaleTransition(
                        scale: anim,
                        child: child,
                      ),
                      child: SizedBox(
                        key: ValueKey(step.state),
                        width: 22, height: 22,
                        child: indicator,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
