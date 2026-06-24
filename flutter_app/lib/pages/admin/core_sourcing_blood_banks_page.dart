// Core Sourcing Blood Banks admin page
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/reference_models.dart';

class CoreSourcingBloodBanksPage extends StatefulWidget {
  const CoreSourcingBloodBanksPage({super.key});

  @override
  State<CoreSourcingBloodBanksPage> createState() => _CoreSourcingBloodBanksPageState();
}

class _CoreSourcingBloodBanksPageState extends State<CoreSourcingBloodBanksPage> {
  List<CoreSourcingBloodBankModel> _items = [];
  bool    _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await ApiService.getCoreSourcingBloodBanks(activeOnly: true);
    if (!mounted) return;
    if (res['success'] == true) {
      final rows = (res['data'] as List<dynamic>? ?? [])
          .map((e) => CoreSourcingBloodBankModel.fromJson(e as Map<String, dynamic>))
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
        title: Text('Sourcing Blood Banks',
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
    if (_items.isEmpty) return Center(child: Text('No records found', style: AppTypography.body.copyWith(color: AppColors.textSecondary)));

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _BloodBankCard(item: _items[i]),
      ),
    );
  }
}

class _BloodBankCard extends StatelessWidget {
  final CoreSourcingBloodBankModel item;
  const _BloodBankCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'en_IN');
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
          Text(item.bloodBankName,
              style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
          if (item.cityName != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(CupertinoIcons.location, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(item.cityName!, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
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
          if (item.mobileNumber != null) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Icon(CupertinoIcons.phone, size: 13, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(item.mobileNumber!, style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
            ]),
          ],
          const SizedBox(height: 10),
          // Pricing row
          Row(
            children: [
              _PriceChip('Plasma', '₹${fmt.format(item.plasmaPrice)}', AppColors.primary),
              const SizedBox(width: 8),
              _PriceChip('A', '₹${fmt.format(item.slab1Price)}', AppColors.teal),
              const SizedBox(width: 8),
              _PriceChip('B', '₹${fmt.format(item.slab2Price)}', AppColors.indigo),
              const SizedBox(width: 8),
              _PriceChip('C', '₹${fmt.format(item.slab3Price)}', AppColors.purple),
            ],
          ),
          if (item.potentialPerMonth > 0) ...[
            const SizedBox(height: 6),
            Text('Potential: ${item.potentialPerMonth} units/month',
                style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
          ],
          if (item.ffpCompany != null) ...[
            const SizedBox(height: 4),
            Text('FFP: ${item.ffpCompany}',
                style: AppTypography.footnote.copyWith(color: AppColors.textSecondary)),
          ],
        ],
      ),
    );
  }
}

class _PriceChip extends StatelessWidget {
  final String label;
  final String value;
  final Color  color;
  const _PriceChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
          Text(value, style: AppTypography.caption.copyWith(color: color)),
        ],
      ),
    );
  }
}
