import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/network/api_service.dart';
import '../../url_api.dart';

// ── Models ────────────────────────────────────────────────────────────────────

class _CollectionRow {
  final int id;
  final int slNo;
  final String executive;
  final String bloodBankName;
  final String visitDate;
  final String visitTime;
  final String quantity;
  final String status;
  final String remarks;
  final bool hasVehicle;

  const _CollectionRow({
    required this.id,
    required this.slNo,
    required this.executive,
    required this.bloodBankName,
    required this.visitDate,
    required this.visitTime,
    required this.quantity,
    required this.status,
    required this.remarks,
    required this.hasVehicle,
  });

  factory _CollectionRow.fromJson(Map<String, dynamic> j) => _CollectionRow(
        id: int.tryParse(j['id']?.toString() ?? '') ?? 0,
        slNo: int.tryParse(j['sl_no']?.toString() ?? '') ?? 0,
        executive: j['executive']?.toString() ?? '-',
        bloodBankName: j['blood_bank_name']?.toString() ?? '-',
        visitDate: j['visit_date']?.toString() ?? '-',
        visitTime: j['visit_time']?.toString() ?? '-',
        quantity: j['quantity']?.toString() ?? '-',
        status: j['status']?.toString() ?? '-',
        remarks: j['remarks']?.toString() ?? 'N/A',
        hasVehicle: j['has_vehicle'] == true,
      );
}

class _DropdownOption {
  final int id;
  final String label;
  const _DropdownOption({required this.id, required this.label});
}

// ── Page ──────────────────────────────────────────────────────────────────────

class CollectionRequestsPage extends StatefulWidget {
  const CollectionRequestsPage({super.key});

  @override
  State<CollectionRequestsPage> createState() => _CollectionRequestsPageState();
}

class _CollectionRequestsPageState extends State<CollectionRequestsPage> {
  bool _loading = true;
  String? _error;
  List<_CollectionRow> _rows = [];

  @override
  void initState() {
    super.initState();
    _loadList();
  }

  Future<void> _loadList() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiService.get(UrlApi.collectionRequestsList);
      if (res['success'] == true) {
        final list = (res['data'] as List? ?? []);
        setState(() {
          _rows = list
              .map((j) => _CollectionRow.fromJson(j as Map<String, dynamic>))
              .toList();
          _loading = false;
        });
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Failed to load';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return const Color(0xFF34C759);
      case 'pending':
        return const Color(0xFFFF9500);
      case 'rejected':
        return const Color(0xFFFF3B30);
      default:
        return AppColors.textSecondary;
    }
  }

  void _showViewDialog(int id) async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => _ViewDialog(tourPlanId: id),
    );
    if (submitted == true) _loadList();
  }

  void _showAddVehicleDialog(int id) async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => _AddVehicleDialog(tourPlanId: id),
    );
    if (submitted == true) _loadList();
  }

@override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Collection Requests',
                          style: AppTypography.title1.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'TP Collections / Collection Requests',
                          style: AppTypography.subheadline
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(CupertinoIcons.refresh),
                    color: AppColors.primary,
                    onPressed: _loadList,
                    tooltip: 'Refresh',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle,
                size: 48, color: AppColors.danger),
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
            const SizedBox(height: 12),
            TextButton(onPressed: _loadList, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_rows.isEmpty) {
      return const Center(
        child: Text('No collection requests found.',
            style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return _CollectionTable(
      rows: _rows,
      statusColor: _statusColor,
      onView: _showViewDialog,
      onAddVehicle: _showAddVehicleDialog,
    );
  }
}

// ── Table ─────────────────────────────────────────────────────────────────────

class _CollectionTable extends StatelessWidget {
  final List<_CollectionRow> rows;
  final Color Function(String) statusColor;
  final void Function(int) onView;
  final void Function(int) onAddVehicle;

  const _CollectionTable({
    required this.rows,
    required this.statusColor,
    required this.onView,
    required this.onAddVehicle,
  });

  static const _headers = [
    'ID',
    'Executive',
    'Blood Bank',
    'Visit Date',
    'Visit Time',
    'Quantity',
    'Status',
    'Remarks',
    'Actions',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.separator),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(AppColors.systemBackground),
            headingTextStyle: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
            dataTextStyle: AppTypography.subheadline.copyWith(
              color: AppColors.textPrimary,
            ),
            dividerThickness: 0.5,
            columnSpacing: 20,
            columns: _headers
                .map((h) => DataColumn(label: Text(h.toUpperCase())))
                .toList(),
            rows: rows.map(_buildRow).toList(),
          ),
        ),
      ),
    );
  }

  DataRow _buildRow(_CollectionRow row) {
    final sc = statusColor(row.status);
    return DataRow(cells: [
      DataCell(Text('#${row.id}',
          style: const TextStyle(fontWeight: FontWeight.w600))),
      DataCell(Text(row.executive)),
      DataCell(SizedBox(
        width: 160,
        child: Text(row.bloodBankName, overflow: TextOverflow.ellipsis),
      )),
      DataCell(Text(row.visitDate)),
      DataCell(Text(row.visitTime)),
      DataCell(Text(row.quantity)),
      DataCell(Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: sc.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          row.status,
          style: TextStyle(
            color: sc,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      )),
      DataCell(SizedBox(
        width: 120,
        child: Text(row.remarks, overflow: TextOverflow.ellipsis),
      )),
      DataCell(_GearMenu(
        hasVehicle: row.hasVehicle,
        onView: () => onView(row.id),
        onAddVehicle: () => onAddVehicle(row.id),
      )),
    ]);
  }
}

