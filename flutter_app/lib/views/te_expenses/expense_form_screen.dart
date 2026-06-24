// ExpenseFormScreen — step 2: enter expense amounts and submit a T&E claim.
// Receives claimDate, zone, and optional entitlement from DateZonePickerScreen.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../../models/te_claim_model.dart';
import '../../models/entitlement_model.dart';
import '../../core/network/api_service.dart';
import 'te_expense_widgets.dart';

const Color _kPrimary = Color(0xFF1A56DB);
const Color _kBackground = Color(0xFFF5F7FA);
const Color _kSurface = Colors.white;
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kText = Color(0xFF111827);
const Color _kSubText = Color(0xFF6B7280);
const Color _kRed = Color(0xFFEF4444);
const Color _kGreen = Color(0xFF10B981);
const double _kRadius = 12;

// ── GST Validation Helper ─────────────────────────────────────────────────

/// Validates Indian GST number format
/// GST format: ^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}$
bool isValidGST(String gstNumber) {
  if (gstNumber.isEmpty) return false;
  final regex = RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z]{1}[A-Z0-9]{3}\$');
  return regex.hasMatch(gstNumber.trim().toUpperCase());
}

String? validateGSTNumber(String? value) {
  if (value == null || value.isEmpty) {
    return 'GST number is required';
  }
  if (!isValidGST(value)) {
    return 'Invalid GST format (e.g., 27AAPPL1234A1Z5)';
  }
  return null;
}

class ExpenseFormScreen extends StatefulWidget {
  final DateTime claimDate;
  final ClaimZone zone;
  final EntitlementModel? entitlement;

  const ExpenseFormScreen({
    super.key,
    required this.claimDate,
    required this.zone,
    this.entitlement,
  });

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for each expense category
  final _foodCtrl = TextEditingController();
  final _conventionCtrl = TextEditingController();
  final _telFaxCtrl = TextEditingController();
  final _lodgingCtrl = TextEditingController();
  final _sundryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();

  bool _billAvailable = false;
  bool _isSubmitting = false;
  String? _error;
  File? _lodgingAttachment;
  String? _attachmentFileName;

  @override
  void dispose() {
    _foodCtrl.dispose();
    _conventionCtrl.dispose();
    _telFaxCtrl.dispose();
    _lodgingCtrl.dispose();
    _sundryCtrl.dispose();
    _descCtrl.dispose();
    _gstCtrl.dispose();
    super.dispose();
  }

  // ── Computed total ────────────────────────────────────────────────────────

  double get _total =>
      _parse(_foodCtrl.text) +
      _parse(_conventionCtrl.text) +
      _parse(_telFaxCtrl.text) +
      _parse(_lodgingCtrl.text) +
      _parse(_sundryCtrl.text);

  double _parse(String v) => double.tryParse(v.trim()) ?? 0;

  // ── File attachment handler ───────────────────────────────────────────────

