// lib/pages/admin/lodging_boarding_admin_page.dart

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/lodging_boarding_model.dart';

class LodgingBoardingAdminPage extends StatefulWidget {
  const LodgingBoardingAdminPage({super.key});

  @override
  State<LodgingBoardingAdminPage> createState() => _LodgingBoardingAdminPageState();
}

class _LodgingBoardingAdminPageState extends State<LodgingBoardingAdminPage> {
  List<LodgingBoardingAssignment> _assignments = [];
  bool _isLoading = false;
  int _currentPage = 1;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getLodgingBoarding(page: _currentPage);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (res['success'] == true) {
          final data = res['data'] as Map<String, dynamic>;
          _assignments = ((data['assignments'] ?? []) as List)
              .map((a) => LodgingBoardingAssignment.fromJson(a as Map<String, dynamic>))
              .toList();
          _totalPages = (data['pagination']?['pages'] ?? 1) as int;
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
        title: Text('Lodging & Boarding',
            style: AppTypography.headline.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        actions: [
          TextButton.icon(
            onPressed: () => _showCreateDialog(),
            icon: const Icon(CupertinoIcons.plus, size: 20),
            label: const Text('New'),
          ),
        ],
      ),
      body: _isLoading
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
                          Text('No assignments yet',
                              style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
                          const SizedBox(height: 8),
                          CupertinoButton(
                            onPressed: () => _showCreateDialog(),
                            child: const Text('Create Assignment'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _assignments.length + 1,
                      itemBuilder: (context, idx) {
                        if (idx == _assignments.length) {
                          return _buildPagination();
                        }
                        final assignment = _assignments[idx];
                        return _AssignmentCard(
                          assignment: assignment,
                          onTap: () => _showDetailsDialog(assignment),
                          onEdit: () => _showEditDialog(assignment),
                          onDelete: () => _deleteAssignment(assignment.id),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildPagination() {
    if (_totalPages <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CupertinoButton(
            onPressed: _currentPage > 1
                ? () {
                    setState(() => _currentPage--);
                    _loadAssignments();
                  }
                : null,
            child: const Text('Previous'),
          ),
          Text('Page $_currentPage / $_totalPages', style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
          CupertinoButton(
            onPressed: _currentPage < _totalPages
                ? () {
                    setState(() => _currentPage++);
                    _loadAssignments();
                  }
                : null,
            child: const Text('Next'),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog() {
    showCupertinoDialog(
      context: context,
      builder: (_) => _CreateEditDialog(
        onSaved: (assignment) async {
          final res = await ApiService.createLodgingBoarding(assignment.toJson());
          if (mounted) {
            if (res['success'] == true) {
              Navigator.pop(context);
              _loadAssignments();
              _showSnackbar('Assignment created successfully');
            } else {
              _showSnackbar(res['error']?.toString() ?? 'Failed to create', isError: true);
            }
          }
        },
      ),
    );
  }

  void _showEditDialog(LodgingBoardingAssignment assignment) {
    showCupertinoDialog(
      context: context,
      builder: (_) => _CreateEditDialog(
        isEdit: true,
        initial: assignment,
        onSaved: (updated) async {
          final res = await ApiService.updateLodgingBoarding(assignment.id, {
            'lodging_arrangement': updated.lodgingArrangement,
            'lodging_details': updated.lodgingDetails,
            'boarding_arrangement': updated.boardingArrangement,
            'boarding_details': updated.boardingDetails,
            'travel_arrangement': updated.travelArrangement,
            'travel_details': updated.travelDetails,
            'status': updated.status,
            'notes': updated.notes,
          });
          if (mounted) {
            if (res['success'] == true) {
              Navigator.pop(context);
              _loadAssignments();
              _showSnackbar('Assignment updated successfully');
            } else {
              _showSnackbar(res['error']?.toString() ?? 'Failed to update', isError: true);
            }
          }
        },
      ),
    );
  }

  void _showDetailsDialog(LodgingBoardingAssignment assignment) {
    showCupertinoDialog(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: Text(assignment.eventName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Text('Employee: ${assignment.userName}',
                  style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              Text('Date: ${DateFormat('d MMM yyyy').format(assignment.eventDate)}',
                  style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              Text('Location: ${assignment.location}',
                  style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
              if (assignment.lodgingArrangement != null) ...[
                const SizedBox(height: 10),
                Text('Lodging: ${assignment.lodgingArrangement}', style: AppTypography.body),
              ],
              if (assignment.boardingArrangement != null) ...[
                const SizedBox(height: 8),
                Text('Boarding: ${assignment.boardingArrangement}', style: AppTypography.body),
              ],
              if (assignment.notes != null) ...[
                const SizedBox(height: 8),
                Text('Notes: ${assignment.notes}',
                    style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Delete'),
            onPressed: () {
              Navigator.pop(context);
              _deleteAssignment(assignment.id);
            },
          ),
          CupertinoDialogAction(
            child: const Text('Edit'),
            onPressed: () {
              Navigator.pop(context);
              _showEditDialog(assignment);
            },
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Close'),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAssignment(int id) async {
    final confirmed = await showCupertinoDialog<bool>(
          context: context,
          builder: (_) => CupertinoAlertDialog(
            title: const Text('Delete Assignment'),
            content: const Text('Are you sure you want to delete this assignment?'),
            actions: [
              CupertinoDialogAction(child: const Text('Cancel'), onPressed: () => Navigator.pop(context)),
              CupertinoDialogAction(
                isDestructiveAction: true,
                child: const Text('Delete'),
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ) ??
        false;

    if (confirmed) {
      final res = await ApiService.deleteLodgingBoarding(id);
      if (mounted) {
        if (res['success'] == true) {
          _loadAssignments();
          _showSnackbar('Assignment deleted');
        } else {
          _showSnackbar(res['error']?.toString() ?? 'Failed to delete', isError: true);
        }
      }
    }
  }

  void _showSnackbar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? CupertinoColors.systemRed : Colors.green,
      duration: const Duration(seconds: 2),
    ));
  }
}

class _AssignmentCard extends StatelessWidget {
  final LodgingBoardingAssignment assignment;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AssignmentCard({
    required this.assignment,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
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
                      Text(assignment.userName ?? 'Unknown',
                          style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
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
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  onPressed: onEdit,
                  child: const Text('Edit', style: TextStyle(fontSize: 12)),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  onPressed: onDelete,
                  child: const Text('Delete', style: TextStyle(fontSize: 12, color: CupertinoColors.systemRed)),
                ),
              ],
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

class _CreateEditDialog extends StatefulWidget {
  final bool isEdit;
  final LodgingBoardingAssignment? initial;
  final Function(LodgingBoardingAssignment) onSaved;

  const _CreateEditDialog({
    this.isEdit = false,
    this.initial,
    required this.onSaved,
  });

  @override
  State<_CreateEditDialog> createState() => _CreateEditDialogState();
}

class _CreateEditDialogState extends State<_CreateEditDialog> {
  SimpleUser? _selectedUser;
  DateTime _eventDate = DateTime.now();
  final _eventNameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _lodgingCtrl = TextEditingController();
  final _boardingCtrl = TextEditingController();
  final _travelCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _status = 'assigned';
  List<SimpleUser> _users = [];
  bool _isLoadingUsers = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit && widget.initial != null) {
      _eventNameCtrl.text = widget.initial!.eventName;
      _locationCtrl.text = widget.initial!.location;
      _lodgingCtrl.text = widget.initial!.lodgingArrangement ?? '';
      _boardingCtrl.text = widget.initial!.boardingArrangement ?? '';
      _travelCtrl.text = widget.initial!.travelArrangement ?? '';
      _notesCtrl.text = widget.initial!.notes ?? '';
      _status = widget.initial!.status;
      _eventDate = widget.initial!.eventDate;
    }
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoadingUsers = true);
    final res = await ApiService.getLodgingBoardingUsers();
    if (mounted) {
      setState(() {
        _isLoadingUsers = false;
        if (res['success'] == true) {
          _users = ((res['data'] ?? []) as List).map((u) => SimpleUser.fromJson(u as Map<String, dynamic>)).toList();
        }
      });
    }
  }

  @override
  void dispose() {
    _eventNameCtrl.dispose();
    _locationCtrl.dispose();
    _lodgingCtrl.dispose();
    _boardingCtrl.dispose();
    _travelCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isValid = _selectedUser != null && _eventNameCtrl.text.isNotEmpty && _locationCtrl.text.isNotEmpty;

    return CupertinoAlertDialog(
      title: Text(widget.isEdit ? 'Edit Assignment' : 'Create Assignment'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            if (!widget.isEdit)
              CupertinoButton(
                onPressed: _isLoadingUsers ? null : () => _showUserPicker(),
                child: Text(_selectedUser?.fullName ?? 'Select Employee'),
              ),
            CupertinoTextField(
              controller: _eventNameCtrl,
              placeholder: 'Event Name',
              padding: const EdgeInsets.all(8),
            ),
            const SizedBox(height: 8),
            CupertinoListTile(
              title: const Text('Event Date'),
              trailing: CupertinoButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _eventDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() => _eventDate = picked);
                  }
                },
                child: Text(DateFormat('d MMM yyyy').format(_eventDate)),
              ),
            ),
            CupertinoTextField(
              controller: _locationCtrl,
              placeholder: 'Location',
              padding: const EdgeInsets.all(8),
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _lodgingCtrl,
              placeholder: 'Lodging Arrangement',
              padding: const EdgeInsets.all(8),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _boardingCtrl,
              placeholder: 'Boarding Arrangement',
              padding: const EdgeInsets.all(8),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _travelCtrl,
              placeholder: 'Travel Arrangement',
              padding: const EdgeInsets.all(8),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _notesCtrl,
              placeholder: 'Notes',
              padding: const EdgeInsets.all(8),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            CupertinoSegmentedControl<String>(
              children: {
                'assigned': const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Assigned')),
                'confirmed': const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Confirmed')),
                'completed': const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Completed')),
                'cancelled': const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Cancelled')),
              },
              onValueChanged: (v) => setState(() => _status = v),
              groupValue: _status,
            ),
          ],
        ),
      ),
      actions: [
        CupertinoDialogAction(child: const Text('Cancel'), onPressed: () => Navigator.pop(context)),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: isValid
              ? () {
                  widget.onSaved(LodgingBoardingAssignment(
                    id: widget.initial?.id ?? 0,
                    userId: _selectedUser?.id ?? widget.initial?.userId ?? 0,
                    assignedByUserId: widget.initial?.assignedByUserId ?? 0,
                    eventName: _eventNameCtrl.text,
                    eventDate: _eventDate,
                    location: _locationCtrl.text,
                    lodgingArrangement: _lodgingCtrl.text.isEmpty ? null : _lodgingCtrl.text,
                    boardingArrangement: _boardingCtrl.text.isEmpty ? null : _boardingCtrl.text,
                    travelArrangement: _travelCtrl.text.isEmpty ? null : _travelCtrl.text,
                    status: _status,
                    notes: _notesCtrl.text.isEmpty ? null : _notesCtrl.text,
                    createdAt: widget.initial?.createdAt ?? DateTime.now(),
                    updatedAt: DateTime.now(),
                  ));
                }
              : null,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _showUserPicker() {
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        actions: _users.isEmpty
            ? [
                CupertinoActionSheetAction(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('No employees available'),
                )
              ]
            : _users.map((user) {
                return CupertinoActionSheetAction(
                  onPressed: () {
                    setState(() => _selectedUser = user);
                    Navigator.pop(context);
                  },
                  child: Text(user.fullName),
                );
              }).toList(),
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          child: const Text('Cancel'),
          onPressed: () => Navigator.pop(context),
        ),
      ),
    );
  }
}