// ── Gear Dropdown ─────────────────────────────────────────────────────────────

class _GearMenu extends StatelessWidget {
  final bool hasVehicle;
  final VoidCallback onView;
  final VoidCallback onAddVehicle;

  const _GearMenu({
    required this.hasVehicle,
    required this.onView,
    required this.onAddVehicle,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(CupertinoIcons.gear_alt_fill,
          size: 20, color: AppColors.textSecondary),
      onSelected: (val) {
        if (val == 'view') onView();
        if (val == 'add_vehicle') onAddVehicle();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'add_vehicle',
          child: Row(children: [
            Icon(
              CupertinoIcons.car_fill,
              size: 16,
              color: hasVehicle ? AppColors.primary : AppColors.textPrimary,
            ),
            const SizedBox(width: 8),
            Text(
              hasVehicle ? 'Edit Vehicle Details' : 'Add Vehicle Details',
              style: TextStyle(
                color: hasVehicle ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ]),
        ),
        const PopupMenuItem(
          value: 'view',
          child: Row(children: [
            Icon(CupertinoIcons.eye_fill, size: 16),
            SizedBox(width: 8),
            Text('View'),
          ]),
        ),
      ],
    );
  }
}

// ── View Dialog ───────────────────────────────────────────────────────────────

class _ViewDialog extends StatefulWidget {
  final int tourPlanId;
  const _ViewDialog({required this.tourPlanId});

  @override
  State<_ViewDialog> createState() => _ViewDialogState();
}

class _ViewDialogState extends State<_ViewDialog> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiService.get(
          UrlApi.collectionRequestDetail(widget.tourPlanId));
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _data = res['data'] as Map<String, dynamic>;
          _loading = false;
        });
      } else {
        setState(() {
          _error = res['error']?.toString() ?? 'Failed to load';
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Widget _row(String label, String? value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 180,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500)),
            ),
            Expanded(
              child: Text(value ?? '-',
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(title,
            style: const TextStyle(
                color: AppColors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5)),
      );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.doc_text_fill,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Collection Request Detail',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(CupertinoIcons.xmark_circle_fill,
                        color: Colors.white70, size: 20),
                  ),
                ],
              ),
            ),
            // Body
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.danger)),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: _buildContent(_data!),
                ),
              ),
            // Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> d) {
    final hasVehicle = d['vehicle_detail_id'] != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _section('TOUR PLAN INFO'),
        _row('ID', '#${d['id']}'),
        _row('Blood Bank', d['blood_bank_name']?.toString()),
        _row('City', d['city']?.toString()),
        _row('Executive', d['executive']?.toString()),
        _row('Executive Role', d['executive_role']?.toString()),
        _row('Visit Date', d['visit_date']?.toString()),
        _row('Visit Time', d['visit_time']?.toString()),
        _row('Quantity', d['quantity']?.toString()),
        _row('Status', d['status']?.toString()),
        _row('Remarks', d['remarks']?.toString()),
        if (d['rejection_remarks'] != null)
          _row('Rejection Remarks', d['rejection_remarks']?.toString()),
        _section('COLLECTION REPORT'),
        _row('Boxes Count', d['boxes_count']?.toString()),
        _row('Transport Mode', d['transport_mode']?.toString()),
        _row('Warehouse', d['cr_warehouse_name']?.toString()),
        _row('Invoice Price', d['total_invoice_price']?.toString()),
        _row('Litres Collected', d['litres_collected']?.toString()),
        _section('VEHICLE DETAILS'),
        if (!hasVehicle)
          const Text('No vehicle assigned yet.',
              style: TextStyle(color: AppColors.textTertiary, fontSize: 13))
        else ...[
          _row('Warehouse', d['warehouse_name']?.toString()),
          _row('Transport Partner', d['transport_partner_name']?.toString()),
          _row('Vehicle Number', d['vehicle_number']?.toString()),
          _row('Driver Name', d['driver_name']?.toString()),
          _row('Contact Number', d['contact_number']?.toString()),
          _row('Email', d['email_id']?.toString()),
          _row('Alternate Mobile', d['alternate_mobile_no']?.toString()),
          _row('Vehicle Remarks', d['vehicle_remarks']?.toString()),
        ],
      ],
    );
  }
}

