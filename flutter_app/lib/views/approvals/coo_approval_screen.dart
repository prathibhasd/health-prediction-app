// COOApprovalScreen — 4-tab approval queue for COO.
// Tabs: Urgent Air | Sunday Travel | Late Submission | Team Engagement
// Each card is expandable with risk flags and approve/reject actions.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/coo_approval_item_model.dart';

const _kPrimary  = Color(0xFF1E3A5F);
const _kGreen    = Color(0xFF16A34A);
const _kRed      = Color(0xFFDC2626);
const _kAmber    = Color(0xFFF59E0B);
const _kBg       = Color(0xFFF8FAFC);
final  _currFmt  = NumberFormat('#,##0.00', 'en_IN');

class COOApprovalScreen extends StatefulWidget {
  const COOApprovalScreen({super.key});

  @override
  State<COOApprovalScreen> createState() => _COOApprovalScreenState();
}

class _COOApprovalScreenState extends State<COOApprovalScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  Timer? _pollTimer;

  List<CooApprovalItem> _urgentAir     = [];
  List<CooApprovalItem> _sundayTravel  = [];
  List<CooApprovalItem> _lateSubmission = [];
  List<CooApprovalItem> _teamEngagement = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _load();
    _pollTimer = Timer.periodic(const Duration(minutes: 2), (_) => _poll());
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    await _fetch();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _poll() async => _fetch();

  Future<void> _fetch() async {
    final res = await ApiService.getCOOPending();
    if (!mounted) return;
    if (res['success'] == true) {
      final data = res['data'] as Map<String, dynamic>? ?? {};
      setState(() {
        _urgentAir      = _parseList(data['urgent_air'],     CooApprovalTab.urgentAir);
        _sundayTravel   = _parseList(data['sunday_travel'],  CooApprovalTab.sundayTravel);
        _lateSubmission = _parseList(data['late_submission'], CooApprovalTab.lateSubmission);
        _teamEngagement = _parseList(data['team_engagement'], CooApprovalTab.teamEngagement);
        _error = null;
      });
    } else if (_loading) {
      setState(() => _error = res['error']?.toString() ?? 'Failed to load');
    }
  }

  List<CooApprovalItem> _parseList(dynamic raw, CooApprovalTab tab) {
    if (raw == null) return [];
    return (raw as List<dynamic>)
        .map((e) => CooApprovalItem.fromJson(e as Map<String, dynamic>, tab))
        .toList();
  }

  void _removeItem(CooApprovalTab tab, String approvalId) {
    setState(() {
      switch (tab) {
        case CooApprovalTab.urgentAir:
          _urgentAir     = _urgentAir.where((i) => i.approvalId != approvalId).toList();
        case CooApprovalTab.sundayTravel:
          _sundayTravel  = _sundayTravel.where((i) => i.approvalId != approvalId).toList();
        case CooApprovalTab.lateSubmission:
          _lateSubmission = _lateSubmission.where((i) => i.approvalId != approvalId).toList();
        case CooApprovalTab.teamEngagement:
          _teamEngagement = _teamEngagement.where((i) => i.approvalId != approvalId).toList();
      }
    });
  }

  int _count(CooApprovalTab tab) => switch (tab) {
        CooApprovalTab.urgentAir      => _urgentAir.length,
        CooApprovalTab.sundayTravel   => _sundayTravel.length,
        CooApprovalTab.lateSubmission => _lateSubmission.length,
        CooApprovalTab.teamEngagement => _teamEngagement.length,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        title: const Text('COO Approvals',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          tabs: [
            _TabLabel('Urgent Air',     _count(CooApprovalTab.urgentAir),     urgent: true),
            _TabLabel('Sunday Travel',  _count(CooApprovalTab.sundayTravel)),
            _TabLabel('Late Submission', _count(CooApprovalTab.lateSubmission)),
            _TabLabel('Team Engagement', _count(CooApprovalTab.teamEngagement)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(error: _error!, onRetry: _load)
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _TabBody(
                      items: _urgentAir,
                      emptyMessage: 'No urgent air travel requests',
                      onAction: (id, tab) => _removeItem(tab, id),
                      onDismissFlag: (id, tab) => _fetch(),
                    ),
                    _TabBody(
                      items: _sundayTravel,
                      emptyMessage: 'No Sunday travel requests',
                      onAction: (id, tab) => _removeItem(tab, id),
                      onDismissFlag: (id, tab) => _fetch(),
                    ),
                    _TabBody(
                      items: _lateSubmission,
                      emptyMessage: 'No late submission requests',
                      onAction: (id, tab) => _removeItem(tab, id),
                      onDismissFlag: (id, tab) => _fetch(),
                    ),
                    _TabBody(
                      items: _teamEngagement,
                      emptyMessage: 'No team engagement requests',
                      onAction: (id, tab) => _removeItem(tab, id),
                      onDismissFlag: (id, tab) => _fetch(),
                    ),
                  ],
                ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab label with count badge
// ─────────────────────────────────────────────────────────────────────────────

class _TabLabel extends StatelessWidget {
  final String label;
  final int    count;
  final bool   urgent;

  const _TabLabel(this.label, this.count, {this.urgent = false});

  @override
  Widget build(BuildContext context) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (urgent)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Icon(Icons.warning_amber_rounded, size: 14, color: _kAmber),
            ),
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: urgent ? _kAmber : Colors.white24,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: urgent ? Colors.black : Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab body — scrollable list of cards
// ─────────────────────────────────────────────────────────────────────────────

class _TabBody extends StatelessWidget {
  final List<CooApprovalItem> items;
  final String                emptyMessage;
  final void Function(String approvalId, CooApprovalTab tab) onAction;
  final void Function(String approvalId, CooApprovalTab tab) onDismissFlag;

  const _TabBody({
    required this.items,
    required this.emptyMessage,
    required this.onAction,
    required this.onDismissFlag,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline_rounded,
                size: 56, color: _kGreen),
            const SizedBox(height: 12),
            Text(emptyMessage,
                style: const TextStyle(fontSize: 15, color: Colors.black54)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      itemCount: items.length,
      itemBuilder: (ctx, i) => _CooApprovalCard(
        item: items[i],
        onApproved:   () => onAction(items[i].approvalId, items[i].tab),
        onRejected:   () => onAction(items[i].approvalId, items[i].tab),
        onFlagDismissed: () => onDismissFlag(items[i].approvalId, items[i].tab),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Individual COO card
// ─────────────────────────────────────────────────────────────────────────────

class _CooApprovalCard extends StatefulWidget {
  final CooApprovalItem item;
  final VoidCallback    onApproved;
  final VoidCallback    onRejected;
  final VoidCallback    onFlagDismissed;

  const _CooApprovalCard({
    required this.item,
    required this.onApproved,
    required this.onRejected,
    required this.onFlagDismissed,
  });

  @override
  State<_CooApprovalCard> createState() => _CooApprovalCardState();
}

class _CooApprovalCardState extends State<_CooApprovalCard> {
  bool _expanded = false;
  bool _acting   = false;

  CooApprovalItem get item => widget.item;

  Color get _accentColor => switch (item.tab) {
        CooApprovalTab.urgentAir      => _kRed,
        CooApprovalTab.sundayTravel   => _kAmber,
        CooApprovalTab.lateSubmission => const Color(0xFF7C3AED),
        CooApprovalTab.teamEngagement => _kPrimary,
      };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left accent strip
              Container(width: 4, color: _accentColor),
              // Card body
              Expanded(
                child: Container(
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      if (_expanded) _buildExpandedDetails(),
                      if (item.riskFlags.isNotEmpty && !item.hasDismissedFlags)
                        _buildRiskFlagCard(),
                      _buildActionRow(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return InkWell(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text(
                        item.employeeName,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      if (item.isUrgent) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _kRed,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'URGENT',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.5),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  '₹${_currFmt.format(item.amount)}',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                if (item.designation != null)
                  Text(item.designation!,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.black54)),
                if (item.designation != null && item.managerName != null)
                  const Text('  •  ',
                      style: TextStyle(fontSize: 11, color: Colors.black38)),
                if (item.managerName != null)
                  Text('Via ${item.managerName!}',
                      style: const TextStyle(
                          fontSize: 11, color: Colors.black45)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _buildSubtitle(),
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                _SlaChip(item: item),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _buildSubtitle() {
    switch (item.tab) {
      case CooApprovalTab.lateSubmission:
        return 'Month: ${item.month ?? '-'}';
      case CooApprovalTab.teamEngagement:
        return '${item.quarter ?? ''} · ${item.memberCount ?? 0} members';
      default:
        return item.dateLabel;
    }
  }

  Widget _buildExpandedDetails() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._buildDetailRows(),
              if (item.description != null && item.description!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.description!,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildDetailRows() {
    final rows = <Widget>[];
    switch (item.tab) {
      case CooApprovalTab.urgentAir:
        _addDetail(rows, 'Route',    item.details['route']);
        _addDetail(rows, 'Preferred date', item.details['preferred_date']);
        _addDetail(rows, 'Purpose',  item.details['purpose']);
        _addDetail(rows, 'Reason',   item.details['reason']);
      case CooApprovalTab.sundayTravel:
        _addDetail(rows, 'Date',     item.dateLabel);
        _addDetail(rows, 'Reason',   item.reason ?? item.details['reason']);
        _addDetail(rows, 'Route',    item.details['route']);
      case CooApprovalTab.lateSubmission:
        _addDetail(rows, 'Month',    item.month);
        _addDetail(rows, 'Reason',   item.reason);
        _addDetail(rows, 'Company',  item.details['company_name']);
      case CooApprovalTab.teamEngagement:
        _addDetail(rows, 'Quarter',  item.quarter);
        _addDetail(rows, 'Date',     item.dateLabel);
        _addDetail(rows, 'Purpose',  item.details['purpose']);
        _addDetail(rows, 'Members',  item.memberCount?.toString());
        _addDetail(rows, 'Cap',      item.details['cap_amount'] != null
            ? '₹${_currFmt.format((item.details['cap_amount'] as num).toDouble())}'
            : null);
    }
    return rows;
  }

  void _addDetail(List<Widget> rows, String label, dynamic value) {
    if (value == null || value.toString().isEmpty) return;
    rows.add(Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 11, color: Colors.black45,
                    fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(value.toString(),
                style: const TextStyle(fontSize: 11, color: Colors.black87)),
          ),
        ],
      ),
    ));
  }

  Widget _buildRiskFlagCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _kAmber.withOpacity(0.12),
          border: Border.all(color: _kAmber.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag_rounded, size: 14, color: _kAmber),
                const SizedBox(width: 5),
                const Text('Risk Flags',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _kAmber)),
                const Spacer(),
                InkWell(
                  onTap: () => _showDismissFlagDialog(),
                  borderRadius: BorderRadius.circular(4),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Text('Dismiss',
                        style: TextStyle(
                            fontSize: 11,
                            color: _kAmber,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...item.riskFlags.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ',
                          style: TextStyle(
                              fontSize: 12, color: Colors.black54)),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                                fontSize: 11, color: Colors.black87),
                            children: [
                              TextSpan(
                                  text: '${f.label}: ',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                              TextSpan(text: f.detail),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildActionRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _acting ? null : _showRejectSheet,
              style: OutlinedButton.styleFrom(
                foregroundColor: _kRed,
                side: const BorderSide(color: _kRed),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Reject',
                  style:
                      TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton(
              onPressed: _acting ? null : _showApproveSheet,
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: _acting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Approve',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showApproveSheet() async {
    final remarks = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _ApproveSheet(item: item),
    );
    if (remarks == null || !mounted) return;
    setState(() => _acting = true);
    final res = await ApiService.cooApprove(item.approvalId,
        remarks: remarks.isNotEmpty ? remarks : null);
    if (!mounted) return;
    setState(() => _acting = false);
    if (res['success'] == true) {
      widget.onApproved();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['error']?.toString() ?? 'Approval failed'),
        backgroundColor: _kRed,
      ));
    }
  }

  Future<void> _showRejectSheet() async {
    final remarks = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => const _RejectSheet(),
    );
    if (remarks == null || !mounted) return;
    setState(() => _acting = true);
    final res = await ApiService.cooReject(item.approvalId, remarks);
    if (!mounted) return;
    setState(() => _acting = false);
    if (res['success'] == true) {
      widget.onRejected();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['error']?.toString() ?? 'Rejection failed'),
        backgroundColor: _kRed,
      ));
    }
  }

  Future<void> _showDismissFlagDialog() async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dismiss Risk Flags',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Provide a reason for dismissing the risk flags on this request.',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.trim().length < 5) return;
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: _kAmber),
            child: const Text('Dismiss Flags'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final res =
        await ApiService.cooDismissFlag(item.approvalId, ctrl.text.trim());
    if (!mounted) return;
    if (res['success'] == true) {
      widget.onFlagDismissed();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Risk flags dismissed'),
        backgroundColor: _kGreen,
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(res['error']?.toString() ?? 'Failed to dismiss flags'),
        backgroundColor: _kRed,
      ));
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SLA chip
// ─────────────────────────────────────────────────────────────────────────────

class _SlaChip extends StatelessWidget {
  final CooApprovalItem item;
  const _SlaChip({required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item.slaExpired
        ? _kRed
        : item.slaWarning
            ? _kAmber
            : const Color(0xFF64748B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        item.slaLabel,
        style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Approve bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _ApproveSheet extends StatefulWidget {
  final CooApprovalItem item;
  const _ApproveSheet({required this.item});

  @override
  State<_ApproveSheet> createState() => _ApproveSheetState();
}

class _ApproveSheetState extends State<_ApproveSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: _kGreen, size: 20),
              const SizedBox(width: 8),
              const Text('Approve Request',
                  style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SheetInfoRow('Employee', widget.item.employeeName),
          _SheetInfoRow('Amount',
              '₹${_currFmt.format(widget.item.amount)}'),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Remarks (optional)',
              border: OutlineInputBorder(),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Confirm Approval',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reject bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _RejectSheet extends StatefulWidget {
  const _RejectSheet();

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final _formKey = GlobalKey<FormState>();
  final _ctrl    = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.cancel_rounded, color: _kRed, size: 20),
                const SizedBox(width: 8),
                const Text('Reject Request',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Rejection reason is required for audit purposes.',
              style:
                  TextStyle(fontSize: 12, color: Colors.black45),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ctrl,
              maxLines: 4,
              validator: (v) {
                if (v == null || v.trim().length < 10) {
                  return 'Please provide at least 10 characters';
                }
                return null;
              },
              decoration: const InputDecoration(
                labelText: 'Reason for rejection *',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    Navigator.pop(context, _ctrl.text.trim());
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kRed,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Confirm Rejection',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sheet info row helper
// ─────────────────────────────────────────────────────────────────────────────

class _SheetInfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _SheetInfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black45,
                    fontWeight: FontWeight.w600)),
          ),
          Text(value,
              style: const TextStyle(
                  fontSize: 12, color: Colors.black87)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Error view
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String      error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 48, color: _kRed),
            const SizedBox(height: 12),
            Text(error,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 14, color: Colors.black54)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary, foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
