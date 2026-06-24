// Transport Partners admin page
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/reference_models.dart';

class TransportPartnersPage extends StatefulWidget {
  const TransportPartnersPage({super.key});

  @override
  State<TransportPartnersPage> createState() => _TransportPartnersPageState();
}

class _TransportPartnersPageState extends State<TransportPartnersPage> {
  List<TransportPartnerModel> _items = [];
  bool    _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getTransportPartners();
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = (res['data'] as List<dynamic>? ?? [])
          .map((e) => TransportPartnerModel.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() { _items = rows; _isLoading = false; });
    } else {
      setState(() { _error = res['error']?.toString() ?? 'Failed'; _isLoading = false; });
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
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(CupertinoIcons.chevron_left, color: AppColors.primary, size: 20),
        ),
        title: Text('Transport Partners',
            style: AppTypography.headline.copyWith(
                color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.refresh, size: 20),
            color: AppColors.primary,
            onPressed: _load,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CupertinoActivityIndicator());
    if (_error != null) return Center(child: Text(_error!, style: AppTypography.body.copyWith(color: AppColors.danger)));
    if (_items.isEmpty) return Center(child: Text('No transport partners found', style: AppTypography.body.copyWith(color: AppColors.textSecondary)));

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _PartnerCard(item: _items[i]),
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  final TransportPartnerModel item;
  const _PartnerCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(item.name,
                    style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (item.isActive ? AppColors.success : AppColors.appleGray).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(item.isActive ? 'Active' : 'Inactive',
                    style: AppTypography.caption.copyWith(
                        color: item.isActive ? AppColors.success : AppColors.appleGray,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          if (item.city != null || item.state != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(CupertinoIcons.location, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text([item.city, item.state].where((e) => e != null).join(', '),
                  style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
            ]),
          ],
          if (item.contactPerson != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(CupertinoIcons.person, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(item.contactPerson!, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
            ]),
          ],
          if (item.contactNumber != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(CupertinoIcons.phone, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(item.contactNumber!, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
            ]),
          ],
        ],
      ),
    );
  }
}
