import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/dcr_model.dart';
import '../../url_api.dart';
import 'dcr_expense_review_sheet.dart';
import 'dcr_expenses_page.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kDarkBlue = Color(0xFF1E3A8A);
const _kMidBlue = Color(0xFF1E6FB9);

/// New Visit Details page — shown when a DCR card is tapped.
class DcrVisitDetailsPage extends StatefulWidget {
  final DcrSubmission dcr;
  final int roleId;
  const DcrVisitDetailsPage(
      {super.key, required this.dcr, required this.roleId});

  @override
  State<DcrVisitDetailsPage> createState() => _DcrVisitDetailsPageState();
}

class _DcrVisitDetailsPageState extends State<DcrVisitDetailsPage> {
  late DcrSubmission _dcr;
  bool _isActing = false;
  bool _isLoading = true;
  String? _error;

  final TextEditingController _remarksCtrl = TextEditingController();

  bool get _isManagerLevel => [1, 6, 18, 19].contains(widget.roleId);
  bool get _isCaLevel => widget.roleId == 1 || widget.roleId == 2;

  /// Buttons are enabled only when the current user's level is still pending.
  /// Manager sees active buttons while managerStatus == pending.
  /// CA sees active buttons while caStatus == pending.
  bool get _canAct {
    if (_isCaLevel) return _dcr.caStatus == DcrStatus.pending;
    if (_isManagerLevel) return _dcr.managerStatus == DcrStatus.pending;
    return _dcr.status == DcrStatus.pending;
  }

  @override
  void initState() {
    super.initState();
    _dcr = widget.dcr;
    // Fetch full DCR details with all visit fields
    _loadFullDcrDetails();
  }

  Future<void> _loadFullDcrDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final res = await ApiService.get(
        UrlApi.dcrApproval(_dcr.id),
        auth: true,
      );

      if (!mounted) return;

