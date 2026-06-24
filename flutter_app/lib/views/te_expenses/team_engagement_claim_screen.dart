// TeamEngagementClaimScreen — Manager+ only.
// Step 1: Pre-approval (date, purpose, members, estimated amount)
// Step 2: Poll for approval → show engagement code
// Step 3: Final claim (upload bill, confirm members, final amount)

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary    = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface    = Colors.white;
const Color _kBorder     = Color(0xFFE5E7EB);
const Color _kText       = Color(0xFF111827);
const Color _kSubText    = Color(0xFF6B7280);
const Color _kGreen      = Color(0xFF10B981);
const Color _kAmber      = Color(0xFFF59E0B);
const Color _kRed        = Color(0xFFEF4444);
const double _kRadius    = 12;

final _dateFmt  = DateFormat('d MMM yyyy');
final _moneyFmt = NumberFormat('#,##0.00', 'en_IN');

// ── Quarter helper ────────────────────────────────────────────────────────────

String _currentQuarter() {
  final now = DateTime.now();
  final q   = ((now.month - 1) ~/ 3) + 1;
  return '${now.year}-Q$q';
}

String _quarterLabel(String q) {
  // "2026-Q2" → "Q2 2026"
  final parts = q.split('-Q');
  if (parts.length == 2) return 'Q${parts[1]} ${parts[0]}';
  return q;
}

// ── Screen state enum ─────────────────────────────────────────────────────────

enum _ScreenPhase {
  loading,
  ineligible,
  quotaExhausted,
  preApprovalForm,
  preApprovalPending,
  preApprovalRejected,
  postApprovalForm,
  claimSubmitted,
}

// ── Photo model ───────────────────────────────────────────────────────────────

class _Photo {
  final Uint8List bytes;
  final String    fileName;
  _Photo(this.bytes, this.fileName);
}

// ── Screen ────────────────────────────────────────────────────────────────────

class TeamEngagementClaimScreen extends StatefulWidget {
  const TeamEngagementClaimScreen({super.key});

  @override
  State<TeamEngagementClaimScreen> createState() =>
      _TeamEngagementClaimScreenState();
}

