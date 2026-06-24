// ClaimStatusScreen — rich status view for a single T&E claim.
// Shows a vertical timeline, expense breakdown, and attached bills.
// Polls every 60 s while the claim is pending/manager-approved.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:photo_view/photo_view.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/network/api_service.dart';
import '../../models/claim_detail_model.dart';
import '../../models/te_claim_model.dart';
import 'te_expense_widgets.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface = Colors.white;
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kText = Color(0xFF111827);
const Color _kSubText = Color(0xFF6B7280);
const Color _kGreen = Color(0xFF10B981);
const Color _kRed = Color(0xFFEF4444);
const Color _kAmber = Color(0xFFF59E0B);
const double _kRadius = 12;

final _moneyFmt = NumberFormat('#,##0.00', 'en_IN');
final _dtFmt = DateFormat('d MMM yyyy, h:mm a');

// ── Notifier ──────────────────────────────────────────────────────────────────

class _ClaimDetailNotifier extends ChangeNotifier {
  final String claimId;

  ClaimDetailModel? _data;
  bool _loading = true;
  String? _error;
  Timer? _pollTimer;
  bool _disposed = false;

  _ClaimDetailNotifier(this.claimId);

  ClaimDetailModel? get data => _data;
  bool get loading => _loading;
  String? get error => _error;

  void init() => load();

  Future<void> load() async {
    if (_disposed) return;
    if (_data == null) _setLoading(true);
    final res = await ApiService.getClaimDetail(claimId);
    if (_disposed) return;
    if (res['success'] == true && res['data'] is Map) {
      _data = ClaimDetailModel.fromJson(res['data'] as Map<String, dynamic>);
      _error = null;
      _loading = false;
      _schedulePoll();
    } else {
      _error = res['error']?.toString() ?? 'Failed to load claim';
      _loading = false;
    }
    notifyListeners();
  }

  Future<void> resubmit() async {
    if (_disposed) return;
    final res = await ApiService.resubmitClaim(claimId);
    if (_disposed) return;
    if (res['success'] == true) {
      await load();
    } else {
      _error = res['error']?.toString() ?? 'Resubmit failed';
      notifyListeners();
    }
  }

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }

  void _schedulePoll() {
    _pollTimer?.cancel();
    if (_data?.isPending ?? false) {
      _pollTimer = Timer.periodic(const Duration(seconds: 60), (_) => load());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _pollTimer?.cancel();
    super.dispose();
  }
}

// ── Screen ────────────────────────────────────────────────────────────────────

class ClaimStatusScreen extends StatefulWidget {
  final String claimId;
  const ClaimStatusScreen({super.key, required this.claimId});

  @override
  State<ClaimStatusScreen> createState() => _ClaimStatusScreenState();
}

