// Phase 7 — DCR Approvals | Manager workflow
// Shared detail content reused across mobile, tablet, and web.
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/dcr_model.dart';
import 'widgets/dcr_status_chip.dart';

/// Full DCR detail — sections: header summary, tour plan, visit stats,
/// visits list, documents, approval history.
/// Used inside the mobile full-screen page, web slide-over, and tablet panel.
class DcrVisitDetailsView extends StatelessWidget {
  final DcrSubmission dcr;

  const DcrVisitDetailsView({super.key, required this.dcr});

  static final _dtFmt = DateFormat('d MMM yyyy, h:mm a');
  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(0),
      children: [
        _sectionHeader('Agent & Submission'),
        _agentCard(),
        if (dcr.rejectionRemarks != null) _rejectionCard(),
        _sectionHeader('Tour Plan'),
        _tourPlanCard(),
        _sectionHeader('Visit Summary'),
        _summaryStats(),
        if (dcr.visits.isNotEmpty) ...[
          _sectionHeader('Visit Details'),
          ...dcr.visits.asMap().entries.map((e) => _VisitCard(visit: e.value, index: e.key + 1)),
        ],
        if (dcr.documents.isNotEmpty) ...[
          _sectionHeader('Documents'),
          _documentGrid(),
        ],
        _sectionHeader('Approval History'),
        _approvalTimeline(),
        const SizedBox(height: 24),
      ],
    );
  }

  // ── Section header ────────────────────────────────────────────────

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        child: Text(
          title.toUpperCase(),
          style: AppTypography.caption.copyWith(
            color: AppColors.textTertiary,
            fontWeight: FontWeight.w700,
            fontSize: 11,
            letterSpacing: 0.6,
          ),
        ),
      );

  // ── Agent card ────────────────────────────────────────────────────

  Widget _agentCard() => _Card(
        child: Row(
          children: [
            _Avatar(initials: dcr.agentInitials, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dcr.agentName,
                    style: AppTypography.headline.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${dcr.agentUsername}',
                    style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      DcrStatusChip(status: dcr.status),
                      const SizedBox(width: 8),
                      if (dcr.submittedAt != null)
                        Text(
                          'Submitted ${_dtFmt.format(dcr.submittedAt!)}',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textTertiary,
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  // ── Rejection card ────────────────────────────────────────────────

  Widget _rejectionCard() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.danger.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.danger.withOpacity(0.25)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(CupertinoIcons.xmark_circle_fill, size: 16, color: AppColors.danger),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rejection Reason',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dcr.rejectionRemarks!,
                      style: AppTypography.caption.copyWith(color: AppColors.danger.withOpacity(0.85)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  // ── Tour plan card ────────────────────────────────────────────────

  Widget _tourPlanCard() => _Card(
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(CupertinoIcons.map_pin_ellipse, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dcr.tourPlanName ?? 'No tour plan linked',
                    style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (dcr.tourPlanCity != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      dcr.tourPlanCity!,
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );

  // ── Summary stats ─────────────────────────────────────────────────

  Widget _summaryStats() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
                child: _StatBox(
              value: '${dcr.totalVisits}',
              label: 'Total Visits',
              icon: CupertinoIcons.eye,
              color: AppColors.primary,
            )),
            const SizedBox(width: 8),
            Expanded(
                child: _StatBox(
              value: '${dcr.bloodBankCount}',
              label: 'Blood Banks',
              icon: CupertinoIcons.drop_fill,
              color: AppColors.danger,
            )),
            const SizedBox(width: 8),
            Expanded(
                child: _StatBox(
              value: '${dcr.hospitalCount}',
              label: 'Hospitals',
              icon: CupertinoIcons.heart_fill,
              color: AppColors.indigo,
            )),
            const SizedBox(width: 8),
            Expanded(
                child: _StatBox(
              value: '${dcr.clinicCount}',
              label: 'Other',
              icon: CupertinoIcons.building_2_fill,
              color: AppColors.appleGray,
            )),
          ],
        ),
      );

  // ── Documents grid ────────────────────────────────────────────────

  Widget _documentGrid() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: dcr.documents.map((doc) => _DocTile(doc: doc)).toList(),
        ),
      );

  // ── Approval timeline ─────────────────────────────────────────────

  Widget _approvalTimeline() {
    final mgrDone = dcr.managerStatus != DcrStatus.pending;
    final mgrIcon = dcr.managerStatus == DcrStatus.approved
        ? CupertinoIcons.checkmark_seal_fill
        : dcr.managerStatus == DcrStatus.rejected
            ? CupertinoIcons.xmark_circle_fill
            : CupertinoIcons.clock;
    final mgrDetail = mgrDone
        ? '${dcr.managerStatusByName ?? 'Manager'} — ${dcr.managerStatusAt != null ? _dtFmt.format(dcr.managerStatusAt!) : ''}'
        : 'Awaiting manager review';
    final caDone = dcr.caStatus != DcrStatus.pending;
    final caIcon = dcr.caStatus == DcrStatus.approved
        ? CupertinoIcons.checkmark_seal_fill
        : dcr.caStatus == DcrStatus.rejected
            ? CupertinoIcons.xmark_circle_fill
            : CupertinoIcons.briefcase;
    final caDetail = caDone
        ? '${dcr.caStatusByName ?? 'CA'} — ${dcr.caStatusAt != null ? _dtFmt.format(dcr.caStatusAt!) : ''}'
        : dcr.managerStatus == DcrStatus.approved
            ? 'Awaiting CA review'
            : 'Pending manager approval first';

    return _Card(
      child: Column(
        children: [
          _TimelineRow(
            icon: CupertinoIcons.paperplane_fill,
            color: AppColors.primary,
            label: 'Submitted',
            detail: dcr.submittedAt != null ? _dtFmt.format(dcr.submittedAt!) : _dateFmt.format(dcr.submissionDate),
            isDone: true,
          ),
          _TimelineDivider(),
          _TimelineRow(
            icon: mgrIcon,
            color: dcr.managerStatus.color,
            label: 'MGR: ${dcr.managerStatus.label.toUpperCase()}',
            detail: mgrDetail,
            isDone: mgrDone,
            remarks: mgrDone ? dcr.managerRemarks : null,
          ),
          _TimelineDivider(),
          _TimelineRow(
            icon: caIcon,
            color: caDone ? dcr.caStatus.color : AppColors.textTertiary,
            label: 'CA: ${dcr.caStatus.label.toUpperCase()}',
            detail: caDetail,
            isDone: caDone,
            remarks: caDone ? dcr.caRemarks : null,
          ),
        ],
      ),
    );
  }
}

// ── Private sub-widgets ───────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.separator, width: 0.5),
          ),
          child: child,
        ),
      );
}

