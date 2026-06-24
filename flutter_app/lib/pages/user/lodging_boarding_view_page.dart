// lib/pages/user/lodging_boarding_view_page.dart

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/lodging_boarding_model.dart';

class LodgingBoardingViewPage extends StatefulWidget {
  const LodgingBoardingViewPage({super.key});

  @override
  State<LodgingBoardingViewPage> createState() => _LodgingBoardingViewPageState();
}

class _LodgingBoardingViewPageState extends State<LodgingBoardingViewPage> {
  List<LodgingBoardingAssignment> _assignments = [];
  bool _isLoading = false;
  String _selectedStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getLodgingBoarding(
      status: _selectedStatus == 'all' ? null : _selectedStatus,
    );
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (res['success'] == true) {
          final data = res['data'] as Map<String, dynamic>;
          _assignments = ((data['assignments'] ?? []) as List)
              .map((a) => LodgingBoardingAssignment.fromJson(a as Map<String, dynamic>))
              .toList();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('My Lodging & Boarding',
            style: AppTypography.headline.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
      ),
      body: Column(
        children: [
          _buildStatusFilter(),
          Expanded(
            child: _isLoading
                ? const Center(child: CupertinoActivityIndicator())
                : RefreshIndicator(
                    onRefresh: _loadAssignments,
                    child: _assignments.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(CupertinoIcons.bed_double, size: 64, color: AppColors.textTertiary),
                                const SizedBox(height: 16),
                                Text('No assignments',
                                    style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _assignments.length,
                            itemBuilder: (context, idx) {
                              final assignment = _assignments[idx];
                              return _AssignmentCard(
                                assignment: assignment,
                                onTap: () => _showDetailsSheet(assignment),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFilter() {
    const statuses = ['all', 'assigned', 'confirmed', 'completed', 'cancelled'];
    const labels = ['All', 'Assigned', 'Confirmed', 'Completed', 'Cancelled'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(statuses.length, (idx) {
          final status = statuses[idx];
          final label = labels[idx];
          final isSelected = _selectedStatus == status;

          return Padding(
            padding: EdgeInsets.only(
              left: idx == 0 ? 12 : 6,
              right: idx == statuses.length - 1 ? 12 : 6,
              top: 12,
              bottom: 12,
            ),
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minSize: 40,
              onPressed: () {
                setState(() => _selectedStatus = status);
                _loadAssignments();
              },
              color: isSelected ? AppColors.primary : AppColors.separator,
              borderRadius: BorderRadius.circular(8),
              child: Text(
                label,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  void _showDetailsSheet(LodgingBoardingAssignment assignment) {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: Text(assignment.eventName),
        message: Text(
          'Assigned by: ${assignment.assignedByName ?? 'Unknown'}',
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        cancelButton: CupertinoActionSheetAction(
          child: const Text('Close'),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          CupertinoActionSheetAction(
            child: const Text('View Details'),
            onPressed: () {
              Navigator.pop(context);
              _showDetailDialog(assignment);
            },
          ),
        ],
      ),
    );
  }

  void _showDetailDialog(LodgingBoardingAssignment assignment) {
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: Column(
          children: [
            Text(assignment.eventName),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: _getStatusColor(assignment.status).withOpacity(0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                assignment.statusLabel,
                style: AppTypography.caption.copyWith(
                  color: _getStatusColor(assignment.status),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _DetailRow(label: 'Date', value: DateFormat('d MMM yyyy').format(assignment.eventDate)),
              _DetailRow(label: 'Location', value: assignment.location),
              _DetailRow(label: 'Assigned By', value: assignment.assignedByName ?? 'Unknown'),
              if (assignment.lodgingArrangement != null && assignment.lodgingArrangement!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Lodging',
                  style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  assignment.lodgingArrangement!,
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                ),
                if (assignment.lodgingDetails != null) ...[
                  const SizedBox(height: 4),
                  _buildDetailsJson(assignment.lodgingDetails),
                ],
              ],
              if (assignment.boardingArrangement != null && assignment.boardingArrangement!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Boarding',
                  style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  assignment.boardingArrangement!,
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                ),
                if (assignment.boardingDetails != null) ...[
                  const SizedBox(height: 4),
                  _buildDetailsJson(assignment.boardingDetails),
                ],
              ],
              if (assignment.travelArrangement != null && assignment.travelArrangement!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Travel',
                  style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  assignment.travelArrangement!,
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                ),
                if (assignment.travelDetails != null) ...[
                  const SizedBox(height: 4),
                  _buildDetailsJson(assignment.travelDetails),
                ],
              ],
              if (assignment.notes != null && assignment.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Notes',
                  style: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  assignment.notes!,
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Close'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsJson(Map<String, dynamic>? details) {
    if (details == null || details.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: details.entries.map((e) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${e.key.replaceAll('_', ' ')}:',
                style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
              ),
              Flexible(
                child: Text(
                  e.value.toString(),
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'assigned':
        return CupertinoColors.systemBlue;
      case 'confirmed':
        return CupertinoColors.systemGreen;
      case 'completed':
        return CupertinoColors.systemGrey;
      case 'cancelled':
        return CupertinoColors.systemRed;
      default:
        return CupertinoColors.systemGrey;
    }
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
          ),
          Flexible(
            child: Text(
              value,
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final LodgingBoardingAssignment assignment;
  final VoidCallback onTap;

  const _AssignmentCard({
    required this.assignment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.separator),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(assignment.eventName,
                          style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Text(
                        'by ${assignment.assignedByName ?? 'Admin'}',
                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(assignment.status).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    assignment.statusLabel,
                    style: AppTypography.caption.copyWith(
                      color: _getStatusColor(assignment.status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(CupertinoIcons.calendar, size: 14, color: AppColors.textTertiary),
                const SizedBox(width: 4),
                Text(DateFormat('d MMM yyyy').format(assignment.eventDate),
                    style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
                const SizedBox(width: 16),
                Icon(CupertinoIcons.location, size: 14, color: AppColors.textTertiary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(assignment.location,
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (assignment.lodgingArrangement != null) ...[
                  Icon(CupertinoIcons.bed_double, size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 4),
                  Text(assignment.lodgingArrangement!,
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ] else
                  Text('No lodging arranged', style: AppTypography.caption.copyWith(color: AppColors.textTertiary)),
              ],
            ),
            if (assignment.boardingArrangement != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.restaurant, size: 14, color: AppColors.textTertiary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(assignment.boardingArrangement!,
                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                onPressed: onTap,
                child: const Text('View Details', style: TextStyle(fontSize: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'assigned':
        return CupertinoColors.systemBlue;
      case 'confirmed':
        return CupertinoColors.systemGreen;
      case 'completed':
        return CupertinoColors.systemGrey;
      case 'cancelled':
        return CupertinoColors.systemRed;
      default:
        return CupertinoColors.systemGrey;
    }
  }
}
