// HQExpenseFormScreen — simple HQ daily-allowance claim.
// Zone is fixed to HQ; allowance is pre-filled from policy (read-only).
// Only field the agent fills in is an optional remarks box.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/entitlement_model.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary    = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface    = Colors.white;
const Color _kBorder     = Color(0xFFE5E7EB);
const Color _kText       = Color(0xFF111827);
const Color _kSubText    = Color(0xFF6B7280);
const Color _kGreen      = Color(0xFF10B981);
const Color _kRed        = Color(0xFFEF4444);
const Color _kInfoBg     = Color(0xFFEFF6FF);
const Color _kInfoBorder = Color(0xFF93C5FD);
const double _kRadius    = 8;

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class HQExpenseFormScreen extends StatefulWidget {
  final DateTime         claimDate;
  final EntitlementModel entitlement;

  const HQExpenseFormScreen({
    super.key,
    required this.claimDate,
    required this.entitlement,
  });

  @override
  State<HQExpenseFormScreen> createState() => _HQExpenseFormScreenState();
}

class _HQExpenseFormScreenState extends State<HQExpenseFormScreen> {
  // ── State ─────────────────────────────────────────────────────────────────

  final _remarksCtrl = TextEditingController();
  final _formKey     = GlobalKey<FormState>();

  bool    _loadingTourPlan  = true;
  bool    _hasTourPlan      = false;
  String? _tourPlanName;
  int?    _tourPlanId;
  String? _checkInTime;

  bool    _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _checkTourPlan();
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  // ── Tour plan check ───────────────────────────────────────────────────────

  Future<void> _checkTourPlan() async {
    setState(() => _loadingTourPlan = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(widget.claimDate);
      final res     = await ApiService.checkTourPlan(dateStr);
      if (!mounted) return;
      if (res['success'] == true) {
        final d = res['data'] as Map<String, dynamic>;
        setState(() {
          _hasTourPlan     = d['has_tour_plan'] == true;
          _tourPlanName    = d['blood_bank_name']?.toString();
          _tourPlanId      = (d['tour_plan_id'] as num?)?.toInt();
          _checkInTime     = d['check_in_time']?.toString();
          _loadingTourPlan = false;
        });
      } else {
        setState(() { _hasTourPlan = false; _loadingTourPlan = false; });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() { _hasTourPlan = false; _loadingTourPlan = false; });
    }
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() { _submitting = true; _submitError = null; });

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(widget.claimDate);
      final body = {
        'date':               dateStr,
        'zone':               'hq',
        'allowance_amount':   widget.entitlement.dailyAllowance,
        'remarks':            _remarksCtrl.text.trim(),
        'tour_plan_verified': _hasTourPlan,
        'tour_plan_id':       _tourPlanId,
        'submitted_at':       DateTime.now().toIso8601String(),
      };

      final res = await ApiService.submitExpense(body);
      if (!mounted) return;

