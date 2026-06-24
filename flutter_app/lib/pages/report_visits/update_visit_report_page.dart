import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart'
    show
        InputBorder,
        InputDecoration,
        TextField,
        Material,
        MaterialType,
        Colors;
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/tour_plan_model.dart';
import '../../url_api.dart';

// ── CoachPro-style design tokens ─────────────────────────────────────────────
const _kTeal = Color(0xFF00BFA5);
const _kTealDark = Color(0xFF00897B);
const _kTealLight = Color(0xFFE0F7F4);
const _kGradStart = Color(0xFFB8EDE7);
const _kGradEnd = Color(0xFFD8CCF5);
const _kInputBg = Color(0xFFF5F7FA);
const _kDivColor = Color(0xFFF0F0F5);
const _kTextDark = Color(0xFF1A2B4A);
const _kTextMid = Color(0xFF6B7A99);
const _kTextLight = Color(0xFFADB8CC);

/// Full-featured visit-report update screen — CoachPro redesign.
class UpdateVisitReportPage extends StatefulWidget {
  final TourPlanModel plan;
  final DateTime date;
  final Map<String, dynamic>? initialData;

  const UpdateVisitReportPage({
    super.key,
    required this.plan,
    required this.date,
    this.initialData,
  });

  @override
  State<UpdateVisitReportPage> createState() => _UpdateVisitReportPageState();
}

class _UpdateVisitReportPageState extends State<UpdateVisitReportPage> {
  // ── Collection fields ─────────────────────────────────────────────────────
  int _wholeBlood = 0;
  int _platelets = 0;
  int _plasma = 0;
  int _packedRbc = 0;
  double _invoicePrice = 0.0;
  double _gstPercent = 0.0;
  int _boxesCount = 0;

  String _transportMode = 'Own Vehicle';
  final _courierCtrl = TextEditingController();
  final _warehouseCtrl = TextEditingController();

  int _newDonors = 0;
  int _repeatDonors = 0;
  int _donorFollowups = 0;

  // ── Sourcing fields ───────────────────────────────────────────────────────
  final _contactNameCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();
  double _plasmaPrice = 0.0;
  double _sourcingGst = 0.0;
  double _litresCollected = 0.0;

  // ── Part-wise Pricing ──────────────────────────────────────────────────────
  double _partAPrice = 0.0;
  double _partBPrice = 0.0;
  double _partCPrice = 0.0;
  bool _includeGst = false;

  // ── Shared ────────────────────────────────────────────────────────────────
  final _remarksCtrl = TextEditingController();
  bool _isSaving = false;

  // ── Derived ───────────────────────────────────────────────────────────────
  int get _totalCollectionUnits =>
      _wholeBlood + _platelets + _plasma + _packedRbc;

  double get _totalInvoice =>
      _totalCollectionUnits * _invoicePrice * (1 + _gstPercent / 100);

  double get _totalPlasmaValue =>
      _litresCollected * _plasmaPrice * (1 + _sourcingGst / 100);

  bool get _isCollection =>
      widget.plan.type == TourPlanType.collection ||
      widget.plan.type == TourPlanType.both;

  bool get _isSourcing =>
      widget.plan.type == TourPlanType.sourcing ||
      widget.plan.type == TourPlanType.both;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      final d = widget.initialData!;
      _wholeBlood =
          int.tryParse(d['whole_blood_units']?.toString() ?? '0') ?? 0;
      _platelets = int.tryParse(d['platelets_units']?.toString() ?? '0') ?? 0;
      _plasma = int.tryParse(d['plasma_units']?.toString() ?? '0') ?? 0;
      _packedRbc = int.tryParse(d['packed_rbc_units']?.toString() ?? '0') ?? 0;
      _invoicePrice =
          double.tryParse(d['invoice_price_per_unit']?.toString() ?? '0') ?? 0;
      _gstPercent = double.tryParse(d['gst_percent']?.toString() ?? '0') ?? 0;
      _boxesCount = int.tryParse(d['boxes_count']?.toString() ?? '0') ?? 0;
      _transportMode = d['transport_mode']?.toString() ?? 'Own Vehicle';
      _courierCtrl.text = d['courier_name']?.toString() ?? '';
      _warehouseCtrl.text = d['warehouse_name']?.toString() ?? '';
      _newDonors =
          int.tryParse(d['new_donors_registered']?.toString() ?? '0') ?? 0;
      _repeatDonors = int.tryParse(d['repeat_donors']?.toString() ?? '0') ?? 0;
      _donorFollowups =
          int.tryParse(d['donor_followups']?.toString() ?? '0') ?? 0;
      _remarksCtrl.text =
          d['remarks']?.toString() ?? d['notes']?.toString() ?? '';

