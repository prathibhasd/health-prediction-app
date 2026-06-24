// ManagerApprovalQueueScreen — unified T&E approval queue for Manager+ roles.
// Polls every 2 minutes. Filter chips for type. SLA progress per card.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/approval_item_model.dart';
import '../te_expenses/claim_status_screen.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary    = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface    = Colors.white;
const Color _kBorder     = Color(0xFFE5E7EB);
const Color _kText       = Color(0xFF111827);
const Color _kSubText    = Color(0xFF6B7280);
const Color _kGreen      = Color(0xFF16A34A);
const Color _kAmber      = Color(0xFFF59E0B);
const Color _kRed        = Color(0xFFEF4444);
const double _kRadius    = 8;

final _moneyFmt = NumberFormat('#,##0.00', 'en_IN');

// Left-border accent per approval type
Color _typeAccent(ApprovalType t) => switch (t) {
      ApprovalType.expense             => _kPrimary,
      ApprovalType.multiCity           => const Color(0xFF8B5CF6),
      ApprovalType.sunday              => _kAmber,
      ApprovalType.airTravel           => const Color(0xFF0EA5E9),
      ApprovalType.teamEngagement      => const Color(0xFF10B981),
      ApprovalType.teamEngagementClaim => const Color(0xFF059669),
    };

// ── Filter chip model ─────────────────────────────────────────────────────────

class _Filter {
  final String key;
  final String label;
  const _Filter(this.key, this.label);
}

const _filters = [
  _Filter('all',        'All'),
  _Filter('expenses',   'Expenses'),
  _Filter('air_travel', 'Air Travel'),
  _Filter('overnight',  'Overnight'),
  _Filter('special',    'Special'),
];

// ── Screen ────────────────────────────────────────────────────────────────────

class ManagerApprovalQueueScreen extends StatefulWidget {
  const ManagerApprovalQueueScreen({super.key});

  @override
  State<ManagerApprovalQueueScreen> createState() =>
      _ManagerApprovalQueueScreenState();
}