  Future<void> _pickLodgingAttachment() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _lodgingAttachment = File(result.files.single.path!);
          _attachmentFileName = result.files.single.name;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking file: $e'), backgroundColor: _kRed),
      );
    }
  }

  // ── Submit ────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_total == 0) {
      setState(() => _error = 'Enter at least one expense amount.');
      return;
    }

    // Validate GST if lodging is entered
    final lodgingAmount = _parse(_lodgingCtrl.text);
    if (lodgingAmount > 0) {
      final gstError = validateGSTNumber(_gstCtrl.text);
      if (gstError != null) {
        setState(() => _error = gstError);
        return;
      }
      if (_lodgingAttachment == null) {
        setState(() => _error = 'Please upload a lodging receipt/proof.');
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final body = {
        'expense_date': DateFormat('yyyy-MM-dd').format(widget.claimDate),
        'zone': widget.zone.label,
        'food': _parse(_foodCtrl.text),
        'convention': _parse(_conventionCtrl.text),
        'tel_fax': _parse(_telFaxCtrl.text),
        'lodging': _parse(_lodgingCtrl.text),
        'sundry': _parse(_sundryCtrl.text),
        'description': _descCtrl.text.trim(),
        'bill_available': _billAvailable,
      };

      // Add GST and lodging attachment if lodging amount is present
      final lodgingAmount = _parse(_lodgingCtrl.text);
      if (lodgingAmount > 0) {
        body['gst_number'] = _gstCtrl.text.trim().toUpperCase();
        if (_lodgingAttachment != null) {
          body['lodging_attachment_path'] = _lodgingAttachment!.path;
        }
      }

      await ApiService.createTpExpense(body);

      if (!mounted) return;
      // Pop all the way back to the dashboard (pops form + picker)
      Navigator.of(context).popUntil((route) => route.isFirst || _isDashboard(route));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Expense claim submitted successfully.'),
        backgroundColor: _kGreen,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isSubmitting = false;
      });
    }
  }

  bool _isDashboard(Route<dynamic> route) => route.settings.name == 'expenses' || route.isFirst;

  // ── Lodging Details Section Builder ────────────────────────────────────────

  Widget _buildLodgingDetailsSection(TextTheme tt) {
    return Column(
      children: [
        _SectionLabel(label: 'Lodging Details', tt: tt),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // GST Number Field
              Text(
                'GST Number *',
                style: tt.bodyMedium?.copyWith(
                  color: _kText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _gstCtrl,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Z]')),
                ],
                decoration: InputDecoration(
                  hintText: 'e.g., 27AAPPL1234A1Z5',
                  hintStyle: const TextStyle(color: _kBorder, fontSize: 13),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kPrimary, width: 1.5),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kRed),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kRed, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  isDense: true,
                ),
                style: const TextStyle(
                  fontSize: 14,
                  color: _kText,
                  fontWeight: FontWeight.w500,
                ),
                validator: (value) => validateGSTNumber(value),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              // Attachment Upload Section
              Text(
                'Lodging Receipt/Proof *',
                style: tt.bodyMedium?.copyWith(
                  color: _kText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickLodgingAttachment,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _lodgingAttachment != null ? _kGreen : _kBorder,
                      width: _lodgingAttachment != null ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    color: _lodgingAttachment != null ? _kGreen.withOpacity(0.05) : _kBackground,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _lodgingAttachment != null ? Icons.check_circle_rounded : Icons.cloud_upload_outlined,
                        size: 20,
                        color: _lodgingAttachment != null ? _kGreen : _kSubText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _lodgingAttachment != null
                                  ? 'File: $_attachmentFileName'
                                  : 'Click to upload receipt (PDF, JPG, PNG, DOC)',
                              style: TextStyle(
                                fontSize: 13,
                                color: _lodgingAttachment != null ? _kGreen : _kSubText,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (_lodgingAttachment == null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Max 10 MB',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _kSubText.withOpacity(0.7),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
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
          'Expense Details',
          style: tt.titleMedium?.copyWith(color: _kText, fontWeight: FontWeight.w700),
        ),
        actions: [
          ZoneBadge(zone: widget.zone),
          const SizedBox(width: 12),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Step indicator ────────────────────────────────────────────
            _StepRow(date: widget.claimDate, zone: widget.zone),
            const SizedBox(height: 24),

            // ── Expense fields ────────────────────────────────────────────
            _SectionLabel(label: 'Expense Breakdown', tt: tt),
            const SizedBox(height: 12),
            _Card(
              child: Column(
                children: [
                  _AmountField(
                    controller: _foodCtrl,
                    label: 'Food & Beverages',
                    icon: Icons.restaurant_rounded,
                    onChanged: (_) => setState(() {}),
                  ),
                  const _Divider(),
                  _AmountField(
                    controller: _conventionCtrl,
                    label: 'Convention',
                    icon: Icons.groups_rounded,
                    onChanged: (_) => setState(() {}),
                  ),
                  const _Divider(),
                  _AmountField(
                    controller: _telFaxCtrl,
                    label: 'Tel / Fax',
                    icon: Icons.phone_rounded,
                    onChanged: (_) => setState(() {}),
                  ),
                  const _Divider(),
                  _AmountField(
                    controller: _lodgingCtrl,
                    label: 'Lodging',
                    icon: Icons.bed_rounded,
                    onChanged: (_) => setState(() {}),
                  ),
                  const _Divider(),
                  _AmountField(
                    controller: _sundryCtrl,
                    label: 'Sundry',
                    icon: Icons.receipt_rounded,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // ── Lodging GST & Attachment (conditional) ────────────────────
            if (_parse(_lodgingCtrl.text) > 0) _buildLodgingDetailsSection(tt),
            if (_parse(_lodgingCtrl.text) > 0) const SizedBox(height: 20),
            // ── Total ─────────────────────────────────────────────────────
            _Card(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Claim', style: tt.titleSmall?.copyWith(color: _kText, fontWeight: FontWeight.w700)),
                  Text(
                    '₹${fmt.format(_total)}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _kPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Description ───────────────────────────────────────────────
            _SectionLabel(label: 'Description (optional)', tt: tt),
            const SizedBox(height: 10),
            _Card(
              child: TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Add notes about this claim…',
                  hintStyle: TextStyle(color: _kSubText, fontSize: 13),
                  border: InputBorder.none,
                  counterStyle: TextStyle(color: _kSubText, fontSize: 11),
                ),
                style: const TextStyle(fontSize: 14, color: _kText),
              ),
            ),
            const SizedBox(height: 16),

            // ── Bill available ────────────────────────────────────────────
            _Card(
              child: Row(
                children: [
                  const Icon(Icons.receipt_long_rounded, size: 20, color: _kSubText),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Bill / Receipt Available',
                        style: tt.bodyMedium?.copyWith(color: _kText, fontWeight: FontWeight.w600)),
                  ),
                  Switch(
                    value: _billAvailable,
                    activeColor: _kPrimary,
                    onChanged: (v) => setState(() => _billAvailable = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Error banner ──────────────────────────────────────────────
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _kRed.withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 18, color: _kRed),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!, style: const TextStyle(fontSize: 13, color: _kRed)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Submit button ─────────────────────────────────────────────
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _kPrimary.withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(_kRadius)),
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                onPressed: _isSubmitting ? null : _submit,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ))
                    : const Icon(Icons.check_rounded, size: 20),
                label: Text(_isSubmitting ? 'Submitting…' : 'Submit Claim'),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _StepRow extends StatelessWidget {
  final DateTime date;
  final ClaimZone zone;

  const _StepRow({required this.date, required this.zone});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_rounded, size: 15, color: _kSubText),
          const SizedBox(width: 6),
          Text(
            DateFormat('d MMM yyyy').format(date),
            style: tt.bodySmall?.copyWith(color: _kText, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 14),
          ZoneBadge(zone: zone),
          const Spacer(),
          const _StepPill(step: 2, label: 'Details'),
        ],
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  final int step;
  final String label;

  const _StepPill({required this.step, required this.label});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              color: _kPrimary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child:
                  Text('$step', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, color: _kSubText, fontWeight: FontWeight.w600)),
        ],
      );
}

class _SectionLabel extends StatelessWidget {
  final String label;
  final TextTheme tt;

  const _SectionLabel({required this.label, required this.tt});

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: tt.titleSmall?.copyWith(color: _kText, fontWeight: FontWeight.w700),
      );
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _kSurface,
          borderRadius: BorderRadius.circular(_kRadius),
          border: Border.all(color: _kBorder),
        ),
        child: child,
      );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => const Divider(height: 1, thickness: 0.5, color: _kBorder);
}

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final ValueChanged<String> onChanged;

  const _AmountField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _kPrimary.withOpacity(0.07),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: _kPrimary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 14, color: _kText, fontWeight: FontWeight.w500)),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 110,
              child: TextFormField(
                controller: controller,
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                onChanged: onChanged,
                decoration: InputDecoration(
                  hintText: '0.00',
                  prefixText: '₹ ',
                  prefixStyle: const TextStyle(color: _kSubText, fontWeight: FontWeight.w600),
                  hintStyle: const TextStyle(color: _kBorder),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: _kPrimary, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  isDense: true,
                ),
                style: const TextStyle(fontSize: 14, color: _kText, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}