      _contactNameCtrl.text = d['contact_person']?.toString() ?? '';
      _contactPhoneCtrl.text = d['contact_phone']?.toString() ?? '';
      _plasmaPrice = double.tryParse(d['plasma_price']?.toString() ?? '0') ?? 0;
      _sourcingGst =
          double.tryParse(d['sourcing_gst_percent']?.toString() ?? '0') ?? 0;
      _litresCollected =
          double.tryParse(d['litres_collected']?.toString() ?? '0') ?? 0;

      _partAPrice =
          double.tryParse(d['part_a_invoice_price']?.toString() ?? '0') ?? 0;
      _partBPrice =
          double.tryParse(d['part_b_invoice_price']?.toString() ?? '0') ?? 0;
      _partCPrice =
          double.tryParse(d['part_c_invoice_price']?.toString() ?? '0') ?? 0;
      _includeGst = d['include_gst'] == true || d['include_gst'] == 'true';
    }
  }

  @override
  void dispose() {
    _courierCtrl.dispose();
    _warehouseCtrl.dispose();
    _contactNameCtrl.dispose();
    _contactPhoneCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  // ── Save ──────────────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (_isCollection && _totalCollectionUnits == 0) {
      _showError('Please enter at least one unit collected.');
      return;
    }
    if (_isSourcing && _litresCollected == 0) {
      _showError('Please enter litres collected.');
      return;
    }

    setState(() => _isSaving = true);

    developer.log(
      '[UpdateVisitReport] Starting save - isCollection: $_isCollection, isSourcing: $_isSourcing',
      name: 'UPDATE_VISIT_REPORT',
    );

    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(widget.date);
      final tourPlanIdInt = int.tryParse(widget.plan.id) ?? 0;
      final bloodBankIdInt = int.tryParse(widget.plan.bloodBankId);

      final body = <String, dynamic>{
        if (tourPlanIdInt > 0) 'tourPlanId': tourPlanIdInt,
        if (bloodBankIdInt != null && bloodBankIdInt > 0)
          'bloodBankId': bloodBankIdInt,
        if (widget.plan.city.isNotEmpty) 'city': widget.plan.city,
        'reportDate': dateStr,
        'visitType': widget.plan.type == TourPlanType.sourcing
            ? 'sourcing'
            : 'collection',
        'remarks': _remarksCtrl.text.trim(),
      };

      if (_isCollection) {
        body['wholeBloodUnits'] = _wholeBlood;
        body['plateletsUnits'] = _platelets;
        body['plasmaUnits'] = _plasma;
        body['packedRbcUnits'] = _packedRbc;
        body['invoicePricePerUnit'] = _invoicePrice;
        body['gstPercent'] = _gstPercent;
        body['totalInvoicePrice'] = _totalInvoice;
        body['boxesCount'] = _boxesCount;
        body['transportMode'] = _transportMode;
        body['courierName'] = _courierCtrl.text.trim();
        body['warehouseName'] = _warehouseCtrl.text.trim();
        body['newDonorsRegistered'] = _newDonors;
        body['repeatDonors'] = _repeatDonors;
        body['donorFollowups'] = _donorFollowups;
        body['partAInvoicePrice'] = _partAPrice;
        body['partBInvoicePrice'] = _partBPrice;
        body['partCInvoicePrice'] = _partCPrice;
        body['includeGst'] = _includeGst;
      }

      if (_isSourcing) {
        body['contactPerson'] = _contactNameCtrl.text.trim();
        body['contactPhone'] = _contactPhoneCtrl.text.trim();
        body['plasmaPrice'] = _plasmaPrice;
        body['sourcingGstPercent'] = _sourcingGst;
        body['litresCollected'] = _litresCollected;
        body['totalPlasmaValue'] = _totalPlasmaValue;
      }

      developer.log(
        '[UpdateVisitReport] Posting to ${UrlApi.reportVisitsVisitAdd} with body: ${body.toString()}',
        name: 'UPDATE_VISIT_REPORT',
      );

      final res = await ApiService.post(
        UrlApi.reportVisitsVisitAdd,
        body,
        auth: true,
      );

      // Log response for debugging
      developer.log(
        '[UpdateVisitReport] API Response - success: ${res['success']}, '
        'statusCode: ${res['statusCode']}, error: ${res['error']}',
        name: 'UPDATE_VISIT_REPORT',
      );

      if (!mounted) {
        developer.log(
            '[UpdateVisitReport] Widget unmounted before response handling',
            name: 'UPDATE_VISIT_REPORT');
        return;
      }

      // Check both success flag and status code
      final isSuccess = res['success'] == true &&
          (res['statusCode'] == null ||
              (res['statusCode'] is int &&
                  res['statusCode'] >= 200 &&
                  res['statusCode'] < 300));

      if (isSuccess) {
        developer.log('[UpdateVisitReport] Save successful',
            name: 'UPDATE_VISIT_REPORT');

        // Add a delay to ensure backend has time to persist
        await Future.delayed(const Duration(milliseconds: 500));

        if (!mounted) return;

        // Show success feedback
        _showSuccess('Report saved successfully');

        // Wait a bit before popping so user sees the success message
        await Future.delayed(const Duration(milliseconds: 800));

        if (!mounted) return;

        // Pop with success indicator so list can refresh
        Navigator.of(context).pop(true);
      } else {
        // Handle API error
        String errorMsg = res['error']?.toString() ?? 'Failed to save report.';
        final statusCode = res['statusCode'];

        // Enhance error message based on status code
        if (statusCode == -1) {
          errorMsg =
              'Network error: $errorMsg. Please check your internet connection.';
        } else if (statusCode is int && statusCode >= 500) {
          errorMsg = 'Server error (HTTP $statusCode): $errorMsg';
        } else if (statusCode is int && statusCode >= 400) {
          errorMsg = 'Request error (HTTP $statusCode): $errorMsg';
        }

        developer.log(
          '[UpdateVisitReport] Save failed - statusCode: $statusCode, message: $errorMsg',
          name: 'UPDATE_VISIT_REPORT',
        );

        setState(() => _isSaving = false);
        _showError(errorMsg, onRetry: _save);
      }
    } catch (e, stackTrace) {
      // Handle unexpected errors
      developer.log(
        '[UpdateVisitReport] Exception during save: $e\n$stackTrace',
        name: 'UPDATE_VISIT_REPORT',
        error: e,
        stackTrace: stackTrace,
      );

      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError(
        'An unexpected error occurred: ${e.toString()}',
        onRetry: _save,
      );
    }
  }

  void _showError(String msg, {VoidCallback? onRetry}) {
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Error'),
        content: Text(msg),
        actions: [
          if (onRetry != null)
            CupertinoDialogAction(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onRetry();
              },
              child: const Text('Retry'),
            ),
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  void _showSuccess(String msg) {
    showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('Success'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final typeLabel = widget.plan.type == TourPlanType.sourcing
        ? 'Sourcing'
        : widget.plan.type == TourPlanType.both
            ? 'Collections & Sourcing'
            : 'Collections';

    final typeColor = widget.plan.type == TourPlanType.sourcing
        ? AppColors.appleOrange
        : widget.plan.type == TourPlanType.both
            ? AppColors.appleRed
            : _kTeal;

    return CupertinoPageScaffold(
      backgroundColor: Colors.transparent,
      navigationBar: CupertinoNavigationBar(
        backgroundColor: const Color(0xF2B8EDE7),
        border: const Border(
            bottom: BorderSide(color: Color(0x2200BFA5), width: 0.5)),
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(CupertinoIcons.xmark, color: _kTealDark, size: 20),
        ),
        middle: Text(
          'Update Visit Report',
          style: AppTypography.headline.copyWith(
            fontWeight: FontWeight.w600,
            color: _kTextDark,
          ),
        ),
        trailing: GestureDetector(
          onTap: _isSaving ? null : _save,
          child: _isSaving
              ? const CupertinoActivityIndicator(radius: 9)
              : Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: _kTeal,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Save',
                    style: AppTypography.subheadline.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kGradStart, _kGradEnd],
          ),
        ),
        child: SafeArea(
          child: Material(
            type: MaterialType.transparency,
            child: _buildBody(typeLabel, typeColor),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(String typeLabel, Color typeColor) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
      children: [
        // ── Header card ──────────────────────────────────────────────────
        _SectionCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 52,
                decoration: BoxDecoration(
                  color: typeColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.plan.bloodBankName.isNotEmpty
                          ? widget.plan.bloodBankName
                          : widget.plan.city,
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _kTextDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _Chip(label: typeLabel, color: typeColor),
                        if (widget.plan.city.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          const Icon(CupertinoIcons.location,
                              size: 11, color: _kTextMid),
                          const SizedBox(width: 2),
                          Text(
                            widget.plan.city,
                            style: const TextStyle(
                                fontFamily: '.SF Pro Text',
                                fontSize: 12,
                                color: _kTextMid),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('d MMM yyyy').format(widget.date),
                      style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 12,
                          color: _kTextLight),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Collection section ───────────────────────────────────────────
        if (_isCollection) ..._buildCollectionSection(),

        // ── Sourcing section ─────────────────────────────────────────────
        if (_isSourcing) ..._buildSourcingSection(),

        // ── Donor Activity (only for collection/both) ────────────────────
        if (_isCollection) ..._buildDonorSection(),

        // ── Remarks ──────────────────────────────────────────────────────
        const _SectionHeader(title: 'Remarks'),
        _SectionCard(
          child: TextField(
            controller: _remarksCtrl,
            maxLines: 3,
            style: const TextStyle(
                fontFamily: '.SF Pro Text', fontSize: 14, color: _kTextDark),
            decoration: const InputDecoration(
              hintText: 'Optional notes about this visit…',
              hintStyle: TextStyle(
                  fontFamily: '.SF Pro Text', fontSize: 14, color: _kTextLight),
              border: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),

        const SizedBox(height: 20),

        // ── Save button ───────────────────────────────────────────────────
        GestureDetector(
          onTap: _isSaving ? null : _save,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors:
                    _isSaving ? [_kTextLight, _kTextMid] : [_kTeal, _kTealDark],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: _isSaving
                  ? null
                  : [
                      BoxShadow(
                        color: _kTeal.withOpacity(0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Center(
              child: _isSaving
                  ? const CupertinoActivityIndicator(color: Colors.white)
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(CupertinoIcons.checkmark_alt,
                            color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Save Report',
                          style: AppTypography.headline.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  // ── Collection section ─────────────────────────────────────────────────────

  List<Widget> _buildCollectionSection() => [
        const _SectionHeader(title: 'Blood Units Collected'),
        _SectionCard(
          child: Column(
            children: [
              _UnitRow(
                label: 'Whole Blood',
                value: _wholeBlood,
                accentColor: AppColors.appleRed,
                onChanged: (v) => setState(() => _wholeBlood = v),
              ),
              const _Divider(),
              _UnitRow(
                label: 'Platelets',
                value: _platelets,
                accentColor: AppColors.appleOrange,
                onChanged: (v) => setState(() => _platelets = v),
              ),
              const _Divider(),
              _UnitRow(
                label: 'Plasma',
                value: _plasma,
                accentColor: _kTeal,
                onChanged: (v) => setState(() => _plasma = v),
              ),
              const _Divider(),
              _UnitRow(
                label: 'Packed RBC',
                value: _packedRbc,
                accentColor: AppColors.applePurple,
                onChanged: (v) => setState(() => _packedRbc = v),
              ),
            ],
          ),
        ),
        // Live total
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Total: ',
                  style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 13,
                      color: _kTextMid)),
              Text(
                '$_totalCollectionUnits units',
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _kTextDark,
                ),
              ),
            ],
          ),
        ),

        const _SectionHeader(title: 'Invoice & Pricing'),
        _SectionCard(
          child: Column(
            children: [
              _PriceRow(
                label: 'Invoice Price / Unit (₹)',
                value: _invoicePrice,
                hint: '0.00',
                onChanged: (v) => setState(() => _invoicePrice = v),
              ),
              const _Divider(),
              _GstPickerRow(
                value: _gstPercent,
                onChanged: (v) => setState(() => _gstPercent = v),
              ),
              const _Divider(),
              _PriceRow(
                label: 'Part-A Invoice (₹)',
                value: _partAPrice,
                hint: '0.00',
                onChanged: (v) => setState(() => _partAPrice = v),
              ),
              const _Divider(),
              _PriceRow(
                label: 'Part-B Invoice (₹)',
                value: _partBPrice,
                hint: '0.00',
                onChanged: (v) => setState(() => _partBPrice = v),
              ),
              const _Divider(),
              _PriceRow(
                label: 'Part-C Invoice (₹)',
                value: _partCPrice,
                hint: '0.00',
                onChanged: (v) => setState(() => _partCPrice = v),
              ),
              const _Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Prices Include GST',
                        style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            color: _kTextDark),
                      ),
                    ),
                    CupertinoSwitch(
                      value: _includeGst,
                      activeColor: _kTeal,
                      onChanged: (v) => setState(() => _includeGst = v),
                    ),
                  ],
                ),
              ),
              const _Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: _kTeal,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Total Invoice Price (auto)',
                        style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            color: _kTextDark),
                      ),
                    ),
                    Text(
                      '₹ ${_totalInvoice.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _kTeal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const _SectionHeader(title: 'Transport Details'),
        _SectionCard(
          child: Column(
            children: [
              _TransportModeRow(
                value: _transportMode,
                onChanged: (v) => setState(() => _transportMode = v),
              ),
              const _Divider(),
              _UnitRow(
                label: 'Boxes / Bags',
                value: _boxesCount,
                accentColor: _kTeal,
                onChanged: (v) => setState(() => _boxesCount = v),
              ),
              const _Divider(),
              _TextRow(
                label: 'Courier / Partner',
                controller: _courierCtrl,
                hint: 'e.g. Blue Dart, in-house…',
              ),
              const _Divider(),
              _TextRow(
                label: 'Warehouse / Dest.',
                controller: _warehouseCtrl,
                hint: 'e.g. Mumbai Central',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ];

  // ── Sourcing section ───────────────────────────────────────────────────────

  List<Widget> _buildSourcingSection() => [
        const _SectionHeader(title: 'Contact Information'),
        _SectionCard(
          child: Column(
            children: [
              _TextRow(
                label: 'Contact Person',
                controller: _contactNameCtrl,
                hint: 'Name at blood bank',
              ),
              const _Divider(),
              _TextRow(
                label: 'Contact Phone',
                controller: _contactPhoneCtrl,
                hint: '+91 XXXXX XXXXX',
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
        const _SectionHeader(title: 'Plasma Pricing'),
        _SectionCard(
          child: Column(
            children: [
              _PriceRow(
                label: 'Price / Litre (₹)',
                value: _plasmaPrice,
                hint: '0.00',
                onChanged: (v) => setState(() => _plasmaPrice = v),
              ),
              const _Divider(),
              _GstPickerRow(
                value: _sourcingGst,
                onChanged: (v) => setState(() => _sourcingGst = v),
              ),
              const _Divider(),
              _DoublePriceRow(
                label: 'Litres Collected',
                value: _litresCollected,
                hint: '0.0',
                onChanged: (v) => setState(() => _litresCollected = v),
              ),
              const _Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.appleOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Total Plasma Value (auto)',
                        style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            color: _kTextDark),
                      ),
                    ),
                    Text(
                      '₹ ${_totalPlasmaValue.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.appleOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ];

  // ── Donor Activity section ─────────────────────────────────────────────────

  List<Widget> _buildDonorSection() => [
        const _SectionHeader(title: 'Donor Activity'),
        _SectionCard(
          child: Column(
            children: [
              _UnitRow(
                label: 'New Donors Registered',
                value: _newDonors,
                accentColor: _kTeal,
                onChanged: (v) => setState(() => _newDonors = v),
              ),
              const _Divider(),
              _UnitRow(
                label: 'Repeat Donors',
                value: _repeatDonors,
                accentColor: _kTeal,
                onChanged: (v) => setState(() => _repeatDonors = v),
              ),
              const _Divider(),
              _UnitRow(
                label: 'Donor Follow-ups',
                value: _donorFollowups,
                accentColor: _kTeal,
                onChanged: (v) => setState(() => _donorFollowups = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ];
}

// ── Internal Widgets ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 6, top: 4),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _kTeal,
            letterSpacing: 0.8,
          ),
        ),
      );
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: child,
      );
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => const SizedBox(
        height: 1,
        child: ColoredBox(color: _kDivColor),
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      );
}

// ── Unit stepper row ──────────────────────────────────────────────────────────

class _UnitRow extends StatelessWidget {
  final String label;
  final int value;
  final Color accentColor;
  final ValueChanged<int> onChanged;

  const _UnitRow({
    required this.label,
    required this.value,
    required this.accentColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration:
                  BoxDecoration(color: accentColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: _kTextDark,
                ),
              ),
            ),
            // Minus button — teal when active, gray when at 0
            GestureDetector(
              onTap: value > 0 ? () => onChanged(value - 1) : null,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: value > 0 ? _kTealLight : _kInputBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(CupertinoIcons.minus,
                    size: 13, color: value > 0 ? _kTeal : _kTextLight),
              ),
            ),
            SizedBox(
              width: 38,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _kTextDark,
                ),
              ),
            ),
            // Plus button — always teal
            GestureDetector(
              onTap: () => onChanged(value + 1),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _kTealLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(CupertinoIcons.add, size: 13, color: _kTeal),
              ),
            ),
          ],
        ),
      );
}

// ── Price text row ────────────────────────────────────────────────────────────

class _PriceRow extends StatelessWidget {
  final String label;
  final double value;
  final String hint;
  final ValueChanged<double> onChanged;

  const _PriceRow({
    required this.label,
    required this.value,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    color: _kTextDark),
              ),
            ),
            SizedBox(
              width: 110,
              child: CupertinoTextField(
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                placeholder: hint,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _kTextDark,
                ),
                placeholderStyle: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    color: _kTextLight),
                decoration: BoxDecoration(
                  color: _kInputBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                onChanged: (s) => onChanged(double.tryParse(s) ?? 0),
              ),
            ),
          ],
        ),
      );
}

// ── Double / decimal row ──────────────────────────────────────────────────────

class _DoublePriceRow extends StatelessWidget {
  final String label;
  final double value;
  final String hint;
  final ValueChanged<double> onChanged;

  const _DoublePriceRow({
    required this.label,
    required this.value,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    color: _kTextDark),
              ),
            ),
            SizedBox(
              width: 110,
              child: CupertinoTextField(
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                placeholder: hint,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _kTextDark,
                ),
                placeholderStyle: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    color: _kTextLight),
                decoration: BoxDecoration(
                  color: _kInputBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                onChanged: (s) => onChanged(double.tryParse(s) ?? 0),
              ),
            ),
          ],
        ),
      );
}