class _TeamEngagementClaimScreenState
    extends State<TeamEngagementClaimScreen> {
  // ── Phase ─────────────────────────────────────────────────────────────────
  _ScreenPhase _phase    = _ScreenPhase.loading;
  final String _quarter  = _currentQuarter();
  int          _quotaUsed = 0;

  // ── Pre-approval form ─────────────────────────────────────────────────────
  final _formKey            = GlobalKey<FormState>();
  DateTime?                 _engagementDate;
  final _purposeCtrl        = TextEditingController();
  final _estimatedAmtCtrl   = TextEditingController();
  final GlobalKey<AnimatedListState> _membersListKey = GlobalKey();
  final List<TextEditingController>  _memberCtrlList = [];
  bool    _submittingPreApproval = false;
  String? _preApprovalError;

  // ── Pre-approval poll ─────────────────────────────────────────────────────
  String? _preApprovalId;
  String? _rejectionReason;
  Timer?  _pollTimer;

  // ── Post-approval form ────────────────────────────────────────────────────
  String? _engagementCode;
  double? _preApprovedAmount;
  _Photo? _billPhoto;
  bool    _membersOnBillConfirmed = false;
  final _finalAmtCtrl = TextEditingController();
  bool    _submittingClaim = false;
  String? _claimError;

  @override
  void initState() {
    super.initState();
    _addMemberRow(animate: false);
    _load();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _purposeCtrl.dispose();
    _estimatedAmtCtrl.dispose();
    _finalAmtCtrl.dispose();
    for (final c in _memberCtrlList) { c.dispose(); }
    super.dispose();
  }

  // ── Load quota + eligibility ───────────────────────────────────────────────

  Future<void> _load() async {
    setState(() => _phase = _ScreenPhase.loading);
    final res = await ApiService.getTeamEngagementQuota(_quarter);
    if (!mounted) return;
    if (res['success'] != true) {
      setState(() => _phase = _ScreenPhase.ineligible);
      return;
    }
    final data = res['data'] as Map<String, dynamic>;
    if (data['eligible'] != true) {
      setState(() => _phase = _ScreenPhase.ineligible);
      return;
    }
    _quotaUsed = (data['used'] as num).toInt();
    if (_quotaUsed >= 1) {
      setState(() => _phase = _ScreenPhase.quotaExhausted);
    } else {
      setState(() => _phase = _ScreenPhase.preApprovalForm);
    }
  }

  // ── Member list management ─────────────────────────────────────────────────

  void _addMemberRow({bool animate = true}) {
    if (_memberCtrlList.length >= 20) return;
    final ctrl = TextEditingController();
    _memberCtrlList.add(ctrl);
    if (animate) {
      _membersListKey.currentState?.insertItem(
        _memberCtrlList.length - 1,
        duration: const Duration(milliseconds: 250),
      );
    }
    setState(() {});
  }

  void _removeMemberRow(int index) {
    if (_memberCtrlList.length <= 1) return;
    _memberCtrlList[index].dispose();
    _memberCtrlList.removeAt(index);
    _membersListKey.currentState?.removeItem(
      index,
      (ctx, anim) => SizeTransition(
        sizeFactor: anim,
        child: _MemberRow(
          index:      index,
          controller: TextEditingController(),
          onRemove:   () {},
          canRemove:  false,
        ),
      ),
      duration: const Duration(milliseconds: 200),
    );
    setState(() {});
  }

  // ── Computed amount cap ────────────────────────────────────────────────────

  int    get _memberCount => _memberCtrlList.length;
  double get _amountCap   => _memberCount * 500.0;
  double get _enteredAmt  =>
      double.tryParse(_estimatedAmtCtrl.text.trim()) ?? 0.0;
  bool   get _overCap     => _enteredAmt > _amountCap;

  // ── Pre-approval submit ────────────────────────────────────────────────────

  Future<void> _submitPreApproval() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_engagementDate == null) {
      _showSnack('Please select the date of engagement');
      return;
    }
    final members = _memberCtrlList
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (members.isEmpty) {
      _showSnack('Add at least one team member');
      return;
    }
    if (_overCap) {
      _showSnack('Amount exceeds the cap of ₹${_moneyFmt.format(_amountCap)}');
      return;
    }

    setState(() { _submittingPreApproval = true; _preApprovalError = null; });

    final res = await ApiService.submitTeamEngagementPreApproval({
      'engagement_date':  DateFormat('yyyy-MM-dd').format(_engagementDate!),
      'purpose':          _purposeCtrl.text.trim(),
      'members':          members,
      'estimated_amount': _enteredAmt,
    });

    if (!mounted) return;
    setState(() => _submittingPreApproval = false);

    if (res['success'] == true) {
      _preApprovalId = res['data']['id']?.toString();
      setState(() => _phase = _ScreenPhase.preApprovalPending);
      _startPolling();
    } else {
      setState(() =>
          _preApprovalError = res['error']?.toString() ?? 'Submission failed');
    }
  }

  // ── Polling ────────────────────────────────────────────────────────────────

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _poll());
    _poll(); // immediate first check
  }

  Future<void> _poll() async {
    if (_preApprovalId == null || !mounted) return;
    final res = await ApiService.getTeamEngagementPreApproval(_preApprovalId!);
    if (!mounted) return;
    if (res['success'] != true) return;

    final data   = res['data'] as Map<String, dynamic>;
    final status = data['status']?.toString() ?? 'pending';

    if (status == 'approved') {
      _pollTimer?.cancel();
      _engagementCode    = data['engagement_code']?.toString();
      _preApprovedAmount =
          double.tryParse(data['estimated_amount']?.toString() ?? '');
      setState(() => _phase = _ScreenPhase.postApprovalForm);
    } else if (status == 'rejected') {
      _pollTimer?.cancel();
      _rejectionReason = data['rejection_reason']?.toString();
      setState(() => _phase = _ScreenPhase.preApprovalRejected);
    }
  }

  void _resubmit() {
    setState(() {
      _phase             = _ScreenPhase.preApprovalForm;
      _preApprovalId   = null;
      _rejectionReason = null;
      _preApprovalError  = null;
    });
  }

  // ── Bill photo ─────────────────────────────────────────────────────────────

  Future<void> _pickBill() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    setState(() => _billPhoto = _Photo(bytes, picked.name));
  }

  // ── Final claim submit ─────────────────────────────────────────────────────

  Future<void> _submitClaim() async {
    if (_billPhoto == null) { _showSnack('Please attach the original bill'); return; }
    if (!_membersOnBillConfirmed) {
      _showSnack('Please confirm all members are noted on the bill');
      return;
    }
    final fa = double.tryParse(_finalAmtCtrl.text.trim());
    if (fa == null || fa <= 0) { _showSnack('Enter a valid final amount'); return; }
    if (_preApprovedAmount != null && fa > _preApprovedAmount!) {
      _showSnack('Final amount exceeds pre-approved ₹${_moneyFmt.format(_preApprovedAmount!)}');
      return;
    }

    setState(() { _submittingClaim = true; _claimError = null; });

    // Upload bill first
    final uploadRes = await ApiService.uploadTeFile(
        _billPhoto!.bytes, _billPhoto!.fileName);
    if (!mounted) return;
    if (uploadRes['success'] != true) {
      setState(() {
        _claimError     = uploadRes['error']?.toString() ?? 'Upload failed';
        _submittingClaim = false;
      });
      return;
    }

    final billUrl = uploadRes['url']?.toString() ?? '';
    final submitRes = await ApiService.submitTeamEngagementClaim({
      'engagement_code':           _engagementCode,
      'bill_url':                  billUrl,
      'members_on_bill_confirmed': true,
      'final_amount':              fa,
    });
    if (!mounted) return;

    setState(() => _submittingClaim = false);
    if (submitRes['success'] == true) {
      setState(() => _phase = _ScreenPhase.claimSubmitted);
    } else {
      setState(() =>
          _claimError = submitRes['error']?.toString() ?? 'Submission failed');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        title: const Text('Team Engagement Claim',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: _kText),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    return switch (_phase) {
      _ScreenPhase.loading          => const Center(child: CircularProgressIndicator()),
      _ScreenPhase.ineligible       => const _IneligibleState(),
      _ScreenPhase.quotaExhausted   => _QuotaExhaustedState(quarter: _quarter),
      _ScreenPhase.preApprovalForm  => _buildPreApprovalForm(),
      _ScreenPhase.preApprovalPending => _PendingApprovalState(
          quarter:  _quarter,
          onRefresh: _poll,
        ),
      _ScreenPhase.preApprovalRejected => _RejectedState(
          reason:    _rejectionReason,
          onResubmit: _resubmit,
        ),
      _ScreenPhase.postApprovalForm => _buildPostApprovalForm(),
      _ScreenPhase.claimSubmitted   => _ClaimSubmittedState(
          onDone: () => Navigator.of(context).pop(),
        ),
    };
  }

  // ── Pre-approval form ──────────────────────────────────────────────────────

  Widget _buildPreApprovalForm() {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Quota card
            _QuotaCard(quarter: _quarter, used: _quotaUsed, limit: 1),
            const SizedBox(height: 16),

            // Date
            const _SectionLabel('Date of Engagement'),
            _DateTile(
              date:     _engagementDate,
              onSelect: (d) => setState(() => _engagementDate = d),
            ),
            const SizedBox(height: 16),

            // Purpose
            const _SectionLabel('Purpose'),
            TextFormField(
              controller: _purposeCtrl,
              minLines: 2,
              maxLines: 4,
              decoration: _inputDec(
                  'e.g. Quarterly review lunch during Bangalore outstation'),
              validator: (v) {
                if (v == null || v.trim().length < 10) {
                  return 'Purpose must be at least 10 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Members
            const _SectionLabel('Team Members Present'),
            _buildMemberList(),
            const SizedBox(height: 8),
            if (_memberCtrlList.length < 20)
              TextButton.icon(
                onPressed: () => _addMemberRow(),
                icon:  const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Member'),
                style: TextButton.styleFrom(
                    foregroundColor: _kPrimary,
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.zero),
              ),
            const SizedBox(height: 16),

            // Estimated amount
            const _SectionLabel('Estimated Amount (₹)'),
            TextFormField(
              controller: _estimatedAmtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))
              ],
              decoration: _inputDec('0.00'),
              onChanged: (_) => setState(() {}),
              validator: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                if (n == null || n <= 0) return 'Enter a valid amount';
                return null;
              },
            ),
            const SizedBox(height: 4),
            Row(children: [
              Text(
                'Max: ₹${_moneyFmt.format(_amountCap)}  '
                '($_memberCount member${_memberCount == 1 ? '' : 's'} × ₹500)',
                style: TextStyle(
                    fontSize: 12,
                    color: _overCap ? _kRed : _kSubText),
              ),
            ]),
            const SizedBox(height: 8),

            if (_preApprovalError != null)
              _ErrorBanner(message: _preApprovalError!),
            const SizedBox(height: 16),

            ElevatedButton(
              onPressed: _submittingPreApproval ? null : _submitPreApproval,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                minimumSize:     const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: _submittingPreApproval
                  ? const SizedBox(
                      height: 18, width: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Submit Pre-Approval Request',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15)),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberList() {
    return Container(
      decoration: BoxDecoration(
        color:        _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border:       Border.all(color: _kBorder),
      ),
      child: AnimatedList(
        key:      _membersListKey,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        initialItemCount: _memberCtrlList.length,
        itemBuilder: (ctx, index, animation) => SizeTransition(
          sizeFactor: animation,
          child: _MemberRow(
            index:      index,
            controller: _memberCtrlList[index],
            onRemove:   () => _removeMemberRow(index),
            canRemove:  _memberCtrlList.length > 1,
          ),
        ),
      ),
    );
  }

  // ── Post-approval form ─────────────────────────────────────────────────────

  Widget _buildPostApprovalForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Approval banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color:        _kGreen.withOpacity(0.09),
              borderRadius: BorderRadius.circular(_kRadius),
              border:       Border.all(color: _kGreen.withOpacity(0.35)),
            ),
            child: Row(children: [
              const Icon(Icons.check_circle_rounded,
                  color: _kGreen, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Pre-approved!',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _kGreen,
                            fontSize: 14)),
                    if (_engagementCode != null)
                      Text('Code: $_engagementCode',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _kGreen)),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),

          // Bill upload
          const _SectionLabel('Original Bill (required)'),
          if (_billPhoto == null)
            GestureDetector(
              onTap: _pickBill,
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  color:        _kSurface,
                  borderRadius: BorderRadius.circular(_kRadius),
                  border: Border.all(
                      color: _kPrimary.withOpacity(0.35),
                      style: BorderStyle.solid),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.upload_file_rounded, color: _kPrimary),
                    SizedBox(width: 8),
                    Text('Tap to attach bill',
                        style: TextStyle(
                            color: _kPrimary,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color:        _kSurface,
                borderRadius: BorderRadius.circular(_kRadius),
                border:       Border.all(color: _kGreen.withOpacity(0.4)),
              ),
              child: Row(children: [
                const Icon(Icons.receipt_long_rounded,
                    color: _kGreen, size: 22),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(_billPhoto!.fileName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13,
                            color: _kText,
                            fontWeight: FontWeight.w500))),
                IconButton(
                  icon: const Icon(Icons.close_rounded,
                      size: 18, color: _kSubText),
                  onPressed: () => setState(() => _billPhoto = null),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ]),
            ),
          const SizedBox(height: 16),

          // Members on bill checkbox
          Container(
            decoration: BoxDecoration(
              color:        _kSurface,
              borderRadius: BorderRadius.circular(_kRadius),
              border:       Border.all(color: _kBorder),
            ),
            child: CheckboxListTile(
              value:    _membersOnBillConfirmed,
              onChanged: (v) =>
                  setState(() => _membersOnBillConfirmed = v ?? false),
              title: const Text('All members are noted on the bill',
                  style: TextStyle(fontSize: 14, color: _kText)),
              subtitle: const Text(
                  'The submitted bill must list all team members present.',
                  style: TextStyle(fontSize: 12, color: _kSubText)),
              activeColor:   _kPrimary,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_kRadius)),
            ),
          ),
          const SizedBox(height: 16),

          // Final amount
          const _SectionLabel('Final Amount (₹)'),
          TextField(
            controller: _finalAmtCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))
            ],
            decoration: _inputDec('0.00'),
            onChanged: (_) => setState(() {}),
          ),
          if (_preApprovedAmount != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Pre-approved: ₹${_moneyFmt.format(_preApprovedAmount!)}  '
                '(final must not exceed this)',
                style: const TextStyle(fontSize: 12, color: _kSubText),
              ),
            ),

          const SizedBox(height: 8),
          if (_claimError != null) _ErrorBanner(message: _claimError!),
          const SizedBox(height: 16),

          ElevatedButton(
            onPressed: _submittingClaim ? null : _submitClaim,
            style: ElevatedButton.styleFrom(
              backgroundColor: _kGreen,
              foregroundColor: Colors.white,
              minimumSize:     const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: _submittingClaim
                ? const SizedBox(
                    height: 18, width: 18,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Text('Submit Claim',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Input decoration helper ────────────────────────────────────────────────────

InputDecoration _inputDec(String hint) => InputDecoration(
      hintText:        hint,
      hintStyle:       const TextStyle(color: _kSubText, fontSize: 13),
      filled:          true,
      fillColor:       _kSurface,
      contentPadding:  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border:          OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder)),
      enabledBorder:   OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kBorder)),
      focusedBorder:   OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kPrimary, width: 1.5)),
      errorBorder:     OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kRed)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:   const BorderSide(color: _kRed, width: 1.5)),
    );