class _ManagerApprovalQueueScreenState
    extends State<ManagerApprovalQueueScreen> {
  List<ApprovalItem> _items      = [];
  bool               _loading    = true;
  String?            _error;
  String             _filter     = 'all';
  DateTime?          _lastFetched;
  Timer?             _pollTimer;

  // For animated removal
  final GlobalKey<AnimatedListState> _listKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(
        const Duration(minutes: 2), (_) => _poll());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  // ── Data loading ───────────────────────────────────────────────────────────

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await ApiService.getApprovalsPending();
    if (!mounted) return;
    if (res['success'] == true && res['data'] is List) {
      final items = (res['data'] as List)
          .map((e) => ApprovalItem.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _items       = items;
        _loading     = false;
        _lastFetched = res['fetched_at'] != null
            ? DateTime.tryParse(res['fetched_at'].toString())
            : DateTime.now();
      });
    } else {
      setState(() {
        _error   = res['error']?.toString() ?? 'Failed to load approvals';
        _loading = false;
      });
    }
  }

  Future<void> _poll() async {
    if (!mounted) return;
    final since = _lastFetched?.toIso8601String();
    final res   = await ApiService.getApprovalsPending(since: since);
    if (!mounted) return;
    if (res['success'] == true && res['data'] is List) {
      final newItems = (res['data'] as List)
          .map((e) => ApprovalItem.fromJson(e as Map<String, dynamic>))
          .toList();
      if (newItems.isNotEmpty) {
        final existing = {for (final i in _items) i.approvalId};
        final added = newItems
            .where((i) => !existing.contains(i.approvalId))
            .toList();
        if (added.isNotEmpty) {
          setState(() {
            for (final item in added) {
              _items.insert(0, item);
              _listKey.currentState?.insertItem(
                  0, duration: const Duration(milliseconds: 300));
            }
            _lastFetched = DateTime.now();
          });
        }
      }
    }
  }

  // ── Filtered items ─────────────────────────────────────────────────────────

  List<ApprovalItem> get _filtered {
    if (_filter == 'all') return _items;
    return _items.where((i) => i.type.filterKey == _filter).toList();
  }

  int _countFor(String key) {
    if (key == 'all') return _items.length;
    return _items.where((i) => i.type.filterKey == key).length;
  }

  // ── SLA warning ────────────────────────────────────────────────────────────

  int get _approachingCount =>
      _items.where((i) => i.isWarning || i.isExpired).length;

  // ── Actions ────────────────────────────────────────────────────────────────

  void _removeItem(String approvalId) {
    final idx = _items.indexWhere((i) => i.approvalId == approvalId);
    if (idx == -1) return;
    final item = _items[idx];
    _items.removeAt(idx);

    // Find index in filtered list for animated removal
    final filteredIdx = _filtered.indexOf(item);
    _listKey.currentState?.removeItem(
      filteredIdx == -1 ? 0 : filteredIdx,
      (ctx, anim) => SizeTransition(
        sizeFactor: CurvedAnimation(parent: anim, curve: Curves.easeIn),
        child: FadeTransition(
          opacity: anim,
          child: _ApprovalCard(
            item:       item,
            onApprove:  () {},
            onReject:   () {},
            onCardTap:  () {},
            actioning:  true,
          ),
        ),
      ),
      duration: const Duration(milliseconds: 280),
    );
    setState(() {});
  }

  Future<void> _approve(ApprovalItem item) async {
    final confirmed = await showModalBottomSheet<bool>(
      context:          context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ApproveSheet(item: item),
    );
    if (confirmed != true || !mounted) return;

    final res = await ApiService.approveItem(item.approvalId);
    if (!mounted) return;
    if (res['success'] == true) {
      _removeItem(item.approvalId);
      _showSnack('Approved successfully', success: true);
    } else {
      _showSnack(res['error']?.toString() ?? 'Failed to approve');
    }
  }

  Future<void> _reject(ApprovalItem item) async {
    final remarks = await showModalBottomSheet<String>(
      context:          context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RejectSheet(item: item),
    );
    if (remarks == null || !mounted) return;

    final res = await ApiService.rejectItem(item.approvalId, remarks);
    if (!mounted) return;
    if (res['success'] == true) {
      _removeItem(item.approvalId);
      _showSnack('Rejected', success: false);
    } else {
      _showSnack(res['error']?.toString() ?? 'Failed to reject');
    }
  }

  void _openDetail(ApprovalItem item) {
    // Only expense-type items have a ClaimStatusScreen
    if (item.type == ApprovalType.expense ||
        item.type == ApprovalType.multiCity) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            ClaimStatusScreen(claimId: item.sourceId.toString()),
      ));
    }
  }

  void _showSnack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success ? _kGreen : _kRed,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: _buildAppBar(),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _kPrimary))
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _load)
              : Column(children: [
                  _FilterRow(
                    selected:  _filter,
                    countFor:  _countFor,
                    onSelect:  (k) => setState(() => _filter = k),
                  ),
                  if (_approachingCount > 0)
                    _SlaBanner(count: _approachingCount),
                  Expanded(child: _buildList(filtered)),
                ]),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _kSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            size: 20, color: _kText),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Row(children: [
        const Text('Pending Approvals',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
        if (_items.isNotEmpty) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color:        _kPrimary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('${_items.length}',
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        ],
      ]),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: _kText, size: 22),
          onPressed: _load,
        ),
      ],
    );
  }

  Widget _buildList(List<ApprovalItem> items) {
    if (items.isEmpty) {
      return const _EmptyState();
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: _kPrimary,
      child: AnimatedList(
        key:     _listKey,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        initialItemCount: items.length,
        itemBuilder: (ctx, index, animation) {
          if (index >= items.length) return const SizedBox.shrink();
          final item = items[index];
          return SizeTransition(
            sizeFactor: animation,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ApprovalCard(
                item:      item,
                onApprove: () => _approve(item),
                onReject:  () => _reject(item),
                onCardTap: () => _openDetail(item),
                actioning: false,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Filter row ────────────────────────────────────────────────────────────────

class _FilterRow extends StatelessWidget {
  final String             selected;
  final int Function(String) countFor;
  final void Function(String) onSelect;
  const _FilterRow({
    required this.selected,
    required this.countFor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => Container(
        color:  _kSurface,
        height: 48,
        child:  ListView.separated(
          scrollDirection: Axis.horizontal,
          padding:         const EdgeInsets.symmetric(horizontal: 16),
          itemCount:       _filters.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f     = _filters[i];
            final count = countFor(f.key);
            final active = selected == f.key;
            return GestureDetector(
              onTap: () => onSelect(f.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color:        active ? _kPrimary : _kSurface,
                  borderRadius: BorderRadius.circular(20),
                  border:       Border.all(
                      color: active ? _kPrimary : _kBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(f.label,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.white : _kSubText)),
                    if (count > 0) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color:        active
                              ? Colors.white.withOpacity(0.25)
                              : _kPrimary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$count',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: active ? Colors.white : _kPrimary)),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      );
}

// ── SLA warning banner ────────────────────────────────────────────────────────

class _SlaBanner extends StatelessWidget {
  final int count;
  const _SlaBanner({required this.count});

  @override
  Widget build(BuildContext context) => Container(
        margin:  const EdgeInsets.fromLTRB(16, 8, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color:        _kAmber.withOpacity(0.10),
          borderRadius: BorderRadius.circular(_kRadius),
          border:       Border.all(color: _kAmber.withOpacity(0.40)),
        ),
        child: Row(children: [
          const Icon(Icons.timer_outlined, size: 18, color: _kAmber),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count claim${count == 1 ? '' : 's'} approaching deadline — '
              'please review soon.',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _kAmber),
            ),
          ),
        ]),
      );
}

// ── Approval card ─────────────────────────────────────────────────────────────

class _ApprovalCard extends StatelessWidget {
  final ApprovalItem item;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onCardTap;
  final bool         actioning;

  const _ApprovalCard({
    required this.item,
    required this.onApprove,
    required this.onReject,
    required this.onCardTap,
    required this.actioning,
  });

  @override
  Widget build(BuildContext context) {
    final accent    = _typeAccent(item.type);
    final slaColor  = item.isExpired || item.isUrgent
        ? _kRed
        : item.isWarning
            ? _kAmber
            : _kSubText;

    return GestureDetector(
      onTap: onCardTap,
      child: Container(
        decoration: BoxDecoration(
          color:        _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border:       Border.all(color: _kBorder),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_kRadius),
          child: IntrinsicHeight(
            child: Row(children: [
              // Left accent strip
              Container(width: 4, color: accent),

              // Card body
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Top row: name + designation ─────────────────────
                      Row(children: [
                        Expanded(
                          child: Text(item.employeeName,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _kText)),
                        ),
                        if (item.designation != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color:        accent.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(item.designation!,
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: accent)),
                          ),
                      ]),
                      const SizedBox(height: 4),

                      // ── Middle: type + date + amount ────────────────────
                      Row(children: [
                        _TypeBadge(type: item.type, accent: accent),
                        const SizedBox(width: 8),
                        Text(item.dateLabel,
                            style: const TextStyle(
                                fontSize: 12, color: _kSubText)),
                        const Spacer(),
                        if (item.amount > 0)
                          Text('₹${_moneyFmt.format(item.amount)}',
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: _kText)),
                      ]),

                      // ── Description ─────────────────────────────────────
                      if (item.description != null &&
                          item.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(item.description!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: _kSubText)),
                      ],

                      // ── SLA label ────────────────────────────────────────
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.timer_outlined, size: 13, color: slaColor),
                        const SizedBox(width: 4),
                        Text(item.slaLabel,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: slaColor)),
                      ]),

                      // ── SLA progress bar ─────────────────────────────────
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value:           item.slaProgress,
                          minHeight:       3,
                          backgroundColor: _kBorder,
                          valueColor:      AlwaysStoppedAnimation<Color>(
                            item.isExpired || item.isUrgent
                                ? _kRed
                                : item.isWarning
                                    ? _kAmber
                                    : _kSubText.withOpacity(0.4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ── Action buttons ───────────────────────────────────
                      if (!actioning)
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: onReject,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _kRed,
                                side:  BorderSide(
                                    color: _kRed.withOpacity(0.6)),
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(6)),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Reject',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton(
                              onPressed: onApprove,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _kGreen,
                                foregroundColor: Colors.white,
                                elevation:       0,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(6)),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8),
                                tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text('Approve',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ]),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ── Type badge ────────────────────────────────────────────────────────────────

class _TypeBadge extends StatelessWidget {
  final ApprovalType type;
  final Color        accent;
  const _TypeBadge({required this.type, required this.accent});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color:        accent.withOpacity(0.10),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(type.label,
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: accent)),
      );
}

// ── Approve bottom sheet ──────────────────────────────────────────────────────

class _ApproveSheet extends StatefulWidget {
  final ApprovalItem item;
  const _ApproveSheet({required this.item});

  @override
  State<_ApproveSheet> createState() => _ApproveSheetState();
}

class _ApproveSheetState extends State<_ApproveSheet> {
  final _remarksCtrl = TextEditingController();

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: _kBorder,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 20),
          Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: _kGreen.withOpacity(0.10),
                  shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded,
                  color: _kGreen, size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Confirm Approval',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _kText)),
            ),
          ]),
          const SizedBox(height: 16),

          // Claim summary
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color:        _kBackground,
              borderRadius: BorderRadius.circular(_kRadius),
              border:       Border.all(color: _kBorder),
            ),
            child: Column(children: [
              _SheetRow('Employee', item.employeeName),
              _SheetRow('Type',     item.type.label),
              _SheetRow('Date',     item.dateLabel),
              if (item.amount > 0)
                _SheetRow('Amount',
                    '₹${_moneyFmt.format(item.amount)}',
                    bold: true),
            ]),
          ),
          const SizedBox(height: 14),

          // Optional remarks
          TextField(
            controller: _remarksCtrl,
            maxLines:   2,
            decoration: InputDecoration(
              hintText: 'Remarks (optional)',
              hintStyle: const TextStyle(color: _kSubText, fontSize: 13),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _kBorder)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: _kBorder)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: _kPrimary, width: 1.5)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              isDense: true,
            ),
          ),
          const SizedBox(height: 16),

          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(
                    foregroundColor: _kSubText,
                    side: const BorderSide(color: _kBorder),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8))),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context, true),
                icon:  const Icon(Icons.check_circle_rounded, size: 18),
                label: const Text('Approve',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: _kGreen,
                    foregroundColor: Colors.white,
                    minimumSize:     const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8))),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ── Reject bottom sheet ───────────────────────────────────────────────────────