class _Avatar extends StatelessWidget {
  final String initials;
  final double size;
  const _Avatar({required this.initials, required this.size});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: AppColors.gradientBlueIndigo,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(size / 2),
        ),
        child: Center(
          child: Text(
            initials,
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: size * 0.38,
              fontWeight: FontWeight.w700,
              color: CupertinoColors.white,
            ),
          ),
        ),
      );
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  const _StatBox({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTypography.title3.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
}

class _VisitCard extends StatelessWidget {
  final DcrVisit visit;
  final int index;
  const _VisitCard({required this.visit, required this.index});

  static final _dateFmt = DateFormat('d MMM yyyy');
  static final _currencyFmt = NumberFormat.currency(symbol: '₹', decimalDigits: 2);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.separator, width: 0.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Icon + Name + Type
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: visit.typeColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(visit.icon, size: 16, color: visit.typeColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          visit.facilityName ?? 'Unknown Facility',
                          style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w700, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (visit.contactPerson != null)
                          Text(
                            visit.contactPerson!,
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: visit.typeColor.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      visit.typeLabel,
                      style: AppTypography.caption.copyWith(
                        color: visit.typeColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),

              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Container(height: 0.5, color: AppColors.separator),
              ),

              // Basic Details (Date, Time, Outcome)
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  if (visit.visitDate != null) _DetailItem(CupertinoIcons.calendar, _dateFmt.format(visit.visitDate!)),
                  if (visit.visitTime != null) _DetailItem(CupertinoIcons.clock, visit.visitTime!),
                  if (visit.collectionTime != null)
                    _DetailItem(CupertinoIcons.clock, 'Collected: ${visit.collectionTime!}', AppColors.success),
                  if (visit.outcome != null)
                    _DetailItem(CupertinoIcons.checkmark_circle, visit.outcome!, AppColors.success),
                ],
              ),

              // Collection & Inventory Section
              if (visit.unitsCollected > 0 ||
                  (visit.numberOfBoxes ?? 0) > 0 ||
                  (visit.numberOfUnits ?? 0) > 0 ||
                  (visit.wholeBloodUnits ?? 0) > 0) ...[
                const SizedBox(height: 16),
                _SubHeader('Collection & Inventory'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 20,
                  runSpacing: 10,
                  children: [
                    if (visit.unitsCollected > 0)
                      _DetailLabelItem('Collected', '${visit.unitsCollected} units', AppColors.danger),
                    if (visit.quantityCollected != null)
                      _DetailLabelItem('Qty Collected', '${visit.quantityCollected}', AppColors.primary),
                    if (visit.remainingQuantity != null)
                      _DetailLabelItem('Remaining', '${visit.remainingQuantity}', AppColors.textSecondary),
                    if (visit.numberOfBoxes != null && visit.numberOfBoxes! > 0)
                      _DetailLabelItem('Boxes', '${visit.numberOfBoxes}', AppColors.indigo),
                    if (visit.numberOfUnits != null && visit.numberOfUnits! > 0)
                      _DetailLabelItem('Units', '${visit.numberOfUnits}', AppColors.purple),
                    if (visit.numberOfLitres != null && visit.numberOfLitres! > 0)
                      _DetailLabelItem('Litres', '${visit.numberOfLitres!.toStringAsFixed(1)}L', AppColors.teal),
                  ],
                ),

                // Blood Unit Breakdown with Total
                if ((visit.wholeBloodUnits ?? 0) > 0 ||
                    (visit.plateletsUnits ?? 0) > 0 ||
                    (visit.plasmaUnits ?? 0) > 0 ||
                    (visit.packedRbcUnits ?? 0) > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          if ((visit.wholeBloodUnits ?? 0) > 0)
                            _MiniStat('Whole Blood', '${visit.wholeBloodUnits}', AppColors.appleRed),
                          if ((visit.plateletsUnits ?? 0) > 0)
                            _MiniStat('Platelets', '${visit.plateletsUnits}', AppColors.appleOrange),
                          if ((visit.plasmaUnits ?? 0) > 0) _MiniStat('Plasma', '${visit.plasmaUnits}', AppColors.teal),
                          if ((visit.packedRbcUnits ?? 0) > 0)
                            _MiniStat('Packed RBC', '${visit.packedRbcUnits}', AppColors.applePurple),
                        ],
                      ),
                      if ((visit.totalUnits ?? 0) > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primary, width: 1.5),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'TOTAL',
                                style: AppTypography.caption.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                '${visit.totalUnits}',
                                style: AppTypography.subheadline.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],

              // Pricing Section
              if (visit.totalInvoicePrice != null || visit.price != null || visit.totalPlasmaValue != null) ...[
                const SizedBox(height: 16),
                _SubHeader('Pricing & Invoicing'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 20,
                  runSpacing: 10,
                  children: [
                    if (visit.price != null && visit.price! > 0)
                      _DetailLabelItem('Price', _currencyFmt.format(visit.price), AppColors.textPrimary),
                    if (visit.invoicePricePerUnit != null && visit.invoicePricePerUnit! > 0)
                      _DetailLabelItem(
                          'Price/Unit', _currencyFmt.format(visit.invoicePricePerUnit), AppColors.textPrimary),
                    if (visit.totalInvoicePrice != null && visit.totalInvoicePrice! > 0)
                      _DetailLabelItem('Total Invoice', _currencyFmt.format(visit.totalInvoicePrice), AppColors.success,
                          isBold: true),
                    if (visit.totalPlasmaValue != null && visit.totalPlasmaValue! > 0)
                      _DetailLabelItem(
                          'Plasma Value', _currencyFmt.format(visit.totalPlasmaValue), AppColors.appleOrange,
                          isBold: true),
                    if (visit.includeGst == true || (visit.gstPercent ?? 0) > 0 || (visit.sourcingGstPercent ?? 0) > 0)
                      _Tag('GST: ${visit.gstPercent ?? visit.sourcingGstPercent ?? 18}%', AppColors.indigo),
                  ],
                ),
                if ((visit.partAInvoicePrice ?? 0) > 0 ||
                    (visit.partBInvoicePrice ?? 0) > 0 ||
                    (visit.partCInvoicePrice ?? 0) > 0) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    children: [
                      if ((visit.partAInvoicePrice ?? 0) > 0)
                        _MiniStat('Part-A', _currencyFmt.format(visit.partAInvoicePrice)),
                      if ((visit.partBInvoicePrice ?? 0) > 0)
                        _MiniStat('Part-B', _currencyFmt.format(visit.partBInvoicePrice)),
                      if ((visit.partCInvoicePrice ?? 0) > 0)
                        _MiniStat('Part-C', _currencyFmt.format(visit.partCInvoicePrice)),
                    ],
                  ),
                ],
              ],

              // Sourcing & Donor Activity Section
              if (visit.contactPhoneSourcing != null ||
                  (visit.newDonorsRegistered ?? 0) > 0 ||
                  (visit.donorFollowups ?? 0) > 0) ...[
                const SizedBox(height: 16),
                _SubHeader('Sourcing & Donor Activity'),
                const SizedBox(height: 8),
                if (visit.contactPhoneSourcing != null)
                  _RowItem(CupertinoIcons.phone, 'Phone', visit.contactPhoneSourcing!),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    if ((visit.newDonorsRegistered ?? 0) > 0)
                      _DetailLabelItem('New Donors', '${visit.newDonorsRegistered}', AppColors.teal),
                    if ((visit.repeatDonors ?? 0) > 0)
                      _DetailLabelItem('Repeat Donors', '${visit.repeatDonors}', AppColors.teal),
                    if ((visit.donorFollowups ?? 0) > 0)
                      _DetailLabelItem('Follow-ups', '${visit.donorFollowups}', AppColors.indigo),
                  ],
                ),
              ],

              // Logistics & Warehouse Section
              if (visit.warehouseName != null ||
                  visit.differentTransport == true ||
                  visit.gpsLat != null ||
                  visit.courierName != null) ...[
                const SizedBox(height: 16),
                _SubHeader('Logistics & Location'),
                const SizedBox(height: 8),
                Column(
                  children: [
                    if (visit.warehouseName != null)
                      _RowItem(CupertinoIcons.building_2_fill, 'Warehouse', visit.warehouseName!),
                    if (visit.courierName != null) _RowItem(CupertinoIcons.bus, 'Courier', visit.courierName!),
                    if (visit.transportMode != null)
                      _RowItem(CupertinoIcons.car_fill, 'Transport', visit.transportMode!),
                    if (visit.differentTransport == true)
                      const _RowItem(CupertinoIcons.bus, 'Transport', 'Different transport used', AppColors.warning),
                    if (visit.gpsLat != null && visit.gpsLng != null)
                      _RowItem(CupertinoIcons.location, 'Location',
                          '${visit.gpsLat!.toStringAsFixed(4)}, ${visit.gpsLng!.toStringAsFixed(4)}'),
                  ],
                ),
              ],

              // Notes Section
              if (visit.notes != null && visit.notes!.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SubHeader('Notes'),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.systemBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.separator.withOpacity(0.5)),
                  ),
                  child: Text(
                    visit.notes!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
}

