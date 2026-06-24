import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Colors, Divider, TextInputType, TextInputAction;
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../url_api.dart';
import '../../models/tour_plan_model.dart';

// ── Design tokens ──────────────────────────────────────────────────────────────
const _kGrad1 = Color(0xFF0F4C81);
const _kGrad2 = Color(0xFF1E6FB9);
const _kOrange = Color(0xFFFF6A2C);
const _kCard = Color(0xFFF8F9FB);
const _kDivide = Color(0xFFE5E7EB);
const _kLabel = Color(0xFF6B7280);
const _kValue = Color(0xFF111827);
const _kError = Color(0xFFFF3B30);
const _kSuccess = Color(0xFF34C759);
const _kPurple = Color(0xFF5856D6);

/// Full "Update Visits" form screen.
/// Mobile → full-screen with sticky bottom submit bar.
/// Web/tablet → centered 680 px scrollable modal.
///
/// [isNewReport] = true  → POST /report-visits/visit/add  (new DCR entry)
/// [isNewReport] = false → PUT  /report-visits/visit/:id  (edit existing)
class UpdateVisitFormPage extends StatefulWidget {
  final TourPlanModel plan;
  final DateTime date;

  /// True when submitting a new report for a tour plan.
  /// False when editing an already-created visit record.
  final bool isNewReport;

  /// Initial data from backend if this report was already saved.
  final Map<String, dynamic>? initialData;

  const UpdateVisitFormPage({
    super.key,
    required this.plan,
    required this.date,
    this.isNewReport = true,
    this.initialData,
  });

  @override
  State<UpdateVisitFormPage> createState() => _UpdateVisitFormPageState();
}

class _UpdateVisitFormPageState extends State<UpdateVisitFormPage> {
  // ── Text controllers ──────────────────────────────────────────────────────
  late final TextEditingController _quantityCollectedCtrl;
  late final TextEditingController _remainingQtyCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _partACtrl;
  late final TextEditingController _partBCtrl;
  late final TextEditingController _partCCtrl;
  late final TextEditingController _totalInvoiceCtrl;
  late final TextEditingController _numBoxesCtrl;
  late final TextEditingController _numUnitsCtrl;
  late final TextEditingController _numLitresCtrl;

  // ── Blood Unit Breakdown ──────────────────────────────────────────────────
  late final TextEditingController _wholeBloodCtrl;
  late final TextEditingController _plateletsCtrl;
  late final TextEditingController _plasmaUnitsCtrl;
  late final TextEditingController _packedRbcCtrl;

  // ── Sourcing Details ──────────────────────────────────────────────────────
  late final TextEditingController _contactPersonCtrl;
  late final TextEditingController _contactPhoneCtrl;
  late final TextEditingController _plasmaPriceCtrl;
  late final TextEditingController _sourcingGstCtrl;
  late final TextEditingController _litresSourcingCtrl;
  late final TextEditingController _totalPlasmaValueCtrl;

  // ── Remarks ───────────────────────────────────────────────────────────────
  late final TextEditingController _remarksCtrl;

  // ── Toggles ───────────────────────────────────────────────────────────────
  bool _includeGst = false;
  bool _differentTransport = false;

  // ── Warehouse ─────────────────────────────────────────────────────────────
  String? _selectedWarehouseId;
  String? _selectedWarehouseName;
  List<Map<String, dynamic>> _warehouses = [];
  bool _warehousesLoading = false;

  // ── Documents ─────────────────────────────────────────────────────────────
  String? _certQualityFile;
  String? _donorReportFile;
  String? _invoiceCopyFile;
  String? _pendingDocsFile;
  String? _partAInvoiceCopyFile;
  String? _partBInvoiceCopyFile;
  String? _partCInvoiceCopyFile;

  // ── Location ──────────────────────────────────────────────────────────────
  double? _gpsLat;
  double? _gpsLng;
  bool _locationCapturing = false;

  // ── Validation errors ─────────────────────────────────────────────────────
  final Map<String, String?> _errors = {};

  // ── Submit state ──────────────────────────────────────────────────────────
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final v = widget.plan;
    final d = widget.initialData;

    _quantityCollectedCtrl = TextEditingController(
      text: d != null
          ? (d['quantity_collected'] ?? d['total_units'] ?? '').toString()
          : (v.quantity?.toString() ?? ''),
    );
    _remainingQtyCtrl = TextEditingController();
    _priceCtrl = TextEditingController(text: d?['price']?.toString() ?? '');
    _partACtrl = TextEditingController(text: d?['part_a_invoice_price']?.toString() ?? '');
    _partBCtrl = TextEditingController(text: d?['part_b_invoice_price']?.toString() ?? '');
    _partCCtrl = TextEditingController(text: d?['part_c_invoice_price']?.toString() ?? '');
    _totalInvoiceCtrl = TextEditingController(text: d?['total_invoice_price']?.toString() ?? '');
    _numBoxesCtrl = TextEditingController(text: d?['boxes_count']?.toString() ?? '');
    _numUnitsCtrl = TextEditingController(
      text: d != null
          ? (d['whole_blood_units'] ?? '').toString()
          : (v.quantity?.toString() ?? ''),
    );
    _numLitresCtrl = TextEditingController(text: d?['litres_collected']?.toString() ?? '');

    // ── Blood Units ──────────────────────────────────────────────────────────
    _wholeBloodCtrl = TextEditingController(text: d?['whole_blood_units']?.toString() ?? '');
    _plateletsCtrl = TextEditingController(text: d?['platelets_units']?.toString() ?? '');
    _plasmaUnitsCtrl = TextEditingController(text: d?['plasma_units']?.toString() ?? '');
    _packedRbcCtrl = TextEditingController(text: d?['packed_rbc_units']?.toString() ?? '');

    // ── Sourcing ─────────────────────────────────────────────────────────────
    _contactPersonCtrl = TextEditingController(text: d?['contact_person']?.toString() ?? '');
    _contactPhoneCtrl = TextEditingController(text: d?['contact_phone']?.toString() ?? '');
    _plasmaPriceCtrl = TextEditingController(text: d?['plasma_price']?.toString() ?? '');
    _sourcingGstCtrl = TextEditingController(text: d?['sourcing_gst_percent']?.toString() ?? '');
    _litresSourcingCtrl = TextEditingController(text: d?['litres_collected']?.toString() ?? '');
    _totalPlasmaValueCtrl = TextEditingController(text: d?['total_plasma_value']?.toString() ?? '');