class _ClaimStatusScreenState extends State<ClaimStatusScreen> {
  late final _ClaimDetailNotifier _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = _ClaimDetailNotifier(widget.claimId);
    _notifier.addListener(_rebuild);
    _notifier.init();
  }

  @override
  void dispose() {
    _notifier.removeListener(_rebuild);
    _notifier.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  // ── Share ──────────────────────────────────────────────────────────────────

  Future<void> _share() async {
    final d = _notifier.data;
    if (d == null) return;
    final buf = StringBuffer()
      ..writeln('T&E Claim #${d.id} — ${d.zone.label}')
      ..writeln('Date: ${d.dateRangeLabel}')
      ..writeln('Amount: ₹${_moneyFmt.format(d.totalAmount)}')
      ..writeln('Status: ${d.status.label}');
    if (d.destinationCity != null) buf.writeln('City: ${d.destinationCity}');
    if (d.travelMode != null) buf.writeln('Travel: ${d.travelMode}');
    buf.writeln();
    buf.writeln('Breakdown:');
    for (final c in d.components) {
      buf.writeln('  • ${c.label}: ₹${_moneyFmt.format(c.amount)}');
    }
    await Share.share(
      buf.toString(),
      subject: 'T&E Claim #${d.id}',
    );
  }

  // ── Resubmit ───────────────────────────────────────────────────────────────

  Future<void> _confirmResubmit() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Resubmit Claim?'),
        content: const Text('This will reset the claim to pending and re-enter it into the approval flow.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: _kAmber, foregroundColor: Colors.white),
            child: const Text('Resubmit'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _notifier.resubmit();
      if (mounted && _notifier.error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Claim resubmitted successfully.')),
        );
      }
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final data = _notifier.data;

    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        title: Text(
          data != null ? 'Claim #${data.id}' : 'Claim Detail',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _kText),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _kText),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (data != null)
            IconButton(
              icon: const Icon(Icons.share_outlined, color: _kText),
              tooltip: 'Share',
              onPressed: _share,
            ),
        ],
      ),
      body: _buildBody(data),
    );
  }

  Widget _buildBody(ClaimDetailModel? data) {
    if (_notifier.loading && data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_notifier.error != null && data == null) {
      return _ErrorRetry(message: _notifier.error!, onRetry: _notifier.load);
    }
    if (data == null) return const SizedBox.shrink();

    return RefreshIndicator(
      onRefresh: _notifier.load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(data: data),
          const SizedBox(height: 16),
          const _SectionHeader('Status Timeline'),
          _Timeline(events: data.timelineEvents),
          if (data.isRejected) ...[
            const SizedBox(height: 16),
            _RejectionBanner(
              remarks: data.rejectionRemarks,
              resubmittable: data.resubmittable,
              onResubmit: _confirmResubmit,
            ),
          ],
          if (data.components.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _SectionHeader('Expense Breakdown'),
            _BreakdownCard(components: data.components, total: data.totalAmount),
          ],
          if (data.attachments.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _SectionHeader('Attached Bills'),
            _AttachmentRow(attachments: data.attachments),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ── Summary card ──────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final ClaimDetailModel data;
  const _SummaryCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kBorder),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left accent bar
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: _kPrimary,
                borderRadius: BorderRadius.horizontal(left: Radius.circular(_kRadius)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      ZoneBadge(zone: data.zone),
                      const Spacer(),
                      StatusChip(status: data.status),
                    ]),
                    const SizedBox(height: 12),
                    Text(
                      '₹${_moneyFmt.format(data.totalAmount)}',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _kPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.dateRangeLabel,
                      style: const TextStyle(fontSize: 14, color: _kSubText),
                    ),
                    if (data.destinationCity != null) ...[
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.location_on_rounded, size: 14, color: _kSubText),
                        const SizedBox(width: 4),
                        Text(data.destinationCity!, style: const TextStyle(fontSize: 13, color: _kSubText)),
                      ]),
                    ],
                    if (data.travelMode != null) ...[
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.train_rounded, size: 14, color: _kSubText),
                        const SizedBox(width: 4),
                        Text(
                          data.travelMode!
                              .replaceAll('_', ' ')
                              .split(' ')
                              .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
                              .join(' '),
                          style: const TextStyle(fontSize: 13, color: _kSubText),
                        ),
                      ]),
                    ],
                    if (data.tourPlanName != null) ...[
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.map_outlined, size: 14, color: _kSubText),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(data.tourPlanName!, style: const TextStyle(fontSize: 13, color: _kSubText)),
                        ),
                      ]),
                    ],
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

// ── Section header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _kText)),
      );
}

// ── Timeline ──────────────────────────────────────────────────────────────────

class _Timeline extends StatelessWidget {
  final List<TimelineEvent> events;
  const _Timeline({required this.events});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: List.generate(events.length, (i) {
          return _TimelineStep(
            event: events[i],
            isLast: i == events.length - 1,
          );
        }),
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final TimelineEvent event;
  final bool isLast;
  const _TimelineStep({required this.event, required this.isLast});

  static const double _circleSize = 24;
  static const double _lineWidth = 2;

  Color get _lineColor => switch (event.status) {
        TimelineStatus.done => _kGreen,
        TimelineStatus.rejected => _kRed,
        TimelineStatus.pending => _kBorder,
      };

  Color get _circleColor => switch (event.status) {
        TimelineStatus.done => _kGreen,
        TimelineStatus.rejected => _kRed,
        TimelineStatus.pending => _kBorder,
      };