      if (res['success'] == true && res['data'] != null) {
        final fullDcr =
            DcrSubmission.fromJson(res['data'] as Map<String, dynamic>);
        setState(() {
          _dcr = fullDcr;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Failed to load DCR details';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Error loading DCR details: $e';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    final ids = _dcr.groupedIds.isNotEmpty ? _dcr.groupedIds : [_dcr.id];
    setState(() => _isActing = true);

    bool allSuccess = true;
    String? lastError;

    for (final targetId in ids) {
      final Map<String, dynamic> res;
      if (_isCaLevel) {
        res = await ApiService.dcrCaApprove(targetId);
      } else if (_isManagerLevel) {
        res = await ApiService.dcrManagerApprove(targetId);
      } else {
        res = await ApiService.put(UrlApi.dcrApprove(targetId), {});
      }
      if (res['success'] != true) {
        allSuccess = false;
        lastError = res['error']?.toString();
      }
    }

    if (!mounted) return;
    setState(() => _isActing = false);

    if (allSuccess) {
      setState(() {
        _dcr = _isCaLevel
            ? _dcr.copyWith(caStatus: DcrStatus.approved)
            : _dcr.copyWith(managerStatus: DcrStatus.approved);
      });
      if (mounted) context.pop<DcrSubmission>(_dcr);
    } else {
      _showError(lastError ?? 'Failed to approve');
    }
  }

  Future<void> _reject() async {
    final remarks = _remarksCtrl.text.trim();
    if (remarks.isEmpty) {
      _showError('Rejection remarks required.');
      return;
    }
    final ids = _dcr.groupedIds.isNotEmpty ? _dcr.groupedIds : [_dcr.id];
    setState(() => _isActing = true);

    bool allSuccess = true;
    String? lastError;

    for (final targetId in ids) {
      final Map<String, dynamic> res;
      if (_isCaLevel) {
        res = await ApiService.dcrCaReject(targetId, remarks);
      } else if (_isManagerLevel) {
        res = await ApiService.dcrManagerReject(targetId, remarks);
      } else {
        res = await ApiService.put(
            UrlApi.dcrReject(targetId), {'remarks': remarks});
      }
      if (res['success'] != true) {
        allSuccess = false;
        lastError = res['error']?.toString();
      }
    }

    if (!mounted) return;
    setState(() => _isActing = false);

    if (allSuccess) {
      _remarksCtrl.clear();
      setState(() {
        _dcr = _isCaLevel
            ? _dcr.copyWith(caStatus: DcrStatus.rejected)
            : _dcr.copyWith(managerStatus: DcrStatus.rejected);
      });
      if (mounted) context.pop<DcrSubmission>(_dcr);
    } else {
      _showError(lastError ?? 'Failed to reject');
    }
  }

  Future<void> _confirmThenApprove() async {
    final ok = await ConfirmationDialogWidget.show(
      context: context,
      action: 'Accept',
    );
    if (ok == true) _approve();
  }

  Future<void> _confirmThenReject() async {
    final ok = await ConfirmationDialogWidget.show(
      context: context,
      action: 'Reject',
    );
    if (ok == true) _showRejectSheet();
  }

  void _showRejectSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RejectSheet(
        ctrl: _remarksCtrl,
        isActing: _isActing,
        onCancel: () => Navigator.pop(context),
        onSubmit: () {
          Navigator.pop(context);
          _reject();
        },
      ),
    );
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWeb = width >= 900;
    final maxW = isWeb ? 860.0 : double.infinity;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: Column(
        children: [
          // ── Blue gradient app bar ─────────────────────────────────────
          _AppBar(
              title: 'Visit Details',
              agentName: _dcr.agentName,
              onBack: () => context.pop<DcrSubmission>(_dcr)),

          // ── Scrollable body ───────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? const Center(child: CupertinoActivityIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_error!,
                                style:
                                    const TextStyle(color: AppColors.danger)),
                            const SizedBox(height: 16),
                            CupertinoButton(
                              onPressed: _loadFullDcrDetails,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          isWeb ? 32 : 16,
                          16,
                          isWeb ? 32 : 16,
                          120,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxW),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StatusCardWidget(dcr: _dcr),
                                const SizedBox(height: 14),

                                // 2. Travel Summary (New)
                                if (_dcr.travelMode != null ||
                                    (_dcr.kmTravelled ?? 0) > 0) ...[
                                  TravelInfoCardWidget(dcr: _dcr),
                                  const SizedBox(height: 14),
                                ],

                                // 3. Action buttons
                                ActionButtonsWidget(
                                  isActing: _isActing,
                                  canAct: _canAct,
                                  onAccept: _confirmThenApprove,
                                  onReject: _confirmThenReject,
                                  onExpenses: () {
                                    final tpId = _dcr.tourPlanId;
                                    if (tpId == null) {
                                      _showError(
                                          'No tour plan linked to this DCR.');
                                      return;
                                    }
                                    showDcrExpenseReviewSheet(
                                      context,
                                      tourPlanId: tpId,
                                      agentId: _dcr.agentId,
                                      planName:
                                          _dcr.tourPlanName ?? 'Tour Plan',
                                      agentName: _dcr.agentName,
                                    );
                                  },
                                ),
                                const SizedBox(height: 14),

                                // 3. Visit details card(s) - NOW WITH COMPLETE DETAILS
                                if (_dcr.visits.isNotEmpty)
                                  ..._dcr.visits.asMap().entries.map(
                                        (e) => Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 12),
                                          child: VisitDetailsCardWidget(
                                            visit: e.value,
                                            index: e.key + 1,
                                          ),
                                        ),
                                      )
                                else
                                  VisitDetailsCardWidget(
                                    facilityName: _dcr.tourPlanName,
                                    city: _dcr.tourPlanCity,
                                    visitDate: _dcr.visitDate,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ── _AppBar ───────────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final String title;
  final String agentName;
  final VoidCallback onBack;
  const _AppBar(
      {required this.title, required this.agentName, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(8, top + 6, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_kDarkBlue, _kMidBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          // Back button
          CupertinoButton(
            padding: EdgeInsets.zero,
            minSize: 40,
            onPressed: onBack,
            child: const Icon(
              CupertinoIcons.chevron_left,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  agentName,
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── StatusCardWidget ──────────────────────────────────────────────────────────

class StatusCardWidget extends StatelessWidget {
  final DcrSubmission dcr;
  const StatusCardWidget({super.key, required this.dcr});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Row(
        children: [
          Expanded(
              child:
                  _StatusItem(label: 'MGR Status', status: dcr.managerStatus)),
          Container(width: 0.5, height: 40, color: AppColors.separator),
          Expanded(
              child: _StatusItem(label: 'CA Status', status: dcr.caStatus)),
        ],
      ),
    );
  }
}

class _StatusItem extends StatelessWidget {
  final String label;
  final DcrStatus status;
  const _StatusItem({required this.label, required this.status});

  Color get _statusColor {
    switch (status) {
      case DcrStatus.approved:
        return const Color(0xFF16A34A);
      case DcrStatus.rejected:
        return const Color(0xFFDC2626);
      case DcrStatus.pending:
        return const Color(0xFFEA580C);
    }
  }

  String get _statusLabel {
    switch (status) {
      case DcrStatus.approved:
        return 'Approved';
      case DcrStatus.rejected:
        return 'Rejected';
      case DcrStatus.pending:
        return 'Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textTertiary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _statusLabel,
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _statusColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── TravelInfoCardWidget ──────────────────────────────────────────────────────

class TravelInfoCardWidget extends StatelessWidget {
  final DcrSubmission dcr;
  const TravelInfoCardWidget({super.key, required this.dcr});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _kMidBlue.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(CupertinoIcons.car_fill,
                      size: 14, color: _kMidBlue),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Daily Travel Info',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _TravelDetail(
                    label: 'Mode', value: dcr.travelMode?.toUpperCase() ?? '-'),
                _TravelDetail(
                    label: 'Distance',
                    value: dcr.kmTravelled != null
                        ? '${dcr.kmTravelled} KM'
                        : '-'),
                _TravelDetail(label: 'Total Visits', value: '${dcr.totalVisits}'),
              ],
            ),
            if (dcr.travelRemarks != null && dcr.travelRemarks!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(height: 0.5, color: AppColors.separator),
              const SizedBox(height: 12),
              Text(
                'Remarks: ${dcr.travelRemarks}',
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TravelDetail extends StatelessWidget {
  final String label;
  final String value;
  const _TravelDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── ActionButtonsWidget ───────────────────────────────────────────────────────

class ActionButtonsWidget extends StatelessWidget {
  final bool isActing;
  final bool canAct;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onExpenses;

  const ActionButtonsWidget({
    super.key,
    required this.isActing,
    required this.canAct,
    required this.onAccept,
    required this.onReject,
    required this.onExpenses,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = canAct;
    final isTabletOrWeb = MediaQuery.of(context).size.width >= 600;

    final btnHeight = isTabletOrWeb ? 52.0 : 48.0;
    final spacing = isTabletOrWeb ? 12.0 : 10.0;

    return Row(
      children: [
        Expanded(
          child: _ActionBtn(
            label: 'Accept',
            icon: CupertinoIcons.checkmark_circle_fill,
            color: const Color(0xFF16A34A),
            bgColor: const Color(0xFF16A34A),
            filled: true,
            enabled: isPending && !isActing,
            loading: isActing && isPending,
            height: btnHeight,
            onTap: onAccept,
          ),
        ),
        SizedBox(width: spacing),
        Expanded(
          child: _ActionBtn(
            label: 'Reject',
            icon: CupertinoIcons.xmark_circle_fill,
            color: const Color(0xFFDC2626),
            bgColor: const Color(0xFFDC2626),
            filled: true,
            enabled: isPending && !isActing,
            height: btnHeight,
            onTap: onReject,
          ),
        ),
        SizedBox(width: spacing),
        Expanded(
          child: _ActionBtn(
            label: 'Expenses',
            icon: CupertinoIcons.money_dollar_circle_fill,
            color: _kMidBlue,
            bgColor: _kMidBlue,
            filled: false,
            enabled: !isActing,
            height: btnHeight,
            onTap: onExpenses,
          ),
        ),
      ],
    );
  }
}

class _ActionBtn extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final bool filled;
  final bool enabled;
  final bool loading;
  final double height;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.filled,
    required this.enabled,
    required this.height,
    required this.onTap,
    this.loading = false,
  });

  @override
  State<_ActionBtn> createState() => _ActionBtnState();
}

class _ActionBtnState extends State<_ActionBtn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 90));
    _scale = Tween<double>(begin: 1.0, end: 0.95)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => _ctrl.forward() : null,
      onTapUp: widget.enabled
          ? (_) {
              _ctrl.reverse();
              widget.onTap();
            }
          : null,
      onTapCancel: widget.enabled ? () => _ctrl.reverse() : null,
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: widget.enabled ? 1.0 : 0.45,
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: widget.filled
                  ? widget.bgColor
                  : widget.bgColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
              boxShadow: widget.filled && widget.enabled
                  ? [
                      BoxShadow(
                        color: widget.bgColor.withOpacity(0.30),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
              border: widget.filled
                  ? null
                  : Border.all(
                      color: widget.bgColor.withOpacity(0.35), width: 1),
            ),
            child: Center(
              child: widget.loading
                  ? const CupertinoActivityIndicator(
                      color: CupertinoColors.white)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.icon,
                          size: 18,
                          color: widget.filled ? Colors.white : widget.color,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          widget.label,
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: widget.filled ? Colors.white : widget.color,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── VisitDetailsCardWidget ────────────────────────────────────────────────────

class VisitDetailsCardWidget extends StatelessWidget {
  final DcrVisit? visit;
  final int? index;
  final String? facilityName;
  final String? city;
  final DateTime? visitDate;

  const VisitDetailsCardWidget({
    super.key,
    this.visit,
    this.index,
    this.facilityName,
    this.city,
    this.visitDate,
  });

  static final _dateFmt = DateFormat('d MMM yyyy');

  String get _name => visit?.facilityName ?? facilityName ?? 'Blood Centre';

  String get _type {
    if (visit == null) return 'Collection';
    switch (visit!.visitType) {
      case 'blood_bank':
        return 'Blood Bank';
      case 'hospital':
        return 'Hospital';
      default:
        return 'Collection';
    }
  }

  IconData get _icon {
    if (visit == null) return CupertinoIcons.drop_fill;
    switch (visit!.visitType) {
      case 'blood_bank':
        return CupertinoIcons.drop_fill;
      case 'hospital':
        return CupertinoIcons.heart_fill;
      default:
        return CupertinoIcons.building_2_fill;
    }
  }

  Color get _iconColor {
    if (visit == null) return const Color(0xFFDC2626);
    switch (visit!.visitType) {
      case 'blood_bank':
        return const Color(0xFFDC2626);
      case 'hospital':
        return _kMidBlue;
      default:
        return AppColors.appleGray;
    }
  }

  bool get _hasCollectionData =>
      visit != null &&
      ((visit!.wholeBloodUnits ?? 0) > 0 ||
          (visit!.plateletsUnits ?? 0) > 0 ||
          (visit!.plasmaUnits ?? 0) > 0 ||
          (visit!.packedRbcUnits ?? 0) > 0 ||
          (visit!.quantityCollected ?? 0) > 0);

  bool get _hasSourcingData =>
      visit != null &&
      ((visit!.numberOfLitres ?? 0) > 0 ||
          (visit!.contactPerson ?? '').isNotEmpty);

  @override
  Widget build(BuildContext context) {
    final date = visit?.visitDate ?? visitDate;
    final notes = visit?.notes;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header row ────────────────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _iconColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_icon, size: 20, color: _iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name,
                      style: const TextStyle(
                        fontFamily: '.SF Pro Display',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (city != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        city!,
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (index != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _kDarkBlue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$index',
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _kDarkBlue,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),
          Container(height: 0.5, color: AppColors.separator),
          const SizedBox(height: 12),

          // ── Basic details ─────────────────────────────────────────────────
          _DetailRow(label: 'Type', value: _type),
          if (date != null) ...[
            const SizedBox(height: 8),
            _DetailRow(
              label: 'Date',
              value: _dateFmt.format(date),
            ),
          ],
          if (visit?.visitTime != null) ...[
            const SizedBox(height: 8),
            _DetailRow(label: 'Visit Time', value: visit!.visitTime!),
          ],
          if (visit?.collectionTime != null) ...[
            const SizedBox(height: 8),
            _DetailRow(label: 'Collection Time', value: visit!.collectionTime!),
          ],
          if ((visit?.quantityCollected ?? 0) > 0) ...[
            const SizedBox(height: 8),
            _DetailRow(
                label: 'Qty Collected', value: '${visit!.quantityCollected}'),
          ],
          if ((visit?.remainingQuantity ?? 0) > 0) ...[
            const SizedBox(height: 8),
            _DetailRow(
                label: 'Remaining Qty', value: '${visit!.remainingQuantity}'),
          ],

          // ── Collection details ─────────────────────────────────────────────
          const SizedBox(height: 12),
          Container(height: 0.5, color: AppColors.separator),
          const SizedBox(height: 12),
          _SectionLabel(label: 'Collection Details'),
          const SizedBox(height: 10),
          _DetailRow(
              label: 'Whole Blood Units',
              value: '${visit?.wholeBloodUnits ?? 0}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Platelets Units', value: '${visit?.plateletsUnits ?? 0}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Plasma Units', value: '${visit?.plasmaUnits ?? 0}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Packed RBC Units',
              value: '${visit?.packedRbcUnits ?? 0}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Total Units',
              value: '${visit?.totalUnits ?? 0}',
              isBold: true),

          // ── Pricing details ───────────────────────────────────────────────
          const SizedBox(height: 12),
          Container(height: 0.5, color: AppColors.separator),
          const SizedBox(height: 12),
          _SectionLabel(label: 'Pricing & Invoicing'),
          const SizedBox(height: 10),
          _DetailRow(
              label: 'Price/Unit',
              value: '₹${(visit?.invoicePricePerUnit ?? 0).toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'GST %',
              value: '${(visit?.gstPercent ?? 0).toStringAsFixed(2)}%'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Part-A Invoice',
              value: '₹${(visit?.partAInvoicePrice ?? 0).toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Part-B Invoice',
              value: '₹${(visit?.partBInvoicePrice ?? 0).toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Part-C Invoice',
              value: '₹${(visit?.partCInvoicePrice ?? 0).toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'GST Included', value: visit?.includeGst == true ? 'Yes' : 'No'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Total Invoice',
              value: '₹${(visit?.totalInvoicePrice ?? 0).toStringAsFixed(2)}',
              isBold: true),

          // ── Transport & Logistics ──────────────────────────────────────────
          const SizedBox(height: 12),
          Container(height: 0.5, color: AppColors.separator),
          const SizedBox(height: 12),
          _SectionLabel(label: 'Transport & Logistics'),
          const SizedBox(height: 10),
          _DetailRow(
              label: 'Transport Mode',
              value: visit?.transportMode ?? 'NA'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Courier Name',
              value: visit?.courierName ?? 'NA'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Boxes Count',
              value: '${visit?.boxesCount ?? 0}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Warehouse',
              value: visit?.warehouseName ?? 'NA'),

          // ── Donor Activity ───────────────────────────────────────────────
          const SizedBox(height: 12),
          Container(height: 0.5, color: AppColors.separator),
          const SizedBox(height: 12),
          _SectionLabel(label: 'Donor Activity'),
          const SizedBox(height: 10),
          _DetailRow(
              label: 'New Donors',
              value: '${visit?.newDonorsRegistered ?? 0}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Repeat Donors',
              value: '${visit?.repeatDonors ?? 0}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Donor Followups',
              value: '${visit?.donorFollowups ?? 0}'),

          // ── Sourcing Details ──────────────────────────────────────────────
          const SizedBox(height: 12),
          Container(height: 0.5, color: AppColors.separator),
          const SizedBox(height: 12),
          _SectionLabel(label: 'Sourcing Details'),
          const SizedBox(height: 10),
          _DetailRow(
              label: 'Contact Person',
              value: visit?.contactPersonSourcing ?? 'NA'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Contact Phone',
              value: visit?.contactPhoneSourcing ?? 'NA'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Litres Collected',
              value: '${(visit?.numberOfLitres ?? 0).toStringAsFixed(2)} L'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Plasma Price',
              value: '₹${(visit?.plasmaPrice ?? 0).toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Sourcing GST %',
              value: '${(visit?.sourcingGstPercent ?? 0).toStringAsFixed(2)}%'),
          const SizedBox(height: 8),
          _DetailRow(
              label: 'Total Plasma Value',
              value: '₹${(visit?.totalPlasmaValue ?? 0).toStringAsFixed(2)}',
              isBold: true),

          // ── Remarks ───────────────────────────────────────────────────────
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(height: 0.5, color: AppColors.separator),
            const SizedBox(height: 12),
            _SectionLabel(label: 'Remarks'),
            const SizedBox(height: 8),
            Text(
              notes,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 13,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
          ],


          // ── GPS location (if available) ───────────────────────────────────
          if (visit != null &&
              (visit!.gpsLat != null || visit!.gpsLng != null)) ...[
            const SizedBox(height: 12),
            Container(height: 0.5, color: AppColors.separator),
            const SizedBox(height: 12),
            if (visit!.gpsLat != null)
              _DetailRow(
                  label: 'GPS Latitude',
                  value: '${visit!.gpsLat?.toStringAsFixed(6)}'),
            if (visit!.gpsLng != null) ...[
              const SizedBox(height: 8),
              _DetailRow(
                  label: 'GPS Longitude',
                  value: '${visit!.gpsLng?.toStringAsFixed(6)}'),
            ],
          ],

          // ── Remarks/Notes (always at the end) ─────────────────────────────
          if (notes != null && notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(height: 0.5, color: AppColors.separator),
            const SizedBox(height: 12),
            _DetailRow(label: 'Remarks', value: notes),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  const _DetailRow(
      {required this.label, required this.value, this.isBold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 13,
              color: AppColors.textTertiary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 13,
              color: AppColors.textPrimary,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

// ── _SectionLabel — section header for grouped details ────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontFamily: '.SF Pro Display',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: _kDarkBlue,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ── _Card — shared card shell ─────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: child,
    );
  }
}

// ── _RejectSheet ──────────────────────────────────────────────────────────────

class _RejectSheet extends StatelessWidget {
  final TextEditingController ctrl;
  final bool isActing;
  final VoidCallback onCancel;
  final VoidCallback onSubmit;

  const _RejectSheet({
    required this.ctrl,
    required this.isActing,
    required this.onCancel,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 28,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.separator,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Rejection Remarks',
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Please explain why this DCR is being rejected.',
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          CupertinoTextField(
            controller: ctrl,
            placeholder: 'Enter rejection reason...',
            maxLines: 4,
            minLines: 3,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.separator),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    side: const BorderSide(color: AppColors.separator),
                  ),
                  child: const Text('Cancel',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: isActing ? null : onSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: isActing
                      ? const CupertinoActivityIndicator(color: Colors.white)
                      : const Text('Submit',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── ConfirmationDialogWidget ──────────────────────────────────────────────────

/// Animated fade+scale confirmation dialog.
/// Returns `true` if user tapped "Yes, Do it!", `false`/null otherwise.
class ConfirmationDialogWidget extends StatelessWidget {
  final String action; // e.g. "Accept" or "Reject"

  const ConfirmationDialogWidget({super.key, required this.action});

  /// Show the dialog and return user's decision.
  static Future<bool?> show({
    required BuildContext context,
    required String action,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withOpacity(0.45),
      transitionDuration: const Duration(milliseconds: 220),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.85, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, _, __) => Center(
        child: ConfirmationDialogWidget(action: action),
      ),
    );
  }

  bool get _isDanger => action.toLowerCase() == 'reject';
  Color get _accentColor =>
      _isDanger ? const Color(0xFFDC2626) : const Color(0xFF16A34A);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final dialogW = width >= 900
        ? 440.0
        : width >= 600
            ? 400.0
            : width * 0.86;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: dialogW,
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Coloured icon header ──────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                color: _accentColor.withOpacity(0.07),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _accentColor.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isDanger
                          ? CupertinoIcons.xmark_circle_fill
                          : CupertinoIcons.checkmark_seal_fill,
                      size: 28,
                      color: _accentColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'DCR Status Update',
                    style: TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            // ── Message ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
              child: Text(
                'Are you sure you want to $action this DCR?\nThis action will update the approval status.',
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Divider(color: AppColors.separator, height: 28),
            ),

            // ── Buttons ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        side: const BorderSide(
                            color: AppColors.separator, width: 1),
                        foregroundColor: AppColors.textSecondary,
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accentColor,
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                        shadowColor: _accentColor.withOpacity(0.4),
                      ),
                      child: const Text(
                        'Yes, Do it!',
                        style: TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