// ── Quota card ────────────────────────────────────────────────────────────────

class _QuotaCard extends StatelessWidget {
  final String quarter;
  final int    used;
  final int    limit;
  const _QuotaCard({
    required this.quarter,
    required this.used,
    required this.limit,
  });

  @override
  Widget build(BuildContext context) {
    final available = used < limit;
    final color     = available ? _kGreen : _kRed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(_kRadius),
        border:       Border.all(color: color.withOpacity(0.30)),
      ),
      child: Row(children: [
        Icon(available
                ? Icons.event_available_rounded
                : Icons.event_busy_rounded,
            color: color, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quarterly quota — ${_quarterLabel(quarter)}',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color),
              ),
              const SizedBox(height: 2),
              Text(
                '$used of $limit used',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _kText),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _kText)),
      );
}

// ── Date tile ─────────────────────────────────────────────────────────────────

class _DateTile extends StatelessWidget {
  final DateTime?                   date;
  final void Function(DateTime)     onSelect;
  const _DateTile({required this.date, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context:   context,
          initialDate: date ?? DateTime.now(),
          firstDate:   DateTime(2024),
          lastDate:    DateTime.now(),
        );
        if (picked != null) onSelect(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color:        _kSurface,
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: _kBorder),
        ),
        child: Row(children: [
          const Icon(Icons.calendar_today_rounded,
              size: 16, color: _kPrimary),
          const SizedBox(width: 10),
          Text(
            date != null ? _dateFmt.format(date!) : 'Select date',
            style: TextStyle(
                fontSize: 14,
                color: date != null ? _kText : _kSubText),
          ),
        ]),
      ),
    );
  }
}

