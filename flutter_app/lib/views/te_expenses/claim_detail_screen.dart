// ClaimDetailScreen — full detail view for a single T&E claim.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/te_claim_model.dart';
import 'te_expense_widgets.dart';

const Color _kPrimary    = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface    = Colors.white;
const Color _kBorder     = Color(0xFFE5E7EB);
const Color _kText       = Color(0xFF111827);
const Color _kSubText    = Color(0xFF6B7280);
const Color _kRed        = Color(0xFFEF4444);
const double _kRadius    = 8;

class ClaimDetailScreen extends StatelessWidget {
  final TeClaimModel claim;
  const ClaimDetailScreen({super.key, required this.claim});

  @override
  Widget build(BuildContext context) {
    final tt  = Theme.of(context).textTheme;
    final fmt = NumberFormat('#,##0.00', 'en_IN');

    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _kText,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Claim #${claim.id}',
          style: tt.titleMedium?.copyWith(color: _kText, fontWeight: FontWeight.w700),
        ),
        actions: [
          StatusChip(status: claim.status),
          const SizedBox(width: 12),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header card ───────────────────────────────────────────────────
            _DetailCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ZoneBadge(zone: claim.zone),
                      const Spacer(),
                      Text(
                        claim.formattedDate,
                        style: tt.bodySmall?.copyWith(color: _kSubText),
                      ),
                    ],
                  ),
                  if (claim.description != null &&
                      claim.description!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      claim.description!,
                      style: tt.bodyMedium?.copyWith(color: _kText, height: 1.5),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Claim Amount',
                          style: TextStyle(
                              fontSize: 14,
                              color: _kSubText,
                              fontWeight: FontWeight.w500)),
                      Text(
                        '₹${fmt.format(claim.amount)}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: _kPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Expense breakdown ─────────────────────────────────────────────
            const _SectionLabel(label: 'Expense Breakdown'),
            const SizedBox(height: 8),
            _DetailCard(
              child: Column(
                children: [
                  if (claim.food > 0)
                    _LineItem(label: 'Food & Beverages', amount: claim.food,
                        fmt: fmt, icon: Icons.restaurant_rounded),
                  if (claim.convention > 0)
                    _LineItem(label: 'Convention', amount: claim.convention,
                        fmt: fmt, icon: Icons.groups_rounded),
                  if (claim.telFax > 0)
                    _LineItem(label: 'Tel / Fax', amount: claim.telFax,
                        fmt: fmt, icon: Icons.phone_rounded),
                  if (claim.lodging > 0)
                    _LineItem(label: 'Lodging', amount: claim.lodging,
                        fmt: fmt, icon: Icons.bed_rounded),
                  if (claim.sundry > 0)
                    _LineItem(label: 'Sundry', amount: claim.sundry,
                        fmt: fmt, icon: Icons.receipt_rounded),
                  if (!_hasBreakdown)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text('No breakdown available',
                          style: tt.bodySmall?.copyWith(color: _kSubText)),
                    ),
                  const Divider(height: 1, thickness: 0.5, color: _kBorder),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total',
                          style: tt.titleSmall?.copyWith(
                              color: _kText, fontWeight: FontWeight.w700)),
                      Text('₹${fmt.format(claim.amount)}',
                          style: tt.titleSmall?.copyWith(
                              color: _kPrimary, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── Meta details ──────────────────────────────────────────────────
            const _SectionLabel(label: 'Details'),
            const SizedBox(height: 8),
            _DetailCard(
              child: Column(
                children: [
                  _MetaRow(label: 'Claim Date',    value: claim.formattedDate),
                  _MetaRow(label: 'Zone',          value: claim.zone.label),
                  _MetaRow(label: 'Status',        value: claim.status.label),
                  _MetaRow(label: 'Bill Attached', value: claim.billAvailable ? 'Yes' : 'No'),
                  if (claim.tourPlanName != null)
                    _MetaRow(label: 'Tour Plan',   value: claim.tourPlanName!),
                  if (claim.approvedByName != null)
                    _MetaRow(label: 'Approved By', value: claim.approvedByName!),
                  if (claim.approvedAt != null)
                    _MetaRow(
                      label: 'Approved At',
                      value: DateFormat('d MMM yyyy, HH:mm')
                          .format(claim.approvedAt!.toLocal()),
                    ),
                ],
              ),
            ),

            // ── Rejection remark ──────────────────────────────────────────────
            if (claim.isRejected && claim.rejectionRemarks != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(_kRadius),
                  border: Border.all(color: _kRed.withOpacity(0.25)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 20, color: _kRed),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Rejection Reason',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _kRed)),
                          const SizedBox(height: 4),
                          Text(claim.rejectionRemarks!,
                              style: const TextStyle(
                                  fontSize: 13, color: _kRed, height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  bool get _hasBreakdown =>
      claim.food > 0 || claim.convention > 0 ||
      claim.telFax > 0 || claim.lodging > 0 || claim.sundry > 0;
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _DetailCard extends StatelessWidget {
  final Widget child;
  const _DetailCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: child,
      );
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: _kText, fontWeight: FontWeight.w700),
      );
}

class _LineItem extends StatelessWidget {
  final String       label;
  final double       amount;
  final NumberFormat fmt;
  final IconData     icon;

  const _LineItem({
    required this.label,
    required this.amount,
    required this.fmt,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: _kPrimary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: _kPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: _kText, fontWeight: FontWeight.w500)),
            ),
            Text('₹${fmt.format(amount)}',
                style: const TextStyle(
                    fontSize: 14, color: _kText, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 13, color: _kSubText, fontWeight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(value,
                  style: const TextStyle(
                      fontSize: 13, color: _kText, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