class _RejectSheet extends StatefulWidget {
  final ApprovalItem item;
  const _RejectSheet({required this.item});

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final _formKey    = GlobalKey<FormState>();
  final _remarksCtrl = TextEditingController();

  @override
  void dispose() {
    _remarksCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: _kBorder,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: _kRed.withOpacity(0.09),
                    shape: BoxShape.circle),
                child: const Icon(Icons.cancel_rounded,
                    color: _kRed, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Reject Claim',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _kText)),
                    Text(item.employeeName,
                        style: const TextStyle(
                            fontSize: 13, color: _kSubText)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 16),
            const Text('Reason for rejection *',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kText)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _remarksCtrl,
              minLines:   3,
              maxLines:   5,
              autofocus:  true,
              decoration: InputDecoration(
                hintText: 'Explain why this claim is being rejected '
                    '(min 10 characters)',
                hintStyle:
                    const TextStyle(color: _kSubText, fontSize: 13),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kBorder)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kBorder)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        const BorderSide(color: _kRed, width: 1.5)),
                errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kRed)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                isDense: true,
              ),
              validator: (v) {
                if (v == null || v.trim().length < 10) {
                  return 'Please provide at least 10 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: _kSubText,
                      side: const BorderSide(color: _kBorder),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8))),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) {
                      Navigator.pop(context, _remarksCtrl.text.trim());
                    }
                  },
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _kRed,
                      foregroundColor: Colors.white,
                      minimumSize:     const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8))),
                  child: const Text('Confirm Reject',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ── Sheet row ─────────────────────────────────────────────────────────────────

class _SheetRow extends StatelessWidget {
  final String label;
  final String value;
  final bool   bold;
  const _SheetRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12, color: _kSubText)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                    color: _kText)),
          ),
        ]),
      );
}

// ── Empty & error states ──────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: _kGreen.withOpacity(0.09),
                  shape: BoxShape.circle),
              child: const Icon(Icons.check_circle_rounded,
                  size: 48, color: _kGreen),
            ),
            const SizedBox(height: 16),
            const Text('No pending approvals',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _kText)),
            const SizedBox(height: 8),
            const Text('You\'re all caught up!',
                style: TextStyle(color: _kSubText)),
          ],
        ),
      );
}

class _ErrorState extends StatelessWidget {
  final String       message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: _kRed),
              const SizedBox(height: 16),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _kSubText)),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onRetry,
                icon:  const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
                style: FilledButton.styleFrom(
                    backgroundColor: _kPrimary),
              ),
            ],
          ),
        ),
      );
}