  IconData get _icon => switch (event.status) {
        TimelineStatus.done => Icons.check_rounded,
        TimelineStatus.rejected => Icons.close_rounded,
        TimelineStatus.pending => Icons.radio_button_unchecked_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final isPending = event.status == TimelineStatus.pending;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left: circle + connecting line
          SizedBox(
            width: _circleSize,
            child: Column(
              children: [
                // Circle
                Container(
                  width: _circleSize,
                  height: _circleSize,
                  decoration: BoxDecoration(
                    color: isPending ? _kSurface : _circleColor.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: _circleColor, width: isPending ? 1.5 : 0),
                  ),
                  child: Icon(_icon, size: 14, color: isPending ? _kBorder : _circleColor),
                ),
                // Line
                if (!isLast)
                  Expanded(
                    child: Center(
                      child: Container(width: _lineWidth, color: _lineColor),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Right: text
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(
                      event.title,
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isPending ? _kSubText : _kText),
                    ),
                    if (event.actorName != null) ...[
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '· ${event.actorName}',
                          style: const TextStyle(fontSize: 12, color: _kSubText),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ]),
                  if (event.timestamp != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      _dtFmt.format(event.timestamp!.toLocal()),
                      style: const TextStyle(fontSize: 11, color: _kSubText),
                    ),
                  ] else if (isPending) ...[
                    const SizedBox(height: 2),
                    Text('Waiting…',
                        style: TextStyle(fontSize: 11, color: _kSubText.withOpacity(0.7), fontStyle: FontStyle.italic)),
                  ],
                  if (event.remarks != null && event.remarks!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _kRed.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _kRed.withOpacity(0.2)),
                      ),
                      child: Text(event.remarks!, style: const TextStyle(fontSize: 12, color: _kRed)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Rejection banner ──────────────────────────────────────────────────────────

class _RejectionBanner extends StatelessWidget {
  final String? remarks;
  final bool resubmittable;
  final VoidCallback onResubmit;
  const _RejectionBanner({
    required this.remarks,
    required this.resubmittable,
    required this.onResubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kRed.withOpacity(0.06),
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kRed.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.cancel_rounded, color: _kRed, size: 18),
            SizedBox(width: 8),
            Text('Claim Rejected', style: TextStyle(fontWeight: FontWeight.w700, color: _kRed, fontSize: 14)),
          ]),
          if (remarks != null && remarks!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(remarks!, style: const TextStyle(fontSize: 13, color: _kText)),
          ],
          if (resubmittable) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onResubmit,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Edit & Resubmit'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _kAmber,
                side: const BorderSide(color: _kAmber),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Breakdown card ────────────────────────────────────────────────────────────

class _BreakdownCard extends StatelessWidget {
  final List<ExpenseComponent> components;
  final double total;
  const _BreakdownCard({required this.components, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(_kRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          ...components.map((c) => _ComponentRow(component: c)),
          const Divider(height: 1, color: _kBorder),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontWeight: FontWeight.w700, color: _kText)),
                Text(
                  '₹${_moneyFmt.format(total)}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: _kPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComponentRow extends StatelessWidget {
  final ExpenseComponent component;
  const _ComponentRow({required this.component});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(component.label, style: const TextStyle(fontSize: 13, color: _kText)),
          ),
          if (component.overLimit)
            const Padding(
              padding: EdgeInsets.only(right: 6),
              child: Icon(Icons.warning_amber_rounded, size: 14, color: _kAmber),
            ),
          Text(
            '₹${_moneyFmt.format(component.amount)}',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: component.overLimit ? _kAmber : _kText),
          ),
        ],
      ),
    );
  }
}

// ── Attachment row ────────────────────────────────────────────────────────────

class _AttachmentRow extends StatelessWidget {
  final List<ClaimAttachment> attachments;
  const _AttachmentRow({required this.attachments});

  void _open(BuildContext context, ClaimAttachment att) {
    if (att.isImage) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => _FullScreenImageViewer(url: att.url, label: att.label),
      ));
    } else {
      _launchPdf(att.url);
    }
  }

  Future<void> _launchPdf(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: attachments.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (ctx, i) {
          final att = attachments[i];
          return GestureDetector(
            onTap: () => _open(ctx, att),
            child: _AttachmentThumbnail(attachment: att),
          );
        },
      ),
    );
  }
}

class _AttachmentThumbnail extends StatelessWidget {
  final ClaimAttachment attachment;
  const _AttachmentThumbnail({required this.attachment});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 90,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: attachment.isImage
                  ? Image.network(
                      '${ApiService.baseUrl.replaceFirst('/api', '')}${attachment.url}',
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _PdfTile(label: attachment.label),
                    )
                  : _PdfTile(label: attachment.label),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            attachment.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: _kSubText),
          ),
        ],
      ),
    );
  }
}

class _PdfTile extends StatelessWidget {
  final String label;
  const _PdfTile({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.picture_as_pdf_rounded, color: _kRed, size: 28),
          SizedBox(height: 4),
          Text('PDF', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _kRed)),
        ],
      ),
    );
  }
}

// ── Full-screen image viewer ───────────────────────────────────────────────────

class _FullScreenImageViewer extends StatelessWidget {
  final String url;
  final String label;
  const _FullScreenImageViewer({required this.url, required this.label});

  @override
  Widget build(BuildContext context) {
    final fullUrl = '${ApiService.baseUrl.replaceFirst('/api', '')}$url';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(label, style: const TextStyle(fontSize: 14, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: Colors.white),
            tooltip: 'Open in browser',
            onPressed: () async {
              final uri = Uri.parse(fullUrl);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
        ],
      ),
      body: PhotoView(
        imageProvider: NetworkImage(fullUrl),
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 3,
        backgroundDecoration: const BoxDecoration(color: Colors.black),
        loadingBuilder: (_, __) => const Center(child: CircularProgressIndicator(color: Colors.white)),
      ),
    );
  }
}

// ── Error + retry ─────────────────────────────────────────────────────────────

class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: _kSubText),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _kSubText)),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
