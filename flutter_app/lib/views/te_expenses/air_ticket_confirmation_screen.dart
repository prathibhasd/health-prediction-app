// AirTicketConfirmationScreen — shown when HO Admin has booked the ticket.
// Navigated to from a notification tap or from the air travel request list.
// Agent confirms trip completion via POST /air-travel/:id/confirm-travel.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/air_ticket_service.dart';
import '../../core/network/api_service.dart';
import '../../models/air_travel_model.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface = Colors.white;
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kText = Color(0xFF111827);
const Color _kSubText = Color(0xFF6B7280);
const Color _kGreen = Color(0xFF10B981);
const Color _kRed = Color(0xFFEF4444);
const double _kRadius = 12;

// ── Screen ────────────────────────────────────────────────────────────────────

/// Pass either [request] (already loaded) or [requestId] to load on init.
class AirTicketConfirmationScreen extends StatefulWidget {
  final String requestId;
  final AirTravelRequest? request;

  // Notification payload fields (may be passed directly from FCM)
  final String? bookingReference;
  final String? ticketUrl;

  const AirTicketConfirmationScreen({
    super.key,
    required this.requestId,
    this.request,
    this.bookingReference,
    this.ticketUrl,
  });

  @override
  State<AirTicketConfirmationScreen> createState() =>
      _AirTicketConfirmationScreenState();
}

class _AirTicketConfirmationScreenState
    extends State<AirTicketConfirmationScreen> {
  AirTravelRequest? _request;
  bool _loading = true;
  String? _error;
  bool _confirming = false;
  bool _confirmed = false;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    if (widget.request != null) {
      _request = widget.request;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final req =
          await AirTicketService.getRequestDetail(int.parse(widget.requestId));
      setState(() {
        _request = req;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _confirmTravel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Trip Completion'),
        content: const Text(
            'Confirming means your trip is complete and you have travelled '
            'as planned. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen, foregroundColor: Colors.white),
            child: const Text('Confirm Travel'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() {
      _confirming = true;
      _confirmError = null;
    });
    try {
      await AirTicketService.updateRequest(int.parse(widget.requestId),
          {'status': 'completed', 'remarks': 'Travel confirmed by user'});
      setState(() {
        _confirmed = true;
        _confirming = false;
      });
    } catch (e) {
      setState(() {
        _confirmError = e.toString();
        _confirming = false;
      });
    }
  }

  Future<void> _openTicket(String url) async {
    final base = ApiService.baseUrl.replaceFirst('/api', '');
    final fullUrl = url.startsWith('http') ? url : '$base$url';
    final uri = Uri.parse(fullUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        title: const Text('Ticket Confirmation',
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
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 48, color: _kSubText),
              const SizedBox(height: 16),
              Text(_error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _kSubText)),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (_confirmed)
      return _ConfirmedState(requestNumber: _request?.requestNumber ?? '');

    final req = _request!;
    // Merge notification payload with loaded data
    final bookingRef = widget.bookingReference ?? req.bookingReference;
    final ticketUrl = widget.ticketUrl ?? req.ticketUrl;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header banner
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _kGreen.withOpacity(0.08),
              borderRadius: BorderRadius.circular(_kRadius),
              border: Border.all(color: _kGreen.withOpacity(0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.flight_rounded, color: _kGreen, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your ticket has been booked!',
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _kGreen,
                            fontSize: 14)),
                    Text('Request ${req.requestNumber}',
                        style: const TextStyle(fontSize: 12, color: _kSubText)),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),

          // Details card
          _DetailsCard(
            request: req,
            bookingRef: bookingRef,
          ),
          const SizedBox(height: 16),

          // Ticket attachment
          if (ticketUrl != null) ...[
            const _SectionLabel('Your Ticket'),
            _TicketTile(url: ticketUrl, onTap: () => _openTicket(ticketUrl)),
            const SizedBox(height: 16),
          ],

          // Confirm travel button
          if (!req.tripConfirmed) ...[
            const _SectionLabel('After Your Trip'),
            const Text(
              'Please confirm once your travel is complete. '
              'This is required for T&E processing.',
              style: TextStyle(fontSize: 13, color: _kSubText),
            ),
            const SizedBox(height: 12),
            if (_confirmError != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _kRed.withOpacity(0.3)),
                ),
                child: Text(_confirmError!,
                    style: const TextStyle(color: _kRed, fontSize: 12)),
              ),
              const SizedBox(height: 8),
            ],
            ElevatedButton.icon(
              onPressed: _confirming ? null : _confirmTravel,
              icon: _confirming
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Confirm Travel Completion',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _kGreen.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _kGreen.withOpacity(0.3)),
              ),
              child: const Row(children: [
                Icon(Icons.check_circle_rounded, color: _kGreen, size: 18),
                SizedBox(width: 8),
                Text('Travel confirmed — thank you!',
                    style:
                        TextStyle(fontWeight: FontWeight.w600, color: _kGreen)),
              ]),
            ),
          ],

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Details card ──────────────────────────────────────────────────────────────

class _DetailsCard extends StatelessWidget {
  final AirTravelRequest request;
  final String? bookingRef;
  const _DetailsCard({required this.request, this.bookingRef});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Column(children: [
        _Row('Request #', request.requestNumber),
        if (bookingRef != null)
          _Row('Booking Ref', bookingRef!, bold: true, color: _kPrimary),
        _Row('Destination', request.destinationCity ?? '—'),
        _Row('Travel Date', request.travelDateLabel),
        _Row('Return Date', request.returnDateLabel),
        _Row('Purpose', request.purposeLabel),
        _Row('Status', request.statusLabel),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;
  const _Row(this.label, this.value, {this.bold = false, this.color});

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            SizedBox(
              width: 100,
              child: Text(label,
                  style: const TextStyle(fontSize: 13, color: _kSubText)),
            ),
            Expanded(
              child: Text(value,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                      color: color ?? _kText)),
            ),
          ]),
        ),
        const Divider(height: 1, color: _kBorder),
      ]);
}

// ── Ticket tile ───────────────────────────────────────────────────────────────

class _TicketTile extends StatelessWidget {
  final String url;
  final VoidCallback onTap;
  const _TicketTile({required this.url, required this.onTap});

  bool get _isImage =>
      RegExp(r'\.(jpe?g|png|webp)(\?|$)', caseSensitive: false).hasMatch(url);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _kPrimary.withOpacity(0.3)),
        ),
        child: Row(children: [
          const SizedBox(width: 16),
          Icon(_isImage ? Icons.image_rounded : Icons.picture_as_pdf_rounded,
              color: _kPrimary, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('View Ticket',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: _kPrimary)),
                Text('Tap to open',
                    style: TextStyle(fontSize: 11, color: _kSubText)),
              ],
            ),
          ),
          const Icon(Icons.open_in_new_rounded, color: _kSubText, size: 18),
          const SizedBox(width: 16),
        ]),
      ),
    );
  }
}

// ── Confirmed state ───────────────────────────────────────────────────────────

class _ConfirmedState extends StatelessWidget {
  final String requestNumber;
  const _ConfirmedState({required this.requestNumber});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: _kGreen.withOpacity(0.12), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: _kGreen, size: 44),
            ),
            const SizedBox(height: 20),
            const Text('Travel Confirmed!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(requestNumber,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _kPrimary)),
            const SizedBox(height: 12),
            const Text(
              'Your travel has been recorded. The T&E team will process your expenses shortly.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _kSubText),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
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
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: _kText)),
      );
}