class _SubHeader extends StatelessWidget {
  final String title;
  const _SubHeader(this.title);

  @override
  Widget build(BuildContext context) => Text(
        title.toUpperCase(),
        style: AppTypography.caption.copyWith(
          color: AppColors.textTertiary,
          fontWeight: FontWeight.w800,
          fontSize: 10,
          letterSpacing: 0.8,
        ),
      );
}

class _DetailLabelItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isBold;

  const _DetailLabelItem(this.label, this.value, this.color, {this.isBold = false});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: AppColors.textTertiary,
              fontSize: 10,
            ),
          ),
          Text(
            value,
            style: AppTypography.subheadline.copyWith(
              color: color,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      );
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;
  const _MiniStat(this.label, this.value, [this.color]);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: (color ?? AppColors.textPrimary).withOpacity(0.05),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: (color ?? AppColors.separator).withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$label: ', style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.textTertiary)),
            Text(value, style: AppTypography.caption.copyWith(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      );
}

class _RowItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? color;

  const _RowItem(this.icon, this.label, this.value, [this.color]);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Icon(icon, size: 14, color: color ?? AppColors.textTertiary),
            const SizedBox(width: 8),
            Text('$label: ', style: AppTypography.caption.copyWith(color: AppColors.textSecondary, fontSize: 12)),
            Expanded(
              child: Text(
                value,
                style: AppTypography.caption.copyWith(
                  color: color ?? AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;
  const _Tag(this.label, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: 0.5,
          ),
        ),
      );
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
  const _DetailItem(this.icon, this.label, [this.color]);

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: (color ?? AppColors.textSecondary).withOpacity(0.8)),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.caption.copyWith(color: color ?? AppColors.textSecondary, fontSize: 12),
          ),
        ],
      );
}

class _DocTile extends StatelessWidget {
  final DcrDocument doc;
  const _DocTile({required this.doc});

  @override
  Widget build(BuildContext context) => Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.systemBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.separator),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(CupertinoIcons.doc, size: 24, color: AppColors.primary),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                doc.fileName ?? 'File',
                style: AppTypography.caption.copyWith(fontSize: 10),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      );
}

class _TimelineRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String detail;
  final bool isDone;
  final String? remarks;

  const _TimelineRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.detail,
    required this.isDone,
    this.remarks,
  });

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isDone ? color.withOpacity(0.12) : AppColors.systemBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDone ? color.withOpacity(0.3) : AppColors.separator,
              ),
            ),
            child: Icon(icon, size: 14, color: isDone ? color : AppColors.textTertiary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.subheadline.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isDone ? AppColors.textPrimary : AppColors.textTertiary,
                    fontSize: 13,
                  ),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                if (remarks != null && remarks!.isNotEmpty)
                  Text(
                    'Remarks: $remarks',
                    style: AppTypography.caption.copyWith(
                      color: color.withOpacity(0.8),
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
}

class _TimelineDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 15, top: 4, bottom: 4),
        child: Container(
          width: 2,
          height: 16,
          color: AppColors.separator,
        ),
      );
}