// ── Add Vehicle Dialog ────────────────────────────────────────────────────────

class _AddVehicleDialog extends StatefulWidget {
  final int tourPlanId;
  const _AddVehicleDialog({required this.tourPlanId});

  @override
  State<_AddVehicleDialog> createState() => _AddVehicleDialogState();
}

class _AddVehicleDialogState extends State<_AddVehicleDialog> {
  bool _loadingDropdowns = true;
  List<_DropdownOption> _warehouses = [];
  List<_DropdownOption> _transportPartners = [];

  final _formKey = GlobalKey<FormState>();
  _DropdownOption? _warehouse;
  _DropdownOption? _transportPartner;
  final _vehicleNumberCtrl = TextEditingController();
  final _driverNameCtrl = TextEditingController();
  final _contactNumberCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _altMobileCtrl = TextEditingController();
  final _remarksCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadDropdowns();
  }

  Future<void> _loadDropdowns() async {
    try {
      final results = await Future.wait([
        ApiService.get(UrlApi.collectionRequestWarehouses),
        ApiService.get(UrlApi.collectionRequestTransportPartners),
      ]);
      if (!mounted) return;
      setState(() {
        _warehouses = (results[0]['data'] as List? ?? [])
            .map((w) => _DropdownOption(
                  id: int.tryParse(w['id']?.toString() ?? '') ?? 0,
                  label: w['display_name']?.toString() ?? '',
                ))
            .toList();
        _transportPartners = (results[1]['data'] as List? ?? [])
            .map((p) => _DropdownOption(
                  id: int.tryParse(p['id']?.toString() ?? '') ?? 0,
                  label: p['name']?.toString() ?? '',
                ))
            .toList();
        _loadingDropdowns = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingDropdowns = false);
    }
  }

  @override
  void dispose() {
    _vehicleNumberCtrl.dispose();
    _driverNameCtrl.dispose();
    _contactNumberCtrl.dispose();
    _emailCtrl.dispose();
    _altMobileCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final body = {
        'collection_request_id': widget.tourPlanId,
        'collection_warehouse_id': _warehouse?.id,
        'transport_partner_id': _transportPartner?.id,
        'vehicle_number': _vehicleNumberCtrl.text.trim(),
        'driver_name': _driverNameCtrl.text.trim(),
        'contact_number': _contactNumberCtrl.text.trim(),
        'email_id': _emailCtrl.text.trim().isEmpty
            ? null
            : _emailCtrl.text.trim(),
        'alternate_mobile_no': _altMobileCtrl.text.trim().isEmpty
            ? null
            : _altMobileCtrl.text.trim(),
        'remarks': _remarksCtrl.text.trim().isEmpty
            ? null
            : _remarksCtrl.text.trim(),
      };
      final res = await ApiService.post(
          UrlApi.collectionRequestAddVehicle, body,
          auth: true);
      if (!mounted) return;
      if (res['success'] == true) {
        Navigator.pop(context, true);
      } else {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(res['error']?.toString() ?? 'Failed to save')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Widget _field(
    String label,
    TextEditingController ctrl, {
    bool required = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border:
              OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          isDense: true,
        ),
        validator: required
            ? (v) => (v == null || v.trim().isEmpty)
                ? '$label is required'
                : null
            : null,
      ),
    );
  }

  Widget _dropdown(
    String label,
    _DropdownOption? value,
    List<_DropdownOption> items,
    void Function(_DropdownOption?) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<_DropdownOption>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border:
              OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          isDense: true,
        ),
        hint: Text('Choose $label'),
        items: items
            .map((o) => DropdownMenuItem<_DropdownOption>(
                  value: o,
                  child: Text(o.label,
                      overflow: TextOverflow.ellipsis),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.car_fill,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Add Vehicle Details',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(CupertinoIcons.xmark_circle_fill,
                        color: Colors.white70, size: 20),
                  ),
                ],
              ),
            ),
            if (_loadingDropdowns)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              )
            else
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _dropdown(
                        'Warehouse',
                        _warehouse,
                        _warehouses,
                        (v) => setState(() => _warehouse = v),
                      ),
                      _dropdown(
                        'Transport Partner',
                        _transportPartner,
                        _transportPartners,
                        (v) => setState(() => _transportPartner = v),
                      ),
                      _field('Vehicle Number', _vehicleNumberCtrl,
                          required: true),
                      _field('Driver Name', _driverNameCtrl,
                          required: true),
                      _field('Contact Number', _contactNumberCtrl,
                          required: true,
                          keyboardType: TextInputType.phone),
                      _field('Email ID', _emailCtrl,
                          keyboardType: TextInputType.emailAddress),
                      _field('Alternate Mobile No', _altMobileCtrl,
                          keyboardType: TextInputType.phone),
                      _field('Remarks', _remarksCtrl),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _submitting
                          ? null
                          : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        padding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white),
                            )
                          : const Text('Submit',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
