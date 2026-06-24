// AirTravelAdminScreen — HO Admin view for managing air travel requests.
// Tabs: Pending | All  Approve / Reject / Book ticket actions.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../models/air_travel_model.dart';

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

final _dateFmt = DateFormat('d MMM yyyy');

// ── Screen ────────────────────────────────────────────────────────────────────

class AirTravelAdminScreen extends StatefulWidget {
  const AirTravelAdminScreen({super.key});

  @override
  State<AirTravelAdminScreen> createState() => _AirTravelAdminScreenState();
}

class _AirTravelAdminScreenState extends State<AirTravelAdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  List<AirTravelRequest> _pending = [];
  List<AirTravelRequest> _all     = [];
  bool _loadingPending = true;
  bool _loadingAll     = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadPending();
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadPending() async {
    setState(() => _loadingPending = true);
    final res = await ApiService.getAirTravelAdminList(status: 'pending');
    if (!mounted) return;
    List<AirTravelRequest> rows = [];
    if (res['success'] == true && res['data'] is List) {
      rows = (res['data'] as List)
          .map((e) => AirTravelRequest.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    // Also pull coo_review
    final res2 = await ApiService.getAirTravelAdminList(status: 'coo_review');
    if (!mounted) return;
    if (res2['success'] == true && res2['data'] is List) {
      rows.addAll((res2['data'] as List)
          .map((e) => AirTravelRequest.fromJson(e as Map<String, dynamic>)));
    }
    rows.sort((a, b) => a.travelDate.compareTo(b.travelDate));
    setState(() { _pending = rows; _loadingPending = false; });
  }

  Future<void> _loadAll() async {
    setState(() => _loadingAll = true);
    final res = await ApiService.getAirTravelAdminList();
    if (!mounted) return;
    if (res['success'] == true && res['data'] is List) {
      setState(() {
        _all = (res['data'] as List)
            .map((e) => AirTravelRequest.fromJson(e as Map<String, dynamic>))
            .toList();
        _loadingAll = false;
      });
    } else {
      setState(() => _loadingAll = false);
    }
  }

  Future<void> _refresh() => Future.wait([_loadPending(), _loadAll()]);

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _approve(AirTravelRequest req) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Approve Request'),
        content: Text(
            'Approve air travel for ${req.employeeName ?? "employee"} '
            'to ${req.destinationCity ?? "destination"} '
            'on ${req.travelDateLabel}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen, foregroundColor: Colors.white),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final res = await ApiService.approveAirTravel(req.id.toString());
    if (!mounted) return;
    _showSnack(res['success'] == true ? 'Approved' : (res['error'] ?? 'Failed'),
        success: res['success'] == true);
    if (res['success'] == true) _refresh();
  }

  Future<void> _reject(AirTravelRequest req) async {
    final notesCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reject Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reject ${req.requestNumber}?'),
            const SizedBox(height: 12),
            TextField(
              controller: notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Reason (optional)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: _kRed, foregroundColor: Colors.white),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final res = await ApiService.rejectAirTravel(
        req.id.toString(), notesCtrl.text.trim());
    if (!mounted) return;
    _showSnack(res['success'] == true ? 'Rejected' : (res['error'] ?? 'Failed'),
        success: res['success'] == true);
    if (res['success'] == true) _refresh();
  }

  Future<void> _book(AirTravelRequest req) async {
    final refCtrl   = TextEditingController();
    final notesCtrl = TextEditingController();
    String? uploadedUrl;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => _BookingDialog(
        req:         req,
        refCtrl:     refCtrl,
        notesCtrl:   notesCtrl,
        onUploaded:  (url) => uploadedUrl = url,
      ),
    );
    if (ok != true || !mounted) return;

    final ref = refCtrl.text.trim();
    if (ref.isEmpty) {
      _showSnack('Booking reference is required', success: false);
      return;
    }

    final res = await ApiService.bookAirTravel(
        req.id.toString(), ref, uploadedUrl, notesCtrl.text.trim());
    if (!mounted) return;
    _showSnack(
        res['success'] == true ? 'Ticket booked! Employee notified.' : (res['error'] ?? 'Failed'),
        success: res['success'] == true);
    if (res['success'] == true) _refresh();
  }

  void _showSnack(String msg, {required bool success}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success ? _kGreen : _kRed,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        title: const Text('Air Travel Requests',
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w700, color: _kText)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: _kText),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: TabBar(
          controller: _tabs,
          labelColor: _kPrimary,
          unselectedLabelColor: _kSubText,
          indicatorColor: _kPrimary,
          labelStyle: const TextStyle(
              fontWeight: FontWeight.w600, fontSize: 13),
          tabs: [
            Tab(text: 'Pending (${_pending.length})'),
            const Tab(text: 'All'),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: _kPrimary,
        child: TabBarView(
          controller: _tabs,
          children: [
            _RequestList(
              requests: _pending,
              loading:  _loadingPending,
              onApprove: _approve,
              onReject:  _reject,
              onBook:    _book,
            ),
            _RequestList(
              requests: _all,
              loading:  _loadingAll,
              onApprove: _approve,
              onReject:  _reject,
              onBook:    _book,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Request list ──────────────────────────────────────────────────────────────

class _RequestList extends StatelessWidget {
  final List<AirTravelRequest> requests;
  final bool loading;
  final Future<void> Function(AirTravelRequest) onApprove;
  final Future<void> Function(AirTravelRequest) onReject;
  final Future<void> Function(AirTravelRequest) onBook;

  const _RequestList({
    required this.requests,
    required this.loading,
    required this.onApprove,
    required this.onReject,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.airplanemode_off_rounded,
                size: 48, color: _kSubText.withOpacity(0.4)),
            const SizedBox(height: 12),
            const Text('No requests',
                style: TextStyle(color: _kSubText, fontSize: 15)),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _AdminRequestCard(
        request:   requests[i],
        onApprove: () => onApprove(requests[i]),
        onReject:  () => onReject(requests[i]),
        onBook:    () => onBook(requests[i]),
      ),
    );
  }
}

// ── Admin request card ────────────────────────────────────────────────────────

class _AdminRequestCard extends StatelessWidget {
  final AirTravelRequest request;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onBook;

  const _AdminRequestCard({
    required this.request,
    required this.onApprove,
    required this.onReject,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final req = request;
    return Container(
      decoration: BoxDecoration(
        color:        _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border:       Border.all(
            color: req.isUrgent ? _kAmber.withOpacity(0.5) : _kBorder),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(req.employeeName ?? 'Employee',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _kText)),
                  Text(req.requestNumber,
                      style: const TextStyle(
                          fontSize: 12, color: _kSubText)),
                ],
              ),
            ),
            _StatusBadge(status: req.status),
            if (req.isUrgent) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color:        _kAmber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border:       Border.all(color: _kAmber.withOpacity(0.4)),
                ),
                child: const Text('URGENT',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: _kAmber)),
              ),
            ],
          ]),
          const SizedBox(height: 10),
          const Divider(height: 1, color: _kBorder),
          const SizedBox(height: 10),

          // Trip info
          Row(children: [
            const Icon(Icons.flight_takeoff_rounded,
                size: 14, color: _kSubText),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${req.destinationCity ?? "—"}  ·  '
                '${req.travelDateLabel} → ${req.returnDateLabel}',
                style: const TextStyle(
                    fontSize: 13, color: _kText, fontWeight: FontWeight.w500),
              ),
            ),
          ]),
          const SizedBox(height: 4),
          Row(children: [
            const Icon(Icons.work_outline_rounded,
                size: 14, color: _kSubText),
            const SizedBox(width: 6),
            Text(req.purposeLabel,
                style: const TextStyle(fontSize: 13, color: _kSubText)),
          ]),

          if (req.adminNotes != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color:        _kAmber.withOpacity(0.07),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(req.adminNotes!,
                  style: const TextStyle(
                      fontSize: 12, color: _kText)),
            ),
          ],

          // Action buttons
          if (req.isPending || req.status == 'coo_review') ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kRed,
                    side:  BorderSide(color: _kRed.withOpacity(0.5)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  child: const Text('Reject',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: onBook,
                  icon:  const Icon(Icons.confirmation_number_rounded,
                      size: 16),
                  label: const Text('Book Ticket',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ]),
          ] else if (req.isBooked && !req.tripConfirmed) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color:        _kGreen.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kGreen.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle_outline_rounded,
                    size: 16, color: _kGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ticket booked · Ref: ${req.bookingReference ?? "—"}  '
                    '· Awaiting travel confirmation.',
                    style: const TextStyle(
                        fontSize: 12, color: _kGreen,
                        fontWeight: FontWeight.w500),
                  ),
                ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'booked'     => ('Booked',     _kGreen),
      'completed'  => ('Completed',  _kSubText),
      'rejected'   => ('Rejected',   _kRed),
      'approved'   => ('Approved',   _kPrimary),
      'coo_review' => ('COO Review', _kAmber),
      _            => ('Pending',    _kAmber),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: color.withOpacity(0.30)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color)),
    );
  }
}

