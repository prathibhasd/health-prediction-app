import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors, Divider;
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../models/tour_plan_model.dart';
import 'update_visit_report_page.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _kGrad1 = Color(0xFF0F4C81);
const _kGrad2 = Color(0xFF1E6FB9);
const _kLabel = Color(0xFF6B7280);
const _kValue = Color(0xFF111827);
const _kCard = Color(0xFFF8F9FB);
const _kDivide = Color(0xFFE5E7EB);

/// Full-screen "View Visits — Collection Information" page.
/// Shows all fields immediately as static values from [TourPlanModel].
/// Fields not available in the plan show 'N/A'.
///
/// Set [showEditButton] to true after a DCR has been submitted so the user
/// can navigate back to the update form to make corrections.
class ViewVisitCollectionPage extends StatefulWidget {
  final TourPlanModel plan;
  final DateTime date;
  final bool showEditButton;
  final Map<String, dynamic>? reportData;

  const ViewVisitCollectionPage({
    super.key,
    required this.plan,
    required this.date,
    this.showEditButton = false,
    this.reportData,
  });

  @override
  State<ViewVisitCollectionPage> createState() => _ViewVisitCollectionPageState();
}

class _ViewVisitCollectionPageState extends State<ViewVisitCollectionPage> {
  void _onEdit(BuildContext context) {
    Navigator.of(context)
        .push(CupertinoPageRoute<bool>(
      builder: (_) => UpdateVisitReportPage(
        plan: widget.plan,
        date: widget.date,
      ),
    ))
        .then((saved) {
      if (saved == true && mounted) {
        // Form submission was successful, navigate back to parent with success indicator
        Navigator.of(context).pop(true);
      }
    });
  }

  bool get _isWeb {
    final width = WidgetsBinding.instance.platformDispatcher.views.first.physicalSize.width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    return width >= 768;
  }

  String _val(String? v) => (v == null || v.isEmpty) ? 'N/A' : v;

  String get _planTypeLabel {
    switch (widget.plan.type) {
      case TourPlanType.collection:
        return 'Collection';
      case TourPlanType.sourcing:
        return 'Sourcing';
      case TourPlanType.both:
        return 'Collection + Sourcing';
    }
  }

  (String, Color) get _statusAttrs {
    switch (widget.plan.status) {
      case TourPlanStatus.pending:
        return ('Pending', const Color(0xFFFFBF00));
      case TourPlanStatus.submitted:
        return ('Submitted', const Color(0xFFFF3B30));
      case TourPlanStatus.accepted:
      case TourPlanStatus.approved:
        return ('Accepted', const Color(0xFF34C759));
      case TourPlanStatus.rejected:
        return ('Rejected', const Color(0xFFFF3B30));
      case TourPlanStatus.cancelled:
        return ('Cancelled', _kLabel);
      case TourPlanStatus.draft:
        return ('Draft', _kLabel);
      case TourPlanStatus.editRequested:
        return ('Edit Requested', const Color(0xFFFF9500));
      case TourPlanStatus.collectionRequested:
        return ('Collection Requested', const Color(0xFF5856D6));
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      child: _isWeb ? _webLayout(context) : _mobileLayout(context),
    );
  }

  // ── Mobile full-screen layout ─────────────────────────────────────────────