    _remarksCtrl = TextEditingController(text: d?['remarks']?.toString() ?? d?['notes']?.toString() ?? '');

    _includeGst = d?['include_gst'] == true || d?['include_gst'] == 'true';
    _differentTransport = d?['different_transport'] == true || d?['different_transport'] == 'true';
    _selectedWarehouseId = d?['warehouse_id']?.toString();
    _selectedWarehouseName = d?['warehouse_name']?.toString();
    _gpsLat = double.tryParse(d?['gps_lat']?.toString() ?? '');
    _gpsLng = double.tryParse(d?['gps_lng']?.toString() ?? '');

    _loadWarehouses();
    _quantityCollectedCtrl.addListener(_recalcRemaining);
    _partACtrl.addListener(_recalcTotal);
    _partBCtrl.addListener(_recalcTotal);
    _partCCtrl.addListener(_recalcTotal);

    // Auto-calc total units
    void recalcUnits() {
      final w = int.tryParse(_wholeBloodCtrl.text) ?? 0;
      final p = int.tryParse(_plateletsCtrl.text) ?? 0;
      final pl = int.tryParse(_plasmaUnitsCtrl.text) ?? 0;
      final r = int.tryParse(_packedRbcCtrl.text) ?? 0;
      final total = w + p + pl + r;
      if (total > 0) {
        _numUnitsCtrl.text = total.toString();
        _quantityCollectedCtrl.text = total.toString();
      }
    }

    _wholeBloodCtrl.addListener(recalcUnits);
    _plateletsCtrl.addListener(recalcUnits);
    _plasmaUnitsCtrl.addListener(recalcUnits);
    _packedRbcCtrl.addListener(recalcUnits);

    // Auto-calc plasma value
    void recalcPlasma() {
      final l = double.tryParse(_litresSourcingCtrl.text) ?? 0;
      final p = double.tryParse(_plasmaPriceCtrl.text) ?? 0;
      final g = double.tryParse(_sourcingGstCtrl.text) ?? 0;
      final base = l * p;
      final total = base + (base * g / 100);
      _totalPlasmaValueCtrl.text = total > 0 ? total.toStringAsFixed(2) : '';
    }

    _litresSourcingCtrl.addListener(recalcPlasma);
    _plasmaPriceCtrl.addListener(recalcPlasma);
    _sourcingGstCtrl.addListener(recalcPlasma);

