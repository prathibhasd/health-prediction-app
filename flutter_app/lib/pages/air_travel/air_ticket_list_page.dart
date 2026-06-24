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

class AirTicketListPage extends StatefulWidget {
  const AirTicketListPage({super.key});

  @override
  State<AirTicketListPage> createState() => _AirTicketListPageState();
}

class _AirTicketListPageState extends State<AirTicketListPage> {
  int _roleId = 8;
  List<AirTravelRequest> _requests = [];
  bool _isLoading = false;
  String? _statusFilter;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _load();
  }

  Future<void> _loadUserRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userStr = prefs.getString('pg_user');
      if (userStr != null) {
        final u = jsonDecode(userStr);
        setState(() {
          _roleId = int.tryParse((u['roleId'] ?? u['role_id'] ?? 8).toString()) ?? 8;
        });
      }
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await AirTicketService.getRequests(status: _statusFilter);
      setState(() {
        _requests = res;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  bool get isFieldAgent => ![1, 2, 6].contains(_roleId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        title: Text('Air Ticket Requests', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
        leading: IconButton(
          icon: const Icon(CupertinoIcons.chevron_left, color: AppColors.primary),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            current: _statusFilter,
            onChanged: (s) {
              setState(() => _statusFilter = s);
              _load();
            },
          ),
          Expanded(child: _buildList()),
        ],
      ),
      floatingActionButton: isFieldAgent
          ? FloatingActionButton.extended(
              onPressed: () => context.pushNamed('addAirTicketRequest').then((_) => _load()),
              backgroundColor: AppColors.primary,
              icon: const Icon(CupertinoIcons.add, color: Colors.white),
              label: const Text('New Request', style: TextStyle(color: Colors.white)),
            )
          : null,
    );
  }

  Widget _buildList() {
    if (_isLoading) return const Center(child: CupertinoActivityIndicator());
    if (_error != null) return Center(child: Text(_error!, style: const TextStyle(color: AppColors.danger)));
    if (_requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(CupertinoIcons.airplane, size: 64, color: AppColors.textSecondary.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text('No requests found', style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _requests.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _RequestCard(
          request: _requests[i],
          onTap: () => context.pushNamed('airTicketRequestDetail',
              pathParameters: {'id': _requests[i].id.toString()}).then((_) => _load()),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final String? current;
  final ValueChanged<String?> onChanged;

  const _FilterBar({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final filters = [null, 'pending_manager', 'pending_coo', 'pending_admin', 'booked', 'rejected'];
    final labels = ['All', 'Pending Mgr', 'Pending COO', 'Pending Admin', 'Booked', 'Rejected'];
    return SizedBox(
      height: 60,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = current == filters[i];
          return GestureDetector(
            onTap: () => onChanged(filters[i]),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: selected ? AppColors.primary : AppColors.separator),
              ),
              alignment: Alignment.center,
              child: Text(labels[i],
                  style: AppTypography.footnote.copyWith(
                    color: selected ? Colors.white : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  )),
            ),
          );
        },
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final AirTravelRequest request;
  final VoidCallback onTap;

  const _RequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (request.status) {
      'booked' => AppColors.success,
      'rejected' => AppColors.danger,
      'pending_coo' => AppColors.danger,
      'pending_admin' => AppColors.warning,
      _ => AppColors.primary,
    };

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: statusColor.withOpacity(0.1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(request.requestNumber,
                        style: AppTypography.footnote.copyWith(fontWeight: FontWeight.bold, color: statusColor)),
                    Row(
                      children: [
                        if (request.isUrgent)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(4)),
                            child: const Row(
                              children: [
                                Icon(CupertinoIcons.exclamationmark_circle, size: 11, color: Colors.white),
                                SizedBox(width: 2),
                                Text('URGENT',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 9)),
                              ],
                            ),
                          ),
                        Text(request.status,
                            style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600, color: statusColor)),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(CupertinoIcons.airplane, size: 18, color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            request.tripType == 'multi-city'
                                ? 'Multi-city Trip'
                                : '${request.fromCity ?? "N/A"} ➔ ${request.toCity ?? "N/A"}',
                            style: AppTypography.headline.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _InfoItem(icon: CupertinoIcons.calendar, label: request.travelDateLabel),
                        if (request.tripType == 'round-trip')
                          _InfoItem(icon: CupertinoIcons.repeat, label: request.returnDateLabel),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.primary.withOpacity(0.1),
                          child: const Icon(CupertinoIcons.person, size: 14, color: AppColors.primary),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(request.employeeName ?? 'Unknown Employee', style: AppTypography.body),
                        ),
                        if (request.tripType == 'multi-city' && request.segments != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                                color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                            child: Text('${request.segments!.length} Stops',
                                style: AppTypography.caption
                                    .copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoItem({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(label, style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }
}