  Widget _mobileLayout(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _GradientHeaderDelegate(
            title: 'Collection Information',
            subtitle: widget.plan.bloodBankName.isNotEmpty ? widget.plan.bloodBankName : widget.plan.city,
            onBack: () => Navigator.of(context).pop(),
            onEdit: widget.showEditButton ? () => _onEdit(context) : null,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
          sliver: SliverList(
            delegate: SliverChildListDelegate(_buildCards(isWeb: false)),
          ),
        ),
      ],
    );
  }

  // ── Web centered modal layout ─────────────────────────────────────────────

  Widget _webLayout(BuildContext context) {
    return Stack(
      children: [
        Container(color: Colors.black.withOpacity(0.35)),
        Center(
          child: Container(
            width: 660,
            margin: const EdgeInsets.symmetric(vertical: 32),
            decoration: BoxDecoration(
              color: AppColors.systemBackground,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 40,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            clipBehavior: Clip.hardEdge,
            child: Column(
              children: [
                _WebHeader(
                  title: 'Collection Information',
                  subtitle: widget.plan.bloodBankName.isNotEmpty ? widget.plan.bloodBankName : widget.plan.city,
                  onBack: () => Navigator.of(context).pop(),
                  onEdit: widget.showEditButton ? () => _onEdit(context) : null,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    children: _buildCards(isWeb: true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Cards ─────────────────────────────────────────────────────────────────

  List<Widget> _buildCards({required bool isWeb}) {
    final dateLabel = DateFormat('d MMM yyyy').format(widget.plan.date);
    final (statusLabel, statusColor) = _statusAttrs;

    return [
      // ── Plan Information ──────────────────────────────────────────────────
      _InfoCard(
        icon: CupertinoIcons.building_2_fill,
        title: 'Plan Information',
        accent: _kGrad1,
        isWeb: isWeb,
        rows: [
          _Row('Blood Bank', _val(widget.plan.bloodBankName)),
          _Row('City', _val(widget.plan.city)),
          _Row('Visit Type', _planTypeLabel),
          _Row('Plan Date', dateLabel),
          _Row('Planned Quantity', widget.plan.quantity != null ? '${widget.plan.quantity} bags' : 'N/A'),
          _Row('Visit Time', _val(widget.plan.visitTime)),
          _Row('Remarks', _val(widget.plan.remarks)),
        ],
      ),
      const SizedBox(height: 14),

      // ── Status ────────────────────────────────────────────────────────────
      _InfoCard(
        icon: CupertinoIcons.checkmark_seal_fill,
        title: 'Plan Status',
        accent: statusColor,
        isWeb: isWeb,
        rows: [
          _Row('Status', statusLabel, badge: _StatusBadge(label: statusLabel, color: statusColor)),
          _Row('Agent Name', _val(widget.plan.agentName)),
          _Row('Employee ID', _val(widget.plan.agentEmployeeId)),
          _Row('Role', _val(widget.plan.agentRole)),
        ],
      ),
      const SizedBox(height: 14),

      // ── Collection Details ────────────────────────────────────────────────
      _InfoCard(
        icon: CupertinoIcons.drop_fill,
        title: 'Collection Details',
        accent: const Color(0xFF34C759),
        isWeb: isWeb,
        rows: [
          _Row('Whole Blood Units', _val(widget.reportData?['whole_blood_units']?.toString())),
          _Row('Platelets Units', _val(widget.reportData?['platelets_units']?.toString())),
          _Row('Plasma Units', _val(widget.reportData?['plasma_units']?.toString())),
          _Row('Packed RBC Units', _val(widget.reportData?['packed_rbc_units']?.toString())),
          _Row('Invoice Price / Unit', widget.reportData?['invoice_price_per_unit'] != null ? '₹ ${widget.reportData?['invoice_price_per_unit']}' : 'N/A'),
          _Row('GST Percent', widget.reportData?['gst_percent'] != null ? '${widget.reportData?['gst_percent']}%' : 'N/A'),
          _Row('Part-A Invoice', widget.reportData?['part_a_invoice_price'] != null ? '₹ ${widget.reportData?['part_a_invoice_price']}' : 'N/A'),
          _Row('Part-B Invoice', widget.reportData?['part_b_invoice_price'] != null ? '₹ ${widget.reportData?['part_b_invoice_price']}' : 'N/A'),
          _Row('Part-C Invoice', widget.reportData?['part_c_invoice_price'] != null ? '₹ ${widget.reportData?['part_c_invoice_price']}' : 'N/A'),
          _Row('Total Invoice Price', widget.reportData?['total_invoice_price'] != null ? '₹ ${widget.reportData?['total_invoice_price']}' : 'N/A'),
        ],
      ),
      const SizedBox(height: 14),

      // ── Inventory ─────────────────────────────────────────────────────────
      _InfoCard(
        icon: CupertinoIcons.cube_box_fill,
        title: 'Inventory',
        accent: const Color(0xFFFF9500),
        isWeb: isWeb,
        rows: [
          _Row('Number of Boxes', _val(widget.reportData?['boxes_count']?.toString())),
          _Row('New Donors', _val(widget.reportData?['new_donors_registered']?.toString())),
          _Row('Repeat Donors', _val(widget.reportData?['repeat_donors']?.toString())),
          _Row('Donor Follow-ups', _val(widget.reportData?['donor_followups']?.toString())),
        ],
      ),
      const SizedBox(height: 14),

      // ── Sourcing Details (if any) ─────────────────────────────────────────
      if (widget.reportData?['contact_person'] != null || widget.reportData?['litres_collected'] != null) ...[
        _InfoCard(
          icon: CupertinoIcons.person_3_fill,
          title: 'Sourcing Details',
          accent: AppColors.appleOrange,
          isWeb: isWeb,
          rows: [
            _Row('Contact Person', _val(widget.reportData?['contact_person'])),
            _Row('Contact Phone', _val(widget.reportData?['contact_phone'])),
            _Row('Litres Collected', widget.reportData?['litres_collected'] != null ? '${widget.reportData?['litres_collected']} L' : 'N/A'),
            _Row('Plasma Price', widget.reportData?['plasma_price'] != null ? '₹ ${widget.reportData?['plasma_price']}' : 'N/A'),
            _Row('Total Plasma Value', widget.reportData?['total_plasma_value'] != null ? '₹ ${widget.reportData?['total_plasma_value']}' : 'N/A'),
          ],
        ),
        const SizedBox(height: 14),
      ],

      // ── Logistics ─────────────────────────────────────────────────────────
      _InfoCard(
        icon: CupertinoIcons.car_fill,
        title: 'Logistics',
        accent: const Color(0xFF5856D6),
        isWeb: isWeb,
        rows: [
          _Row('Warehouse', _val(widget.reportData?['warehouse_name'])),
          _Row('Courier / Partner', _val(widget.reportData?['courier_name'])),
          _Row('Transport Mode', _val(widget.reportData?['transport_mode'])),
          _Row('Report Date', widget.reportData?['report_date'] != null ? DateFormat('d MMM yyyy').format(DateTime.parse(widget.reportData?['report_date'])) : 'N/A'),
        ],
      ),
      const SizedBox(height: 14),

      // ── Pending Documents ─────────────────────────────────────────────────
      if (widget.plan.pendingDocuments.isNotEmpty) ...[
        _PendingDocsCard(docs: widget.plan.pendingDocuments),
        const SizedBox(height: 14),
      ],
    ];
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  GRADIENT HEADER — mobile (SliverPersistentHeader)
// ═══════════════════════════════════════════════════════════════════════════

class _GradientHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final VoidCallback? onEdit;

  const _GradientHeaderDelegate({
    required this.title,
    required this.subtitle,
    required this.onBack,
    this.onEdit,
  });

  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 114;

  @override
  bool shouldRebuild(_GradientHeaderDelegate old) =>
      old.title != title || old.subtitle != subtitle || old.onEdit != onEdit;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kGrad1, _kGrad2],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Back button — left
            Positioned(
              left: 4,
              top: 0,
              bottom: 0,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                onPressed: onBack,
                child: const Icon(CupertinoIcons.chevron_left, color: Colors.white, size: 20),
              ),
            ),

            // Edit button — right (shown only when onEdit is provided)
            if (onEdit != null)
              Positioned(
                right: 8,
                top: 0,
                bottom: 0,
                child: CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onPressed: onEdit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.40)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.pencil, color: Colors.white, size: 13),
                        SizedBox(width: 5),
                        Text(
                          'Edit',
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Centered title + subtitle
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (t < 0.7) ...[
                    const SizedBox(height: 4),
                    Opacity(
                      opacity: (1 - t / 0.7).clamp(0.0, 1.0),
                      child: Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Compact web header ────────────────────────────────────────────────────────

class _WebHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final VoidCallback? onEdit;

  const _WebHeader({
    required this.title,
    required this.subtitle,
    required this.onBack,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kGrad1, _kGrad2],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: onBack,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(CupertinoIcons.chevron_left, color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 12),

          // Title + subtitle
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Edit button (shown only when onEdit is provided)
          if (onEdit != null) ...[
            const SizedBox(width: 10),
            GestureDetector(
              onTap: onEdit,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.40)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.pencil, color: Colors.white, size: 13),
                    SizedBox(width: 6),
                    Text(
                      'Edit',
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  INFO CARD
// ═══════════════════════════════════════════════════════════════════════════

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color accent;
  final List<_Row> rows;
  final bool isWeb;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.accent,
    required this.rows,
    required this.isWeb,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: _kDivide),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.06),
              border: Border(
                bottom: BorderSide(color: accent.withOpacity(0.15)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: accent),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _kValue,
                  ),
                ),
              ],
            ),
          ),
          // Rows
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: isWeb ? _twoColumnGrid() : _singleColumnList(),
          ),
        ],
      ),
    );
  }

  Widget _singleColumnList() {
    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          _RowWidget(row: rows[i]),
          if (i < rows.length - 1) const Divider(height: 1, color: _kDivide),
        ],
      ],
    );
  }

  Widget _twoColumnGrid() {
    final pairs = <List<_Row>>[];
    for (var i = 0; i < rows.length; i += 2) {
      pairs.add([
        rows[i],
        if (i + 1 < rows.length) rows[i + 1],
      ]);
    }
    return Column(
      children: [
        for (int p = 0; p < pairs.length; p++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _RowWidget(row: pairs[p][0])),
              if (pairs[p].length > 1) ...[
                Container(width: 1, height: 44, color: _kDivide, margin: const EdgeInsets.symmetric(horizontal: 12)),
                Expanded(child: _RowWidget(row: pairs[p][1])),
              ],
            ],
          ),
          if (p < pairs.length - 1) const Divider(height: 1, color: _kDivide),
        ],
      ],
    );
  }
}

// ─── Row data model ───────────────────────────────────────────────────────────

class _Row {
  final String label;
  final String value;
  final Widget? badge;

  const _Row(this.label, this.value, {this.badge});
}

// ─── Row widget ───────────────────────────────────────────────────────────────

class _RowWidget extends StatelessWidget {
  final _Row row;
  const _RowWidget({required this.row});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.label,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: _kLabel,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 3),
          row.badge ??
              Text(
                row.value,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _kValue,
                ),
              ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  STATUS BADGE
// ═══════════════════════════════════════════════════════════════════════════

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  PENDING DOCS CARD
// ═══════════════════════════════════════════════════════════════════════════

class _PendingDocsCard extends StatelessWidget {
  final List<PendingDocumentModel> docs;
  const _PendingDocsCard({required this.docs});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.appleOrange.withOpacity(0.25)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(CupertinoIcons.exclamationmark_triangle_fill, size: 14, color: AppColors.appleOrange),
              SizedBox(width: 8),
              Text(
                'Pending Documents',
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _kValue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: docs
                .map((d) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.appleOrange.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.appleOrange.withOpacity(0.25)),
                      ),
                      child: Text(
                        d.name,
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 12,
                          color: AppColors.appleOrange,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}
