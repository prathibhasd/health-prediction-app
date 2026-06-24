import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/blood_bank_onboard_model.dart';

class BloodBankListViewMobile extends StatelessWidget {
  final List<BloodBankOnboardModel>          items;
  final bool                                 isLoading;
  final String?                              error;
  final int                                  total;
  final VoidCallback                         onRefresh;
  final VoidCallback                         onAdd;
  final ValueChanged<BloodBankOnboardModel>  onEdit;
  final ValueChanged<BloodBankOnboardModel>  onDelete;

  const BloodBankListViewMobile({super.key, required this.items, required this.isLoading,
    required this.error, required this.total, required this.onRefresh,
    required this.onAdd, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0, scrolledUnderElevation: 0,
        title: Text('Blood Banks', style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.add_circled_solid, color: AppColors.primary, size: 22),
            onPressed: onAdd,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    if (isLoading) return const Center(child: CupertinoActivityIndicator());
    if (error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(error!, style: AppTypography.subheadline.copyWith(color: AppColors.danger)),
      const SizedBox(height: 12),
      CupertinoButton(onPressed: onRefresh, child: const Text('Retry')),
    ]));
    if (items.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(CupertinoIcons.drop, size: 48, color: AppColors.textTertiary),
      const SizedBox(height: 12),
      Text('No blood banks found', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
      const SizedBox(height: 16),
      CupertinoButton.filled(onPressed: onAdd, child: const Text('Add Blood Bank')),
    ]));

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (ctx, i) => _BBCard(item: items[i], onEdit: onEdit, onDelete: onDelete),
      ),
    );
  }
}

class _BBCard extends StatelessWidget {
  final BloodBankOnboardModel               item;
  final ValueChanged<BloodBankOnboardModel> onEdit;
  final ValueChanged<BloodBankOnboardModel> onDelete;
  const _BBCard({required this.item, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final bb = item;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(CupertinoIcons.drop_fill, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(bb.name, style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w600)),
            Text(bb.entityLicenseNumber, style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
          ])),
          _statusBadge(bb.accountStatus),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 16, runSpacing: 4, children: [
          if (bb.mobileNo != null) _info(CupertinoIcons.phone, bb.mobileNo!),
          if (bb.email != null) _info(CupertinoIcons.mail, bb.email!),
          if (bb.cityName != null) _info(CupertinoIcons.location_solid, '${bb.cityName}, ${bb.stateName ?? ''}'),
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          _ActionBtn(icon: CupertinoIcons.pencil, label: 'Edit', color: AppColors.primary, onTap: () => onEdit(bb)),
          const SizedBox(width: 8),
          _ActionBtn(icon: CupertinoIcons.trash, label: 'Delete', color: AppColors.danger, onTap: () => onDelete(bb)),
        ]),
      ]),
    );
  }

  Widget _info(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
    Icon(icon, size: 12, color: AppColors.textTertiary),
    const SizedBox(width: 4),
    Text(text, style: AppTypography.caption.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis),
  ]);

  Widget _statusBadge(String status) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: status == 'active' ? Colors.green.withOpacity(0.12) : Colors.red.withOpacity(0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(status == 'active' ? 'Active' : 'Inactive',
      style: AppTypography.caption.copyWith(
        color: status == 'active' ? Colors.green.shade700 : Colors.red.shade700, fontWeight: FontWeight.w600)),
  );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _ActionBtn({required this.icon, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color), const SizedBox(width: 5),
        Text(label, style: AppTypography.caption.copyWith(color: color, fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}