// ── Booking dialog ────────────────────────────────────────────────────────────

class _BookingDialog extends StatefulWidget {
  final AirTravelRequest       req;
  final TextEditingController  refCtrl;
  final TextEditingController  notesCtrl;
  final void Function(String)  onUploaded;

  const _BookingDialog({
    required this.req,
    required this.refCtrl,
    required this.notesCtrl,
    required this.onUploaded,
  });

  @override
  State<_BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<_BookingDialog> {
  String? _uploadedUrl;

  @override
  Widget build(BuildContext context) {
    final req = widget.req;
    return AlertDialog(
      title: const Text('Book Ticket',
          style: TextStyle(fontWeight: FontWeight.w700)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Trip summary
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color:        _kBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(req.employeeName ?? 'Employee',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(
                    '${req.destinationCity ?? "—"}  ·  '
                    '${_dateFmt.format(req.travelDate)}',
                    style: const TextStyle(
                        fontSize: 12, color: _kSubText)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Booking reference
            const Text('Booking Reference *',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kText)),
            const SizedBox(height: 6),
            TextField(
              controller: widget.refCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                hintText: 'e.g. 6E-ABCD12',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 14),

            // Ticket URL (optional — admin can paste portal URL)
            const Text('Ticket URL (optional)',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kText)),
            const SizedBox(height: 6),
            Builder(builder: (ctx) {
              final urlCtrl = TextEditingController(text: _uploadedUrl);
              return TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  hintText: 'https://... or paste uploaded URL',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) {
                  _uploadedUrl = v.trim().isEmpty ? null : v.trim();
                  widget.onUploaded(_uploadedUrl ?? '');
                },
              );
            }),
            const SizedBox(height: 14),

            // Notes
            const Text('Notes (optional)',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kText)),
            const SizedBox(height: 6),
            TextField(
              controller: widget.notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Seat class, airline, or any instructions...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon:  const Icon(Icons.send_rounded, size: 16),
          label: const Text('Confirm Booking',
              style: TextStyle(fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              foregroundColor: Colors.white),
        ),
      ],
    );
  }
}