      if (res['success'] == true) {
        _showSuccessSheet();
      } else {
        setState(() {
          _submitError = res['error']?.toString() ?? 'Submission failed';
          _submitting  = false;
        });
      }
    } on _HttpException catch (e) {
      if (!mounted) return;
      setState(() { _submitError = e.message; _submitting = false; });
    } catch (e) {
      if (!mounted) return;
      // Parse HTTP error codes forwarded by ApiService as exception messages.
      final msg = e.toString();
      if (msg.contains('409')) {
        setState(() {
          _submitError = 'You already have an expense for this date.';
          _submitting  = false;
        });
      } else if (msg.contains('423')) {
        setState(() {
          _submitError =
              'Submission deadline has passed. Contact COO for override.';
          _submitting = false;
        });
      } else {
        setState(() {
          _submitError = 'Network error. Please try again.';
          _submitting  = false;
        });
      }
    }
  }

  // ── Success sheet ─────────────────────────────────────────────────────────

  void _showSuccessSheet() {
    showModalBottomSheet<void>(
      context:          context,
      isDismissible:    false,
      enableDrag:       false,
      backgroundColor:  Colors.transparent,
      builder: (_) => _SuccessSheet(
        onDone: () {
          // Pop sheet + form + picker — back to dashboard
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final tt     = Theme.of(context).textTheme;
    final fmt    = NumberFormat('#,##0.##', 'en_IN');
    final dayFmt = DateFormat('d MMM yyyy');

    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation:              0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _kText,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'HQ Allowance — ${dayFmt.format(widget.claimDate)}',
          style: tt.titleMedium?.copyWith(
              color: _kText, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ── Zone / allowance info card ─────────────────────────
                    _InfoCard(
                      rows: [
                        const _InfoRow(
                          label: 'Zone',
                          value: 'HQ (≤50 km)',
                          valueColor: _kPrimary,
                        ),
                        _InfoRow(
                          label: 'Allowance',
                          value:
                              'INR ${fmt.format(widget.entitlement.dailyAllowance)}',
                          valueColor: _kGreen,
                          bold: true,
                        ),
                        const _InfoRow(
                          label: 'Overnight stay',
                          value: 'Not permitted',
                          valueColor: _kRed,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── Tour plan confirmation ─────────────────────────────
                    _SectionHeader(label: 'Tour plan confirmation', tt: tt),
                    const SizedBox(height: 10),
                    _TourPlanStatus(
                      loading:      _loadingTourPlan,
                      hasTourPlan:  _hasTourPlan,
                      tourPlanName: _tourPlanName,
                      checkInTime:  _checkInTime,
                    ),
                    const SizedBox(height: 20),

                    // ── Remarks ───────────────────────────────────────────
                    _SectionHeader(label: 'Remarks', tt: tt),
                    const SizedBox(height: 4),
                    Text(
                      'Optional — visible to your manager',
                      style: tt.bodySmall?.copyWith(color: _kSubText),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _remarksCtrl,
                      maxLines:   3,
                      maxLength:  500,
                      decoration: InputDecoration(
                        hintText: 'Add any notes for your manager',
                        hintStyle:
                            const TextStyle(color: _kSubText, fontSize: 13),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(_kRadius),
                          borderSide:   const BorderSide(color: _kBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(_kRadius),
                          borderSide:   const BorderSide(color: _kBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(_kRadius),
                          borderSide: const BorderSide(
                              color: _kPrimary, width: 1.5),
                        ),
                        filled:          true,
                        fillColor:       _kSurface,
                        contentPadding:  const EdgeInsets.all(12),
                        isDense:         true,
                        counterStyle:
                            const TextStyle(fontSize: 11, color: _kSubText),
                      ),
                      style: const TextStyle(fontSize: 14, color: _kText),
                      validator: (v) {
                        if ((v?.length ?? 0) > 500) {
                          return 'Remarks must be 500 characters or fewer';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // ── Supporting info ───────────────────────────────────
                    _SectionHeader(label: 'Supporting info', tt: tt),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color:        const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(_kRadius),
                        border:       Border.all(color: _kBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded,
                              size: 16, color: _kSubText),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Your HQ allowance is pre-approved. '
                              'No bills required for this zone.',
                              style: tt.bodySmall?.copyWith(
                                  color: _kSubText, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Submit error ──────────────────────────────────────
                    if (_submitError != null) ...[
                      const SizedBox(height: 16),
                      _ErrorBanner(message: _submitError!),
                    ],

                    const SizedBox(height: 90),
                  ],
                ),
              ),
            ),
          ),

          // ── Sticky submit bar ──────────────────────────────────────────
          _SubmitBar(submitting: _submitting, onSubmit: _submit),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Info card — blue-tinted, left border
// ─────────────────────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final List<_InfoRow> rows;
  const _InfoCard({required this.rows});

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              decoration: const BoxDecoration(
                color: _kPrimary,
                borderRadius: BorderRadius.only(
                  topLeft:    Radius.circular(_kRadius),
                  bottomLeft: Radius.circular(_kRadius),
                ),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                decoration: const BoxDecoration(
                  color: _kInfoBg,
                  borderRadius: BorderRadius.only(
                    topRight:    Radius.circular(_kRadius),
                    bottomRight: Radius.circular(_kRadius),
                  ),
                  border: Border(
                    top:    BorderSide(color: _kInfoBorder),
                    right:  BorderSide(color: _kInfoBorder),
                    bottom: BorderSide(color: _kInfoBorder),
                  ),
                ),
                child: Column(
                  children: rows
                      .map((r) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: r,
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      );
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color  valueColor;
  final bool   bold;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor = _kText,
    this.bold       = false,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 13, color: _kSubText,
                  fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize:   14,
                color:      valueColor,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Tour plan status widget
// ─────────────────────────────────────────────────────────────────────────────

class _TourPlanStatus extends StatelessWidget {
  final bool    loading;
  final bool    hasTourPlan;
  final String? tourPlanName;
  final String? checkInTime;

  const _TourPlanStatus({
    required this.loading,
    required this.hasTourPlan,
    this.tourPlanName,
    this.checkInTime,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    if (loading) {
      return Container(
        height: 52,
        decoration: BoxDecoration(
          color:        Colors.grey.shade100,
          borderRadius: BorderRadius.circular(_kRadius),
        ),
        child: const Center(
          child: SizedBox(
            width: 20, height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: _kPrimary),
          ),
        ),
      );
    }

    if (hasTourPlan) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color:        _kGreen.withOpacity(0.07),
          borderRadius: BorderRadius.circular(_kRadius),
          border:       Border.all(color: _kGreen.withOpacity(0.30)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                size: 18, color: _kGreen),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tour plan found',
                    style: TextStyle(
                        fontSize: 13,
                        color: _kGreen,
                        fontWeight: FontWeight.w700),
                  ),
                  if (tourPlanName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      tourPlanName!,
                      style: tt.bodySmall?.copyWith(
                          color: _kGreen.withOpacity(0.80)),
                    ),
                  ],
                ],
              ),
            ),
            if (checkInTime != null)
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:        _kGreen.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  checkInTime!,
                  style: const TextStyle(
                      fontSize: 12,
                      color: _kGreen,
                      fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
      );
    }

    // No tour plan
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:        _kRed.withOpacity(0.06),
        borderRadius: BorderRadius.circular(_kRadius),
        border:       Border.all(color: _kRed.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded,
              size: 18, color: _kRed),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No tour plan — claim may be rejected',
              style: tt.bodySmall?.copyWith(
                color: _kRed, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Error banner
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color:        _kRed.withOpacity(0.06),
          borderRadius: BorderRadius.circular(_kRadius),
          border:       Border.all(color: _kRed.withOpacity(0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 18, color: _kRed),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                    fontSize: 13, color: _kRed,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Submit sticky bar
// ─────────────────────────────────────────────────────────────────────────────

class _SubmitBar extends StatelessWidget {
  final bool         submitting;
  final VoidCallback onSubmit;

  const _SubmitBar({required this.submitting, required this.onSubmit});

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
        decoration: const BoxDecoration(
          color:  _kSurface,
          border: Border(top: BorderSide(color: _kBorder)),
        ),
        child: SizedBox(
          width:  double.infinity,
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _kBorder,
              elevation:   0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              textStyle: const TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700),
            ),
            onPressed: submitting ? null : onSubmit,
            child: submitting
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Submit for Approval'),
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Success bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SuccessSheet extends StatelessWidget {
  final VoidCallback onDone;
  const _SuccessSheet({required this.onDone});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, 24 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(
              color:        _kBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 28),

          // Icon
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color:  _kGreen.withOpacity(0.10),
              shape:  BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle_rounded,
                size: 40, color: _kGreen),
          ),
          const SizedBox(height: 20),

          Text(
            'Expense submitted!',
            style: tt.titleLarge?.copyWith(
                color: _kText, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            'Your manager will be notified.\nYou can track status in My Expenses.',
            style: tt.bodyMedium?.copyWith(
                color: _kSubText, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),

          SizedBox(
            width:  double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                textStyle: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700),
              ),
              onPressed: onDone,
              child: const Text('Back to Dashboard'),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section label
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String    label;
  final TextTheme tt;
  const _SectionHeader({required this.label, required this.tt});

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: tt.titleSmall?.copyWith(
            color: _kText, fontWeight: FontWeight.w700),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Internal exception used to carry HTTP status codes
// ─────────────────────────────────────────────────────────────────────────────

class _HttpException implements Exception {
  final String message;
  const _HttpException(this.message);
}