// ── Member row ────────────────────────────────────────────────────────────────

class _MemberRow extends StatelessWidget {
  final int                   index;
  final TextEditingController controller;
  final VoidCallback          onRemove;
  final bool                  canRemove;
  const _MemberRow({
    required this.index,
    required this.controller,
    required this.onRemove,
    required this.canRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (index > 0)
          const Divider(height: 1, color: _kBorder),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            Expanded(
              child: TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  hintText:       'Member ${index + 1} name',
                  hintStyle:      const TextStyle(
                      color: _kSubText, fontSize: 13),
                  border:         InputBorder.none,
                  isDense:        true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter member name';
                  return null;
                },
              ),
            ),
            if (canRemove)
              GestureDetector(
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded,
                      size: 18, color: _kSubText),
                ),
              ),
          ]),
        ),
      ],
    );
  }
}

// ── Error banner ──────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color:        _kRed.withOpacity(0.07),
          borderRadius: BorderRadius.circular(8),
          border:       Border.all(color: _kRed.withOpacity(0.30)),
        ),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded, size: 16, color: _kRed),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(fontSize: 12, color: _kRed)),
          ),
        ]),
      );
}

// ── Full-screen states ────────────────────────────────────────────────────────

class _IneligibleState extends StatelessWidget {
  const _IneligibleState();

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: _kAmber.withOpacity(0.10),
                    shape: BoxShape.circle),
                child: const Icon(Icons.lock_person_rounded,
                    size: 42, color: _kAmber),
              ),
              const SizedBox(height: 20),
              const Text('Not Eligible',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _kText)),
              const SizedBox(height: 10),
              const Text(
                'Team engagement claims require Manager designation or above.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _kSubText, fontSize: 14),
              ),
            ],
          ),
        ),
      );
}

