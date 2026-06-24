import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/air_travel_model.dart';
import '../../services/air_ticket_service.dart';

class AirTicketOrderDetailPage extends StatefulWidget {
  final int requestId;
  const AirTicketOrderDetailPage({super.key, required this.requestId});

  @override
  State<AirTicketOrderDetailPage> createState() => _AirTicketOrderDetailPageState();
}

class _AirTicketOrderDetailPageState extends State<AirTicketOrderDetailPage> {
  int _roleId = 8;
  int _userId = 0;
  AirTravelRequest? _request;
  bool _isLoading = true;
  String? _error;

  final _remarksCtrl = TextEditingController();
  final _airlineNameCtrl = TextEditingController();
  final _pnrNumberCtrl = TextEditingController();
  final _ticketCostCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUser();
    _load();
  }

  Future<void> _loadUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userStr = prefs.getString('pg_user');
      if (userStr != null) {
        final u = jsonDecode(userStr);
        setState(() {
          _roleId = int.tryParse((u['roleId'] ?? u['role_id'] ?? 8).toString()) ?? 8;
          _userId = int.tryParse((u['id'] ?? u['userId'] ?? 0).toString()) ?? 0;
        });
      }
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final res = await AirTicketService.getRequestDetail(widget.requestId);
      setState(() {
        _request = res;
        _isLoading = false;
      });
      if (res.airlineName != null) _airlineNameCtrl.text = res.airlineName!;
      if (res.pnrNumber != null) _pnrNumberCtrl.text = res.pnrNumber!;
      if (res.ticketCost != null) _ticketCostCtrl.text = res.ticketCost!.toString();
    } catch (e) {
      if (mounted)
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
    }
  }

  bool get isAdmin => [1, 2].contains(_roleId);
  bool get isManager => [6, 18, 19].contains(_roleId);

  Future<void> _updateStatus(String status) async {
    try {
      final data = {
        'status': status,
        'remarks': _remarksCtrl.text,
        if (status == 'booked') ...{
          'airline_name': _airlineNameCtrl.text,
          'pnr_number': _pnrNumberCtrl.text,
          'ticket_cost': double.tryParse(_ticketCostCtrl.text) ?? 0,
        }
      };
      await AirTicketService.updateRequest(widget.requestId, data);
      _load();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CupertinoActivityIndicator()));
    if (_error != null)
      return Scaffold(body: Center(child: Text(_error!, style: const TextStyle(color: AppColors.danger))));
    if (_request == null) return const Scaffold(body: Center(child: Text('Not found')));

    final req = _request!;
    final statusColor = switch (req.status) {
      'booked' => AppColors.success,
      'rejected' => AppColors.danger,
      'pending_admin' => AppColors.warning,
      'pending_manager' => AppColors.primary,
      _ => AppColors.textSecondary,
    };

    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.primary), onPressed: () => context.pop()),
        title: Text('Request Info', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusHeader(req, statusColor),
            const SizedBox(height: 24),
            _buildSection(
              'Journey Details',
              [
                _buildRow('Trip Type', req.tripType.toUpperCase()),
                _buildRow('Purpose', req.purpose),
                const Divider(height: 16),
                if (req.segments != null) ...req.segments!.map((s) => _buildSegmentRow(s)),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              'Preferences & Services',
              [
                _buildRow('Preferred Airline', req.preferredAirline ?? 'Any'),
                _buildRow('Seat Pref.', req.seatPreference ?? 'N/A'),
                _buildRow('Meal Pref.', req.mealPreference ?? 'N/A'),
                _buildRow('Extra Baggage', req.extraBaggage ? 'Yes' : 'No'),
                _buildRow('Hotel Required', req.hotelRequired ? 'Yes' : 'No'),
                _buildRow('Transport Required', req.transportRequired ? 'Yes' : 'No'),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              'Justification & Attachments',
              [
                Text(req.justification, style: AppTypography.body),
                if (req.isUrgent) ...[
                  const Divider(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.danger.withOpacity(0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(CupertinoIcons.exclamationmark_triangle, size: 14, color: AppColors.danger),
                            const SizedBox(width: 6),
                            Text(
                              'Urgent Travel Justification',
                              style:
                                  AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: AppColors.danger),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          req.urgentJustification ?? 'Not provided',
                          style: AppTypography.body,
                        ),
                      ],
                    ),
                  ),
                ],
                if (req.attachments != null && req.attachments!.isNotEmpty) ...[
                  const Divider(height: 16),
                  const Text('Attachments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 8),
                  ...req.attachments!.map((a) => CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {}, // Link to open
                        child: Row(
                          children: [
                            const Icon(CupertinoIcons.doc, size: 16),
                            const SizedBox(width: 8),
                            Expanded(child: Text(a.filePath.split('/').last, style: const TextStyle(fontSize: 12))),
                          ],
                        ),
                      )),
                ],
              ],
            ),
            if (req.status == 'booked') ...[
              const SizedBox(height: 24),
              _buildSection('Booking Confirmation', [
                _buildRow('Airline', req.airlineName ?? 'N/A'),
                _buildRow('PNR', req.pnrNumber ?? 'N/A'),
                _buildRow('Cost', '₹${req.ticketCost?.toStringAsFixed(2) ?? "0.00"}'),
              ]),
            ],
            if (req.isUrgent && req.cooApprovalDate != null) ...[
              const SizedBox(height: 24),
              _buildSection('COO Approval', [
                _buildRow('Status', req.cooApproved ? 'Approved ✓' : 'Rejected ✗'),
                _buildRow('Approved Date', DateFormat('dd MMM yyyy HH:mm').format(req.cooApprovalDate!)),
                if (req.cooRemarks != null && req.cooRemarks!.isNotEmpty) ...[
                  const Divider(height: 16),
                  Text('Remarks', style: AppTypography.caption),
                  const SizedBox(height: 6),
                  Text(req.cooRemarks!, style: AppTypography.body),
                ],
              ]),
            ],
            const SizedBox(height: 24),
            _buildSection('Approval Log', [
              if (req.logs == null || req.logs!.isEmpty)
                const Text('No history found')
              else
                ...req.logs!.map((l) => _buildLogItem(l)),
            ]),
            if (req.status == 'pending_manager' && isManager) ...[
              const SizedBox(height: 24),
              _buildManagerActionCard(),
            ],
            if (req.status == 'pending_coo') ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.hourglass, color: AppColors.warning),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Awaiting COO Approval',
                              style: AppTypography.footnote
                                  .copyWith(fontWeight: FontWeight.bold, color: AppColors.warning)),
                          Text(
                            isAdmin
                                ? 'This urgent request is with the Chief Operating Officer for final approval. You will be able to book once approved.'
                                : 'This urgent request is with the Chief Operating Officer for review.',
                            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (req.status == 'pending_admin' && isAdmin) ...[
              const SizedBox(height: 24),
              if (req.isUrgent && !req.cooApproved) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(CupertinoIcons.exclamationmark_circle, color: AppColors.danger),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Cannot book urgent request without COO approval. Request system administrator if there is a delay.',
                          style: AppTypography.caption.copyWith(color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ] else
                _buildAdminActionCard(),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusHeader(AirTravelRequest req, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3))),
      child: Row(
        children: [
          Icon(CupertinoIcons.info_circle_fill, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status', style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.bold)),
                Text(req.statusLabel,
                    style: AppTypography.headline.copyWith(color: color, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          if (req.isUrgent)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(20)),
              child: const Row(
                children: [
                  Icon(CupertinoIcons.exclamationmark_circle, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text('URGENT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(),
            style: AppTypography.caption
                .copyWith(fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 1.0, fontSize: 10)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.separator)),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
          Text(value, style: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildSegmentRow(JourneySegment s) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration:
                BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
            child: const Icon(CupertinoIcons.airplane, size: 14, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${s.fromCity} ➔ ${s.toCity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Text(DateFormat('dd MMM yyyy').format(s.journeyDate),
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (s.timePreference != null)
            Text(s.timePreference!, style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  Widget _buildLogItem(ApprovalLog l) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(CupertinoIcons.checkmark_seal, size: 14, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l.actionType, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                    Text(DateFormat('dd/MM HH:mm').format(l.actionDate),
                        style: const TextStyle(fontSize: 9, color: AppColors.textSecondary)),
                  ],
                ),
                Text('By ${l.userName ?? "User"}',
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                if (l.remarks != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(l.remarks!, style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagerActionCard() {
    return _buildActionSection('Manager Approval', [
      _buildTextField('Remarks', _remarksCtrl, 'Add approval comments'),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(child: _buildActionButton('Reject', AppColors.danger, () => _updateStatus('rejected'))),
          const SizedBox(width: 12),
          Expanded(child: _buildActionButton('Approve', AppColors.success, () => _updateStatus('pending_admin'))),
        ],
      ),
    ]);
  }

  Widget _buildAdminActionCard() {
    return _buildActionSection('Admin Booking', [
      _buildTextField('Airline Name', _airlineNameCtrl, 'Enter airline'),
      const SizedBox(height: 8),
      _buildTextField('PNR Number', _pnrNumberCtrl, 'Enter PNR'),
      const SizedBox(height: 8),
      _buildTextField('Total Cost (₹)', _ticketCostCtrl, 'Amount', keyboardType: TextInputType.number),
      const SizedBox(height: 8),
      _buildTextField('Remarks', _remarksCtrl, 'Optional'),
      const SizedBox(height: 16),
      _buildActionButton('Confirm Booking', AppColors.primary, () => _updateStatus('booked')),
    ]);
  }

  Widget _buildActionSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withOpacity(0.2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, Color color, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: CupertinoButton(
        color: color,
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController ctrl, String hint, {TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        const SizedBox(height: 4),
        CupertinoTextField(
          controller: ctrl,
          placeholder: hint,
          padding: const EdgeInsets.all(12),
          keyboardType: keyboardType,
          style: const TextStyle(fontSize: 14),
          decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.separator)),
        ),
      ],
    );
  }
}
