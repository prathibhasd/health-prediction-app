import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/air_travel_model.dart';
import '../../services/air_ticket_service.dart';

class AirTicketCOOApprovalPage extends StatefulWidget {
  const AirTicketCOOApprovalPage({super.key});

  @override
  State<AirTicketCOOApprovalPage> createState() => _AirTicketCOOApprovalPageState();
}

class _AirTicketCOOApprovalPageState extends State<AirTicketCOOApprovalPage> {
  int _roleId = 8;
  int _userId = 0;
  List<AirTravelRequest> _requests = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadRequests();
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

  Future<void> _loadRequests() async {
    setState(() => _isLoading = true);
    try {
      final res = await AirTicketService.getCOOPendingRequests();
      setState(() {
        _requests = res;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted)
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
    }
  }

  bool get isCOO => [1, 2, 3].contains(_roleId);

  @override
  Widget build(BuildContext context) {
    if (!isCOO) {
      return Scaffold(
        body: Center(
          child: Text('COO access required', style: AppTypography.body.copyWith(color: AppColors.danger)),
        ),
      );
    }

    if (_isLoading) return const Scaffold(body: Center(child: CupertinoActivityIndicator()));
    if (_error != null)
      return Scaffold(body: Center(child: Text(_error!, style: const TextStyle(color: AppColors.danger))));

    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.primary), onPressed: () => context.pop()),
        title: Text('Urgent Air Ticket Approvals', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadRequests,
        child: _requests.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(CupertinoIcons.checkmark_seal, size: 48, color: AppColors.success.withOpacity(0.5)),
                    const SizedBox(height: 12),
                    Text('No pending urgent requests',
                        style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _requests.length,
                itemBuilder: (c, i) => _buildRequestCard(_requests[i], i),
              ),
      ),
    );
  }

  Widget _buildRequestCard(AirTravelRequest req, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withOpacity(0.3), width: 1.5),
        boxShadow: [BoxShadow(color: AppColors.danger.withOpacity(0.08), blurRadius: 8)],
      ),
      child: Column(
        children: [
          // Header with urgent badge
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.08),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(20)),
                  child: const Row(
                    children: [
                      Icon(CupertinoIcons.exclamationmark_circle, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text('URGENT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  'Request #${req.id}',
                  style: AppTypography.footnote.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          // Employee info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(req.employeeName ?? 'N/A',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(req.employeeCode ?? '',
                            style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text(
                        DateFormat('dd MMM').format(req.createdAt),
                        style: AppTypography.footnote.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Trip details
                _buildDetailRow('Trip Type', req.tripType.toUpperCase()),
                _buildDetailRow('Purpose', req.purpose),
                if (req.segments != null && req.segments!.isNotEmpty)
                  _buildDetailRow(
                    'Journey',
                    '${req.segments![0].fromCity} ➔ ${req.segments![0].toCity}',
                  ),
                const Divider(height: 16, thickness: 1),
                // Justification
                Text(
                  'Business Justification',
                  style: AppTypography.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                Text(
                  req.justification,
                  style: AppTypography.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                // Urgent justification (highlighted)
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
                            'Why This Is Urgent',
                            style:
                                AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: AppColors.danger),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        req.urgentJustification ?? 'No justification provided',
                        style: AppTypography.body,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        color: AppColors.danger.withOpacity(0.2),
                        onPressed: () => _showRejectDialog(req),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(CupertinoIcons.xmark_circle, size: 16, color: AppColors.danger),
                            const SizedBox(width: 4),
                            Text('Reject', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CupertinoButton(
                        color: AppColors.success,
                        onPressed: () => _approveRequest(req),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(CupertinoIcons.checkmark_circle, size: 16, color: Colors.white),
                            SizedBox(width: 4),
                            Text('Approve', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          ],
                        ),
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
  }

  Widget _buildDetailRow(String label, String value) {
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

  void _showRejectDialog(AirTravelRequest req) {
    final remarksCtrl = TextEditingController();
    showCupertinoDialog(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: const Text('Reject Request'),
        content: Column(
          children: [
            const SizedBox(height: 8),
            Text('Rejection requires at least 10 characters of remarks (audit requirement)',
                style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            CupertinoTextField(
              controller: remarksCtrl,
              placeholder: 'Enter rejection reason...',
              minLines: 3,
              maxLines: 5,
              padding: const EdgeInsets.all(8),
            ),
          ],
        ),
        actions: [
          CupertinoDialogAction(child: const Text('Cancel'), onPressed: () => Navigator.pop(c)),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              Navigator.pop(c);
              _rejectRequest(req, remarksCtrl.text);
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  Future<void> _approveRequest(AirTravelRequest req) async {
    try {
      await AirTicketService.cooApproveRequest(req.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request approved and forwarded to Admin'), backgroundColor: AppColors.success),
      );
      _loadRequests();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _rejectRequest(AirTravelRequest req, String remarks) async {
    if (remarks.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remarks must be at least 10 characters'), backgroundColor: AppColors.danger),
      );
      return;
    }
    try {
      await AirTicketService.cooRejectRequest(req.id, remarks: remarks);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request rejected'), backgroundColor: AppColors.success),
      );
      _loadRequests();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger),
      );
    }
  }
}