class _QuotaExhaustedState extends StatelessWidget {
  final String quarter;
  const _QuotaExhaustedState({required this.quarter});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: _kRed.withOpacity(0.09),
                    shape: BoxShape.circle),
                child: const Icon(Icons.do_not_disturb_on_rounded,
                    size: 42, color: _kRed),
              ),
              const SizedBox(height: 20),
              const Text('Quota Exhausted',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _kText)),
              const SizedBox(height: 10),
              Text(
                'Your quota of 1 team engagement claim for '
                '${_quarterLabel(quarter)} has been used.\n'
                'No further claims are permitted this quarter.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _kSubText, fontSize: 14),
              ),
            ],
          ),
        ),
      );
}

class _PendingApprovalState extends StatelessWidget {
  final String       quarter;
  final VoidCallback onRefresh;
  const _PendingApprovalState({
    required this.quarter,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 56, height: 56,
                child: CircularProgressIndicator(
                    color: _kAmber, strokeWidth: 3),
              ),
              const SizedBox(height: 24),
              const Text('Awaiting Approval',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _kText)),
              const SizedBox(height: 10),
              const Text(
                'Your pre-approval request has been sent to '
                'Head PS & COO. Checking for updates every 30 seconds.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _kSubText, fontSize: 14),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon:  const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Check Now'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: _kPrimary),
              ),
            ],
          ),
        ),
      );
}