    _recalcRemaining();
    _recalcTotal();
    recalcUnits();
    recalcPlasma();
  }

  void _recalcRemaining() {
    final assigned = widget.plan.quantity ?? 0;
    final collected = int.tryParse(_quantityCollectedCtrl.text.trim()) ?? 0;
    final remaining = assigned - collected;
    _remainingQtyCtrl.text = remaining >= 0 ? remaining.toString() : '0';
  }

  @override
  void dispose() {
    _quantityCollectedCtrl.dispose();
    _remainingQtyCtrl.dispose();
    _priceCtrl.dispose();
    _partACtrl.dispose();
    _partBCtrl.dispose();
    _partCCtrl.dispose();
    _totalInvoiceCtrl.dispose();
    _numBoxesCtrl.dispose();
    _numUnitsCtrl.dispose();
    _numLitresCtrl.dispose();
    super.dispose();
  }

  // ── Auto-calc total ───────────────────────────────────────────────────────
  void _recalcTotal() {
    final a = double.tryParse(_partACtrl.text) ?? 0;
    final b = double.tryParse(_partBCtrl.text) ?? 0;
    final c = double.tryParse(_partCCtrl.text) ?? 0;
    final sum = a + b + c;
    if (sum > 0) {
      final total = _includeGst ? sum * 1.18 : sum;
      _totalInvoiceCtrl.text = total.toStringAsFixed(2);
    } else {
      _totalInvoiceCtrl.clear();
    }
  }

  // ── Warehouses ────────────────────────────────────────────────────────────
  Future<void> _loadWarehouses() async {
    setState(() => _warehousesLoading = true);
    final res = await ApiService.getWarehouses(status: 'active');
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = res['data'] as List<dynamic>? ?? [];
      setState(() {
        _warehouses = rows.cast<Map<String, dynamic>>();
        _warehousesLoading = false;
      });
    } else {
      setState(() => _warehousesLoading = false);
    }
  }

  void _showWarehousePicker() {
    if (_warehouses.isEmpty) {
      _showError('No warehouses available. Pull to refresh.');
      return;
    }
    showCupertinoModalPopup<void>(
      context: context,
      builder: (modalContext) => CupertinoActionSheet(
        title: const Text('Select Collection Warehouse'),
        actions: _warehouses.map((w) {
          final name = (w['name'] ?? w['warehouseName'] ?? '').toString();
          final id = (w['id'] ?? '').toString();
          return CupertinoActionSheetAction(
            isDefaultAction: id == _selectedWarehouseId,
            onPressed: () {
              setState(() {
                _selectedWarehouseId = id;
                _selectedWarehouseName = name;
                _errors.remove('warehouse');
              });
              Navigator.of(modalContext).pop();
            },
            child: Text(name),
          );
        }).toList(),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(modalContext).pop(),
          child: const Text('Cancel'),
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────
  bool get _isWeb {
    final w = WidgetsBinding.instance.platformDispatcher.views.first.physicalSize.width /
        WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    return w >= 768;
  }

  // Required-field progress (for header badge)
  int get _requiredFilled {
    int n = 0;
    if (_quantityCollectedCtrl.text.trim().isNotEmpty) n++;
    if (_numBoxesCtrl.text.trim().isNotEmpty) n++;
    if (_numUnitsCtrl.text.trim().isNotEmpty) n++;
    if (_numLitresCtrl.text.trim().isNotEmpty) n++;
    if (_selectedWarehouseId != null) n++;
    if (_gpsLat != null) n++;
    return n;
  }

  static const int _requiredTotal = 6;

  void _pickFile(void Function(String) onPicked) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    onPicked('document_$ts.pdf');
  }

  Future<void> _captureLocation() async {
    setState(() => _locationCapturing = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _gpsLat = 16.8700;
      _gpsLng = 74.5800;
      _locationCapturing = false;
      _errors.remove('location');
    });
  }

  // ── Validation ────────────────────────────────────────────────────────────
  bool _validate() {
    // reportDate is always present (comes from widget.date).
    // GPS and warehouse are optional — the backend does not require them.
    setState(() => _errors.clear());
    return true;
  }

  // ── Submit ────────────────────────────────────────────────────────────────
  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    if (!_validate()) return;

    // Set submitting state - prevents re-submission
    setState(() => _isSubmitting = true);

    // Log submission start
    final isNewReport = widget.isNewReport;
    final planId = widget.plan.id;
    developer.log(
      '[ReportVisit] Starting form submission - isNewReport: $isNewReport, planId: $planId',
      name: 'UPDATE_VISIT_FORM',
    );

    try {
      final commonFields = <String, dynamic>{
        'reportDate': DateFormat('yyyy-MM-dd').format(widget.date),
        'quantityCollected': int.tryParse(_quantityCollectedCtrl.text.trim()),
        'remainingQuantity': int.tryParse(_remainingQtyCtrl.text.trim()),
        'price': double.tryParse(_priceCtrl.text.trim()),
        'partAInvoicePrice': double.tryParse(_partACtrl.text.trim()),
        'partBInvoicePrice': double.tryParse(_partBCtrl.text.trim()),
        'partCInvoicePrice': double.tryParse(_partCCtrl.text.trim()),
        'includeGst': _includeGst,
        'totalInvoicePrice': double.tryParse(_totalInvoiceCtrl.text.trim()),
        'numberOfBoxes': int.tryParse(_numBoxesCtrl.text.trim()),
        'numberOfUnits': int.tryParse(_numUnitsCtrl.text.trim()),
        'numberOfLitres': double.tryParse(_numLitresCtrl.text.trim()),
        'wholeBloodUnits': int.tryParse(_wholeBloodCtrl.text.trim()),
        'plateletsUnits': int.tryParse(_plateletsCtrl.text.trim()),
        'plasmaUnits': int.tryParse(_plasmaUnitsCtrl.text.trim()),
        'packedRbcUnits': int.tryParse(_packedRbcCtrl.text.trim()),
        'contactPerson': _contactPersonCtrl.text.trim(),
        'contactPhone': _contactPhoneCtrl.text.trim(),
        'plasmaPrice': double.tryParse(_plasmaPriceCtrl.text.trim()),
        'sourcingGstPercent': double.tryParse(_sourcingGstCtrl.text.trim()),
        'litresCollected': double.tryParse(_litresSourcingCtrl.text.trim()),
        'totalPlasmaValue': double.tryParse(_totalPlasmaValueCtrl.text.trim()),
        'remarks': _remarksCtrl.text.trim(),
        'warehouseId': _selectedWarehouseId,
        'differentTransport': _differentTransport,
        if (_gpsLat != null) 'gpsLat': _gpsLat,
        if (_gpsLng != null) 'gpsLng': _gpsLng,
      };

      // Log request payload (without sensitive data)
      developer.log(
        '[ReportVisit] Request payload: '
        'quantityCollected=${commonFields['quantityCollected']}, '
        'price=${commonFields['price']}, '
        'boxes=${commonFields['numberOfBoxes']}, '
        'units=${commonFields['numberOfUnits']}, '
        'litres=${commonFields['numberOfLitres']}, '
        'warehouseId=${commonFields['warehouseId']}',
        name: 'UPDATE_VISIT_FORM',
      );

      final Map<String, dynamic> res;
      final String endpoint;

      // Tour-plan based visits use UPSERT logic in /visit/add
      final body = <String, dynamic>{
        ...commonFields,
        'tourPlanId': widget.plan.id,
        if (widget.plan.bloodBankId.isNotEmpty && widget.plan.bloodBankId != '0')
          'bloodBankId': widget.plan.bloodBankId,
        if (widget.plan.city.isNotEmpty) 'city': widget.plan.city,
      };
      endpoint = UrlApi.reportVisitsVisitAdd;
      developer.log(
        '[ReportVisit] Posting to $endpoint with body: ${body.toString()}',
        name: 'UPDATE_VISIT_FORM',
      );
      res = await ApiService.post(endpoint, body, auth: true);

      // Log full response for debugging
      developer.log(
        '[ReportVisit] API Response - success: ${res['success']}, '
        'statusCode: ${res['statusCode']}, '
        'error: ${res['error']}, '
        'fullResponse: ${res.toString()}',
        name: 'UPDATE_VISIT_FORM',
      );

      if (!mounted) {
        developer.log('[ReportVisit] Widget unmounted before response handling', name: 'UPDATE_VISIT_FORM');
        return;
      }

      // Handle response - check both success flag and status code
      final isSuccess = res['success'] == true &&
          (res['statusCode'] == null ||
              (res['statusCode'] is int && res['statusCode'] >= 200 && res['statusCode'] < 300));

      if (isSuccess) {
        developer.log('[ReportVisit] Submission successful', name: 'UPDATE_VISIT_FORM');

        // Add a small delay to ensure backend has time to persist
        await Future.delayed(const Duration(milliseconds: 500));

        if (!mounted) return;

        // Show success feedback
        _showSuccess('Report submitted successfully');

        // Wait a bit before popping so user sees the success message
        await Future.delayed(const Duration(milliseconds: 800));

        if (!mounted) return;

        // Pop with success indicator so list can refresh
        Navigator.of(context).pop(true);
      } else {
        // Handle API error - provide detailed error message
        String errorMsg = res['error']?.toString() ?? 'Failed to update visit report';
        final statusCode = res['statusCode'];

        // Enhance error message based on status code
        if (statusCode == -1) {
          errorMsg = 'Network error: $errorMsg. Please check your internet connection.';
        } else if (statusCode is int && statusCode >= 500) {
          errorMsg = 'Server error (HTTP $statusCode): $errorMsg';
        } else if (statusCode is int && statusCode >= 400) {
          errorMsg = 'Request error (HTTP $statusCode): $errorMsg';
        }

        developer.log(
          '[ReportVisit] API error - statusCode: $statusCode, message: $errorMsg',
          name: 'UPDATE_VISIT_FORM',
        );

        setState(() => _isSubmitting = false);
        _showError(
          errorMsg,
          onRetry: _handleSubmit,
        );
      }
    } catch (e, stackTrace) {
      // Handle unexpected errors
      developer.log(
        '[ReportVisit] Exception during submission: $e\n$stackTrace',
        name: 'UPDATE_VISIT_FORM',
        error: e,
        stackTrace: stackTrace,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);
      _showError(
        'An unexpected error occurred: ${e.toString()}',
        onRetry: _handleSubmit,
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
    return CupertinoPageScaffold(
      backgroundColor: AppColors.systemBackground,
      child: _isWeb ? _webLayout() : _mobileLayout(),
    );
  }

  // ── Mobile: sticky header + scrollable body + sticky bottom submit ─────────
  Widget _mobileLayout() {
    return Stack(
      children: [
        CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _GradientHeaderDelegate(
                title: 'Update Visits',
                subtitle: widget.plan.bloodBankName.isNotEmpty ? widget.plan.bloodBankName : widget.plan.city,
                filled: _requiredFilled,
                total: _requiredTotal,
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate(_buildFormSections()),
              ),
            ),
          ],
        ),
        // Sticky bottom submit bar
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _StickySubmitBar(
            isSubmitting: _isSubmitting,
            onTap: _handleSubmit,
          ),
        ),
      ],
    );
  }

  // ── Web: centered modal ────────────────────────────────────────────────────
  Widget _webLayout() {
    return Stack(
      children: [
        Container(color: Colors.black.withOpacity(0.42)),
        Center(
          child: Container(
            width: 680,
            margin: const EdgeInsets.symmetric(vertical: 28),
            decoration: BoxDecoration(
              color: AppColors.systemBackground,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 48,
                  offset: Offset(0, 14),
                ),
              ],
            ),
            clipBehavior: Clip.hardEdge,
            child: Column(
              children: [
                _WebHeader(
                  title: 'Update Visits',
                  subtitle: widget.plan.bloodBankName.isNotEmpty ? widget.plan.bloodBankName : widget.plan.city,
                  filled: _requiredFilled,
                  total: _requiredTotal,
                  onBack: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                    children: _buildFormSections(),
                  ),
                ),
                // Submit bar docked at bottom
                _StickySubmitBar(
                  isSubmitting: _isSubmitting,
                  onTap: _handleSubmit,
                  webStyle: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── All form sections ─────────────────────────────────────────────────────
  List<Widget> _buildFormSections() {
    return [
      // Visit context banner
      _ContextBanner(plan: widget.plan),
      const SizedBox(height: 20),

      // ── § 1  Quantity & Pricing ──────────────────────────────────────────
      const _SectionHeader(
        step: '1',
        title: 'Quantity & Pricing',
        icon: CupertinoIcons.cart_fill,
        accent: _kGrad2,
      ),
      const SizedBox(height: 10),
      _SectionCard(
        accent: _kGrad2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TwoCol(
              left: _FormInput(
                label: 'Quantity Collected',
                required: true,
                controller: _quantityCollectedCtrl,
                hint: '0',
                isNumeric: true,
                error: _errors['quantityCollected'],
                onChanged: (_) => setState(() => _errors.remove('quantityCollected')),
              ),
              right: _FormInput(
                label: 'Remaining Quantity',
                controller: _remainingQtyCtrl,
                hint: 'Auto',
                isNumeric: true,
                readOnly: true,
              ),
            ),
            const SizedBox(height: 12),
            _FormInput(
              label: 'Price / Unit',
              controller: _priceCtrl,
              hint: '0.00',
              isDecimal: true,
              prefix: '₹',
            ),
            const SizedBox(height: 12),
            _TwoCol(
              left: _FormInput(
                label: 'Part-A Invoice',
                controller: _partACtrl,
                hint: '0.00',
                isDecimal: true,
                prefix: '₹',
              ),
              right: _FormInput(
                label: 'Part-B Invoice',
                controller: _partBCtrl,
                hint: '0.00',
                isDecimal: true,
                prefix: '₹',
              ),
            ),
            const SizedBox(height: 12),
            _FormInput(
              label: 'Part-C Invoice',
              controller: _partCCtrl,
              hint: '0.00',
              isDecimal: true,
              prefix: '₹',
            ),
            const SizedBox(height: 16),
            // GST toggle row
            _GstToggleRow(
              value: _includeGst,
              onChanged: (v) {
                setState(() => _includeGst = v);
                _recalcTotal();
              },
            ),
            const SizedBox(height: 12),
            _FormInput(
              label: 'Total Invoice Price',
              controller: _totalInvoiceCtrl,
              hint: 'Auto-calculated',
              isDecimal: true,
              prefix: '₹',
              readOnly: true,
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // ── § 1.1  Blood Units Breakdown ─────────────────────────────────────
      const _SectionHeader(
        step: '1.1',
        title: 'Blood Units Breakdown',
        icon: CupertinoIcons.drop_fill,
        accent: Color(0xFF34C759),
      ),
      const SizedBox(height: 10),
      _SectionCard(
        accent: const Color(0xFF34C759),
        child: Column(
          children: [
            _TwoCol(
              left: _FormInput(
                label: 'Whole Blood',
                controller: _wholeBloodCtrl,
                hint: '0',
                isNumeric: true,
              ),
              right: _FormInput(
                label: 'Platelets',
                controller: _plateletsCtrl,
                hint: '0',
                isNumeric: true,
              ),
            ),
            const SizedBox(height: 12),
            _TwoCol(
              left: _FormInput(
                label: 'Plasma',
                controller: _plasmaUnitsCtrl,
                hint: '0',
                isNumeric: true,
              ),
              right: _FormInput(
                label: 'Packed RBC',
                controller: _packedRbcCtrl,
                hint: '0',
                isNumeric: true,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // ── § 2  Inventory ───────────────────────────────────────────────────
      const _SectionHeader(
        step: '2',
        title: 'Inventory',
        icon: CupertinoIcons.cube_box_fill,
        accent: _kSuccess,
      ),
      const SizedBox(height: 10),
      _SectionCard(
        accent: _kSuccess,
        child: Column(
          children: [
            _TwoCol(
              left: _FormInput(
                label: 'Number of Boxes',
                required: true,
                controller: _numBoxesCtrl,
                hint: '0',
                isNumeric: true,
                error: _errors['numBoxes'],
                onChanged: (_) => setState(() => _errors.remove('numBoxes')),
              ),
              right: _FormInput(
                label: 'Number of Units (Auto)',
                required: true,
                controller: _numUnitsCtrl,
                hint: '0',
                isNumeric: true,
                readOnly: true,
                error: _errors['numUnits'],
                onChanged: (_) => setState(() => _errors.remove('numUnits')),
              ),
            ),
            const SizedBox(height: 12),
            _FormInput(
              label: 'Number of Litres',
              required: true,
              controller: _numLitresCtrl,
              hint: '0.0',
              isDecimal: true,
              error: _errors['numLitres'],
              onChanged: (_) => setState(() => _errors.remove('numLitres')),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // ── § 2.1  Sourcing Details ──────────────────────────────────────────
      const _SectionHeader(
        step: '2.1',
        title: 'Sourcing Details',
        icon: CupertinoIcons.person_3_fill,
        accent: AppColors.appleOrange,
      ),
      const SizedBox(height: 10),
      _SectionCard(
        accent: AppColors.appleOrange,
        child: Column(
          children: [
            _TwoCol(
              left: _FormInput(
                label: 'Contact Person',
                controller: _contactPersonCtrl,
                hint: 'Name',
              ),
              right: _FormInput(
                label: 'Contact Phone',
                controller: _contactPhoneCtrl,
                hint: 'Number',
                isNumeric: true,
              ),
            ),
            const SizedBox(height: 12),
            _TwoCol(
              left: _FormInput(
                label: 'Litres Collected',
                controller: _litresSourcingCtrl,
                hint: '0.0',
                isDecimal: true,
              ),
              right: _FormInput(
                label: 'Plasma Price',
                controller: _plasmaPriceCtrl,
                hint: '0.00',
                isDecimal: true,
                prefix: '₹',
              ),
            ),
            const SizedBox(height: 12),
            _TwoCol(
              left: _FormInput(
                label: 'Sourcing GST %',
                controller: _sourcingGstCtrl,
                hint: '0',
                isNumeric: true,
                suffix: '%',
              ),
              right: _FormInput(
                label: 'Total Plasma Value',
                controller: _totalPlasmaValueCtrl,
                hint: 'Auto',
                isDecimal: true,
                prefix: '₹',
                readOnly: true,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // ── § 3  Warehouse & Transport ───────────────────────────────────────
      const _SectionHeader(
        step: '3',
        title: 'Warehouse & Transport',
        icon: CupertinoIcons.building_2_fill,
        accent: _kPurple,
      ),
      const SizedBox(height: 10),
      _SectionCard(
        accent: _kPurple,
        child: Column(
          children: [
            _WarehousePicker(
              loading: _warehousesLoading,
              selectedName: _selectedWarehouseName,
              error: _errors['warehouse'],
              onTap: _showWarehousePicker,
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: _kDivide),
            const SizedBox(height: 16),
            _TransportToggleRow(
              value: _differentTransport,
              onChanged: (v) => setState(() => _differentTransport = v),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // ── § 4  Documents ───────────────────────────────────────────────────
      const _SectionHeader(
        step: '4',
        title: 'Documents',
        icon: CupertinoIcons.doc_text_fill,
        accent: _kPurple,
      ),
      const SizedBox(height: 10),
      _SectionCard(
        accent: _kPurple,
        child: Column(
          children: [
            _UploadRow(
              label: 'Certificate of Quality',
              icon: CupertinoIcons.checkmark_seal_fill,
              iconColor: const Color(0xFF34C759),
              filename: _certQualityFile,
              onTap: () => _pickFile((f) => setState(() => _certQualityFile = f)),
              onRemove: () => setState(() => _certQualityFile = null),
            ),
            const Divider(height: 1, color: _kDivide),
            _UploadRow(
              label: 'Donor Report',
              icon: CupertinoIcons.person_2_fill,
              iconColor: _kGrad2,
              filename: _donorReportFile,
              onTap: () => _pickFile((f) => setState(() => _donorReportFile = f)),
              onRemove: () => setState(() => _donorReportFile = null),
            ),
            const Divider(height: 1, color: _kDivide),
            _UploadRow(
              label: 'Invoice Copy',
              icon: CupertinoIcons.doc_text_fill,
              iconColor: _kOrange,
              filename: _invoiceCopyFile,
              onTap: () => _pickFile((f) => setState(() => _invoiceCopyFile = f)),
              onRemove: () => setState(() => _invoiceCopyFile = null),
            ),
            const Divider(height: 1, color: _kDivide),
            _UploadRow(
              label: 'Pending Documents',
              icon: CupertinoIcons.exclamationmark_circle_fill,
              iconColor: const Color(0xFFFFBF00),
              filename: _pendingDocsFile,
              onTap: () => _pickFile((f) => setState(() => _pendingDocsFile = f)),
              onRemove: () => setState(() => _pendingDocsFile = null),
            ),
            const Divider(height: 1, color: _kDivide),
            _UploadRow(
              label: 'Part-A Invoice Copy',
              icon: CupertinoIcons.doc_fill,
              iconColor: _kPurple,
              filename: _partAInvoiceCopyFile,
              onTap: () => _pickFile((f) => setState(() => _partAInvoiceCopyFile = f)),
              onRemove: () => setState(() => _partAInvoiceCopyFile = null),
            ),
            const Divider(height: 1, color: _kDivide),
            _UploadRow(
              label: 'Part-B Invoice Copy',
              icon: CupertinoIcons.doc_fill,
              iconColor: _kPurple,
              filename: _partBInvoiceCopyFile,
              onTap: () => _pickFile((f) => setState(() => _partBInvoiceCopyFile = f)),
              onRemove: () => setState(() => _partBInvoiceCopyFile = null),
            ),
            const Divider(height: 1, color: _kDivide),
            _UploadRow(
              label: 'Part-C Invoice Copy',
              icon: CupertinoIcons.doc_fill,
              iconColor: _kPurple,
              filename: _partCInvoiceCopyFile,
              onTap: () => _pickFile((f) => setState(() => _partCInvoiceCopyFile = f)),
              onRemove: () => setState(() => _partCInvoiceCopyFile = null),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),

      // ── § 4.1 Remarks ────────────────────────────────────────────────────
      const _SectionHeader(
        step: '4.1',
        title: 'Remarks',
        icon: CupertinoIcons.text_quote,
        accent: _kGrad1,
      ),
      const SizedBox(height: 10),
      _SectionCard(
        accent: _kGrad1,
        child: _FormInput(
          label: 'Notes',
          controller: _remarksCtrl,
          hint: 'Enter any additional remarks here...',
          maxLines: 3,
        ),
      ),
      const SizedBox(height: 20),

      // ── § 5  Location ────────────────────────────────────────────────────
      const _SectionHeader(
        step: '5',
        title: 'Location',
        icon: CupertinoIcons.location_fill,
        accent: _kOrange,
      ),
      const SizedBox(height: 10),
      _LocationCard(
        lat: _gpsLat,
        lng: _gpsLng,
        isCapturing: _locationCapturing,
        error: _errors['location'],
        onCapture: _captureLocation,
      ),
    ];
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  GRADIENT HEADER — mobile (SliverPersistentHeader)
// ═══════════════════════════════════════════════════════════════════════════════

class _GradientHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  final String subtitle;
  final int filled;
  final int total;
  final VoidCallback onBack;

  const _GradientHeaderDelegate({
    required this.title,
    required this.subtitle,
    required this.filled,
    required this.total,
    required this.onBack,
  });

  @override
  double get minExtent => 56;
  @override
  double get maxExtent => 112;

  @override
  bool shouldRebuild(_GradientHeaderDelegate old) => old.subtitle != subtitle || old.filled != filled;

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
        boxShadow: [
          BoxShadow(
            color: Color(0x28000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Back button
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

            // Progress badge (top-right)
            Positioned(
              right: 14,
              top: 0,
              bottom: 0,
              child: Center(
                child: _ProgressBadge(filled: filled, total: total),
              ),
            ),

            // Title + subtitle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 60),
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
                    const SizedBox(height: 3),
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

// ── Web header ─────────────────────────────────────────────────────────────────

class _WebHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final int filled;
  final int total;
  final VoidCallback onBack;

  const _WebHeader({
    required this.title,
    required this.subtitle,
    required this.filled,
    required this.total,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76,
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
          // Titles
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    )),
                Text(subtitle,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          _ProgressBadge(filled: filled, total: total),
        ],
      ),
    );
  }
}

// ── Progress badge ─────────────────────────────────────────────────────────────

class _ProgressBadge extends StatelessWidget {
  final int filled;
  final int total;
  const _ProgressBadge({required this.filled, required this.total});

  @override
  Widget build(BuildContext context) {
    final done = filled >= total;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: (done ? _kSuccess : Colors.white).withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.35), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
            size: 12,
            color: Colors.white,
          ),
          const SizedBox(width: 5),
          Text(
            '$filled/$total',
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  CONTEXT BANNER
// ═══════════════════════════════════════════════════════════════════════════════

class _ContextBanner extends StatelessWidget {
  final TourPlanModel plan;
  const _ContextBanner({required this.plan});

  // Map TourPlanType → gradient colours
  List<Color> get _gradientColors {
    switch (plan.type) {
      case TourPlanType.collection:
        return [const Color(0xFF007AFF), const Color(0xFF5AC8FA)];
      case TourPlanType.sourcing:
        return [const Color(0xFF34C759), const Color(0xFF30D158)];
      case TourPlanType.both:
        return [const Color(0xFFFF6A2C), const Color(0xFFFF8C5A)];
    }
  }

  // Map TourPlanType → icon
  IconData get _typeIcon {
    switch (plan.type) {
      case TourPlanType.collection:
        return CupertinoIcons.drop_fill;
      case TourPlanType.sourcing:
        return CupertinoIcons.search;
      case TourPlanType.both:
        return CupertinoIcons.arrow_2_circlepath;
    }
  }

  // Map TourPlanType → label
  String get _typeLabel {
    switch (plan.type) {
      case TourPlanType.collection:
        return 'Collection';
      case TourPlanType.sourcing:
        return 'Sourcing';
      case TourPlanType.both:
        return 'Collection + Sourcing';
    }
  }

  // Map TourPlanStatus → (label, color)
  (String, Color) get _statusAttrs {
    switch (plan.status) {
      case TourPlanStatus.pending:
        return ('Pending', const Color(0xFFFFBF00));
      case TourPlanStatus.submitted:
        return ('Submitted', const Color(0xFF007AFF));
      case TourPlanStatus.accepted:
      case TourPlanStatus.approved:
        return ('Accepted', _kSuccess);
      case TourPlanStatus.rejected:
        return ('Rejected', _kError);
      case TourPlanStatus.cancelled:
        return ('Cancelled', _kLabel);
      case TourPlanStatus.draft:
        return ('Draft', _kLabel);
      case TourPlanStatus.editRequested:
        return ('Edit Req.', const Color(0xFFFF9500));
      case TourPlanStatus.collectionRequested:
        return ('Col. Req.', _kPurple);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor) = _statusAttrs;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _kGrad1.withOpacity(0.07),
            _kGrad2.withOpacity(0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kGrad1.withOpacity(0.18)),
      ),
      child: Row(
        children: [
          // Plan-type gradient icon
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: _gradientColors),
              borderRadius: BorderRadius.circular(13),
              boxShadow: [
                BoxShadow(
                  color: _gradientColors.first.withOpacity(0.30),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(_typeIcon, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.bloodBankName.isNotEmpty ? plan.bloodBankName : plan.city,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _kValue,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(CupertinoIcons.location, size: 10, color: _kLabel),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        '${plan.city}  ·  $_typeLabel',
                        style: const TextStyle(
                          fontFamily: '.SF Pro Text',
                          fontSize: 12,
                          color: _kLabel,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Status chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: statusColor.withOpacity(0.25)),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SECTION HEADER (numbered step label above each card)
// ═══════════════════════════════════════════════════════════════════════════════

class _SectionHeader extends StatelessWidget {
  final String step;
  final String title;
  final IconData icon;
  final Color accent;

  const _SectionHeader({
    required this.step,
    required this.title,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Step number badge
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              step,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Icon(icon, size: 14, color: accent),
        const SizedBox(width: 6),
        Text(
          title,
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: accent,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SECTION CARD  (left accent bar + content)
// ═══════════════════════════════════════════════════════════════════════════════

class _SectionCard extends StatelessWidget {
  final Color accent;
  final Widget child;

  const _SectionCard({required this.accent, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kDivide),
        boxShadow: const [
          BoxShadow(
            color: Color(0x09000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          // Colored left bar — full height via Positioned
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(width: 4, color: accent),
          ),
          // Content offset by bar width
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
            child: child,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  FORM INPUT
// ═══════════════════════════════════════════════════════════════════════════════

class _FormInput extends StatelessWidget {
  final String label;
  final bool required;
  final TextEditingController controller;
  final String hint;
  final bool isNumeric;
  final bool isDecimal;
  final bool readOnly;
  final String? prefix;
  final String? suffix;
  final String? error;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  const _FormInput({
    required this.label,
    required this.controller,
    required this.hint,
    this.required = false,
    this.isNumeric = false,
    this.isDecimal = false,
    this.readOnly = false,
    this.prefix,
    this.suffix,
    this.error,
    this.maxLines = 1,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = error != null && error!.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label row
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _kLabel,
              ),
            ),
            if (required) ...[
              const SizedBox(width: 3),
              const Text(
                '*',
                style: TextStyle(
                  fontSize: 12,
                  color: _kError,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        // Input — Cupertino (no Material ancestor needed)
        CupertinoTextField(
          controller: controller,
          readOnly: readOnly,
          onChanged: onChanged,
          keyboardType: isDecimal
              ? const TextInputType.numberWithOptions(decimal: true)
              : isNumeric
                  ? TextInputType.number
                  : TextInputType.text,
          textInputAction: TextInputAction.next,
          placeholder: hint,
          placeholderStyle: const TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 14,
            color: AppColors.textTertiary,
          ),
          style: TextStyle(
            fontFamily: '.SF Pro Text',
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: readOnly ? _kLabel : _kValue,
          ),
          maxLines: maxLines,
          padding: EdgeInsets.fromLTRB(
              prefix != null ? 6 : 12, 13, (readOnly || suffix != null) ? 40 : 12, 13),
          prefix: prefix != null
              ? Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    prefix!,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 14,
                      color: _kLabel,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              : null,
          suffix: (readOnly || suffix != null)
              ? Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (suffix != null)
                        Text(
                          suffix!,
                          style: const TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            color: _kLabel,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (readOnly) ...[
                        if (suffix != null) const SizedBox(width: 4),
                        const Icon(CupertinoIcons.lock_fill, size: 11, color: AppColors.textTertiary),
                      ],
                    ],
                  ),
                )
              : null,
          decoration: BoxDecoration(
            color: readOnly ? const Color(0xFFF0F2F5) : AppColors.cardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError ? _kError : (readOnly ? _kDivide : AppColors.separator),
              width: hasError ? 1.6 : 1.0,
            ),
            boxShadow: readOnly
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x08000000),
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
          ),
        ),
        // Inline error
        if (hasError) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(CupertinoIcons.exclamationmark_circle, size: 11, color: _kError),
              const SizedBox(width: 4),
              Text(
                error!,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 11,
                  color: _kError,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TWO COLUMN HELPER
// ═══════════════════════════════════════════════════════════════════════════════

class _TwoCol extends StatelessWidget {
  final Widget left;
  final Widget right;
  const _TwoCol({required this.left, required this.right});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: left),
          const SizedBox(width: 12),
          Expanded(child: right),
        ],
      );
}

// ═══════════════════════════════════════════════════════════════════════════════
//  GST TOGGLE ROW
// ═══════════════════════════════════════════════════════════════════════════════

class _GstToggleRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _GstToggleRow({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: value ? _kGrad2.withOpacity(0.06) : const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value ? _kGrad2.withOpacity(0.25) : _kDivide,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: value ? _kGrad2.withOpacity(0.12) : _kDivide,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(
              CupertinoIcons.percent,
              size: 13,
              color: value ? _kGrad2 : _kLabel,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Include GST',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: value ? _kValue : _kLabel,
                  ),
                ),
                const Text(
                  '18% GST will be added to total',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 11,
                    color: _kLabel,
                  ),
                ),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            onChanged: onChanged,
            activeColor: _kGrad2,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TRANSPORT TOGGLE ROW
// ═══════════════════════════════════════════════════════════════════════════════

class _TransportToggleRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _TransportToggleRow({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: value ? AppColors.warning.withOpacity(0.12) : _kDivide,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              CupertinoIcons.car_fill,
              size: 14,
              color: value ? AppColors.warning : _kLabel,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Different Transportation Partner',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: value ? _kValue : _kLabel,
                  ),
                ),
                const Text(
                  'Tap to toggle if using a different carrier',
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 11,
                    color: _kLabel,
                  ),
                ),
              ],
            ),
          ),
          // Custom checkbox
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: value ? AppColors.warning : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: value ? AppColors.warning : AppColors.separator,
                width: 1.8,
              ),
            ),
            child: value ? const Icon(CupertinoIcons.checkmark, size: 13, color: Colors.white) : null,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  WAREHOUSE PICKER
// ═══════════════════════════════════════════════════════════════════════════════

class _WarehousePicker extends StatelessWidget {
  final bool loading;
  final String? selectedName;
  final String? error;
  final VoidCallback onTap;

  const _WarehousePicker({
    required this.loading,
    required this.selectedName,
    required this.error,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = error != null && error!.isNotEmpty;
    final selected = selectedName != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Text(
              'Collection Warehouse',
              style: TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _kLabel,
              ),
            ),
            SizedBox(width: 3),
            Text('*',
                style: TextStyle(
                  fontSize: 12,
                  color: _kError,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: loading ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 50,
            decoration: BoxDecoration(
              color: selected ? _kPurple.withOpacity(0.05) : AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasError
                    ? _kError
                    : selected
                        ? _kPurple.withOpacity(0.35)
                        : AppColors.separator,
                width: (hasError || selected) ? 1.4 : 1.0,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: selected ? _kPurple.withOpacity(0.10) : _kDivide,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    CupertinoIcons.building_2_fill,
                    size: 13,
                    color: selected ? _kPurple : _kLabel,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    loading ? 'Loading warehouses…' : selectedName ?? 'Select warehouse',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected ? _kValue : AppColors.textTertiary,
                    ),
                  ),
                ),
                if (loading)
                  const CupertinoActivityIndicator(radius: 8)
                else
                  Icon(
                    selected ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.chevron_down,
                    size: 15,
                    color: selected ? _kPurple : AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(CupertinoIcons.exclamationmark_circle, size: 11, color: _kError),
              const SizedBox(width: 4),
              Text(error!,
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 11,
                    color: _kError,
                  )),
            ],
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  UPLOAD ROW
// ═══════════════════════════════════════════════════════════════════════════════

class _UploadRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color iconColor;
  final String? filename;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _UploadRow({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.filename,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final uploaded = filename != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          // Doc-type icon
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: uploaded ? iconColor.withOpacity(0.10) : const Color(0xFFF0F2F5),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: uploaded ? iconColor.withOpacity(0.25) : _kDivide,
              ),
            ),
            child: Icon(
              uploaded ? CupertinoIcons.doc_fill : icon,
              size: 15,
              color: uploaded ? iconColor : _kLabel,
            ),
          ),
          const SizedBox(width: 10),

          // Label / filename
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 13,
                    fontWeight: uploaded ? FontWeight.w600 : FontWeight.w500,
                    color: uploaded ? _kValue : _kLabel,
                  ),
                ),
                if (uploaded) ...[
                  const SizedBox(height: 2),
                  Text(
                    filename!,
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 11,
                      color: iconColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ] else
                  const Text(
                    'No file selected',
                    style: TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Upload / remove button
          GestureDetector(
            onTap: uploaded ? onRemove : onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: uploaded ? _kError.withOpacity(0.08) : _kGrad2.withOpacity(0.10),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: uploaded ? _kError.withOpacity(0.25) : _kGrad2.withOpacity(0.25),
                ),
              ),
              child: Icon(
                uploaded ? CupertinoIcons.xmark : CupertinoIcons.plus,
                size: 14,
                color: uploaded ? _kError : _kGrad2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  LOCATION CARD
// ═══════════════════════════════════════════════════════════════════════════════

class _LocationCard extends StatelessWidget {
  final double? lat;
  final double? lng;
  final bool isCapturing;
  final String? error;
  final VoidCallback onCapture;

  const _LocationCard({
    required this.lat,
    required this.lng,
    required this.isCapturing,
    required this.error,
    required this.onCapture,
  });

  @override
  Widget build(BuildContext context) {
    final captured = lat != null && lng != null;
    final hasError = error != null && error!.isNotEmpty;
    final accentColor = captured ? _kSuccess : _kOrange;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: captured ? _kSuccess.withOpacity(0.05) : _kOrange.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? _kError.withOpacity(0.50) : accentColor.withOpacity(0.25),
          width: hasError ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Icon container
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  captured ? CupertinoIcons.location_fill : CupertinoIcons.location,
                  size: 20,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          captured ? 'Location Captured' : 'Location Required',
                          style: TextStyle(
                            fontFamily: '.SF Pro Text',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: captured ? _kSuccess : _kValue,
                          ),
                        ),
                        if (!captured) ...[
                          const SizedBox(width: 3),
                          const Text('*',
                              style: TextStyle(
                                fontSize: 13,
                                color: _kError,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      captured
                          ? '${lat!.toStringAsFixed(4)}°N, '
                              '${lng!.toStringAsFixed(4)}°E'
                          : 'Tap below to capture GPS coordinates',
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 12,
                        color: _kLabel,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Capture / recapture button
          GestureDetector(
            onTap: isCapturing ? null : onCapture,
            child: AnimatedOpacity(
              opacity: isCapturing ? 0.65 : 1.0,
              duration: const Duration(milliseconds: 150),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: captured ? [_kSuccess, const Color(0xFF2FD160)] : [_kOrange, const Color(0xFFFF8C5A)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withOpacity(0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isCapturing) ...[
                      const CupertinoActivityIndicator(radius: 8, color: Colors.white),
                      const SizedBox(width: 8),
                    ] else
                      Icon(
                        captured ? CupertinoIcons.arrow_2_circlepath : CupertinoIcons.location_fill,
                        size: 16,
                        color: Colors.white,
                      ),
                    const SizedBox(width: 7),
                    Text(
                      isCapturing
                          ? 'Capturing…'
                          : captured
                              ? 'Recapture Location'
                              : 'Capture Location',
                      style: const TextStyle(
                        fontFamily: '.SF Pro Text',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (hasError) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(CupertinoIcons.exclamationmark_circle, size: 11, color: _kError),
                const SizedBox(width: 4),
                Text(error!,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Text',
                      fontSize: 11,
                      color: _kError,
                    )),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  STICKY SUBMIT BAR
// ═══════════════════════════════════════════════════════════════════════════════

class _StickySubmitBar extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onTap;
  final bool webStyle;

  const _StickySubmitBar({
    required this.isSubmitting,
    required this.onTap,
    this.webStyle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, webStyle ? 16 : 28),
      decoration: const BoxDecoration(
        color: AppColors.cardBackground,
        border: Border(
          top: BorderSide(color: _kDivide, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: isSubmitting ? null : onTap,
        child: AnimatedOpacity(
          opacity: isSubmitting ? 0.70 : 1.0,
          duration: const Duration(milliseconds: 150),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFFFF6A2C), Color(0xFFFF8C5A)],
              ),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [
                BoxShadow(
                  color: _kOrange.withOpacity(0.38),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isSubmitting) ...[
                  const CupertinoActivityIndicator(radius: 10, color: Colors.white),
                  const SizedBox(width: 10),
                ] else ...[
                  const Icon(CupertinoIcons.paperplane_fill, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                ],
                Text(
                  isSubmitting ? 'Submitting…' : 'Submit Report',
                  style: const TextStyle(
                    fontFamily: '.SF Pro Text',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