// ── GST picker row ────────────────────────────────────────────────────────────

class _GstPickerRow extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const _GstPickerRow({required this.value, required this.onChanged});

  static const _options = [0.0, 5.0, 12.0, 18.0, 28.0];

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'GST %',
                style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    color: _kTextDark),
              ),
            ),
            Wrap(
              spacing: 6,
              children: _options.map((pct) {
                final selected = (value == pct);
                return GestureDetector(
                  onTap: () => onChanged(pct),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? _kTeal : _kInputBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${pct.toInt()}%',
                      style: TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : _kTextMid,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );
}

// ── Transport mode row ────────────────────────────────────────────────────────

class _TransportModeRow extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _TransportModeRow({required this.value, required this.onChanged});

  static const _options = [
    'Own Vehicle',
    'Company Vehicle',
    'Courier',
    'Auto / Taxi',
    'Public Transport',
  ];

  void _showPicker(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        color: Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: _kDivColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            ..._options.map(
              (opt) => GestureDetector(
                onTap: () {
                  onChanged(opt);
                  Navigator.of(context).pop();
                },
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: opt == value ? _kTealLight : Colors.white,
                    border: const Border(
                        bottom: BorderSide(color: _kDivColor, width: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          opt,
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 15,
                            color: opt == value ? _kTeal : _kTextDark,
                            fontWeight: opt == value
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (opt == value)
                        const Icon(CupertinoIcons.checkmark,
                            color: _kTeal, size: 16),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => _showPicker(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              const Icon(CupertinoIcons.car_detailed,
                  size: 15, color: _kTextMid),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Transport Mode',
                  style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 14,
                      color: _kTextDark),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  color: _kTeal,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(CupertinoIcons.chevron_right,
                  size: 12, color: _kTextLight),
            ],
          ),
        ),
      );
}

// ── Text input row ────────────────────────────────────────────────────────────

class _TextRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;

  const _TextRow({
    required this.label,
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                label,
                style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 13,
                    color: _kTextDark),
              ),
            ),
            Expanded(
              child: CupertinoTextField(
                controller: controller,
                keyboardType: keyboardType,
                placeholder: hint,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 13,
                  color: _kTextDark,
                ),
                placeholderStyle: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 13,
                    color: _kTextLight),
                decoration: const BoxDecoration(color: Colors.transparent),
              ),
            ),
          ],
        ),
      );
}