class _RejectedState extends StatelessWidget {
  final String?      reason;
  final VoidCallback onResubmit;
  const _RejectedState({this.reason, required this.onResubmit});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                    color: _kRed.withOpacity(0.09),
                    shape: BoxShape.circle),
                child: const Icon(Icons.cancel_rounded,
                    size: 42, color: _kRed),
              ),
              const SizedBox(height: 20),
              const Text('Pre-Approval Rejected',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: _kText)),
              if (reason != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color:        _kRed.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _kRed.withOpacity(0.25)),
                  ),
                  child: Text(reason!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: _kRed, fontSize: 13)),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onResubmit,
                icon:  const Icon(Icons.edit_rounded, size: 18),
                label: const Text('Edit & Resubmit',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: _kPrimary,
                    foregroundColor: Colors.white,
                    minimumSize:     const Size(200, 48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
              ),
            ],
          ),
        ),
      );
}

class _ClaimSubmittedState extends StatelessWidget {
  final VoidCallback onDone;
  const _ClaimSubmittedState({required this.onDone});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    color: _kGreen.withOpacity(0.12),
                    shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded,
                    size: 44, color: _kGreen),
              ),
              const SizedBox(height: 20),
              const Text('Claim Submitted!',
                  style: TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              const Text(
                'Your team engagement claim has been submitted. '
                'The T&E team will process it shortly.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _kSubText, fontSize: 14),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: onDone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  minimumSize:     const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Back to Dashboard',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      );
}
