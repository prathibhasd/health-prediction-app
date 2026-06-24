import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/reference_models.dart';

class CityListViewMobile extends StatelessWidget {
  final List<CityModel>          cities;
  final bool                     isLoading;
  final String?                  error;
  final int                      total;
  final VoidCallback             onRefresh;
  final VoidCallback             onAdd;
  final ValueChanged<CityModel>  onEdit;
  final ValueChanged<CityModel>  onDelete;
  final VoidCallback             onExport;

  const CityListViewMobile({
    super.key,
    required this.cities,
    required this.isLoading,
    required this.error,
    required this.total,
    required this.onRefresh,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onExport,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      appBar: AppBar(
        backgroundColor: AppColors.cardBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('City Master',
            style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.arrow_down_doc,
                color: AppColors.primary, size: 20),
            tooltip: 'Export CSV',
            onPressed: onExport,
          ),
          IconButton(
            icon: const Icon(CupertinoIcons.add_circled_solid,
                color: AppColors.primary, size: 22),
            tooltip: 'Add City',
            onPressed: onAdd,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(error!, style: AppTypography.subheadline.copyWith(color: AppColors.danger)),
          const SizedBox(height: 12),
          CupertinoButton(onPressed: onRefresh, child: const Text('Retry')),
        ]),
      );
    }
    if (cities.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(CupertinoIcons.map, size: 48, color: AppColors.textTertiary),
          const SizedBox(height: 12),
          Text('No cities found',
              style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          CupertinoButton.filled(onPressed: onAdd, child: const Text('Add City')),
        ]),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => onRefresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: cities.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (ctx, i) => _CityCard(
          city:     cities[i],
          onEdit:   onEdit,
          onDelete: onDelete,
        ),
      ),
    );
  }
}

class _CityCard extends StatelessWidget {
  final CityModel               city;
  final ValueChanged<CityModel> onEdit;
  final ValueChanged<CityModel> onDelete;

  const _CityCard({required this.city, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text('${city.id}',
                      style: AppTypography.caption.copyWith(
                          color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city.name,
                        style: AppTypography.subheadline
                            .copyWith(fontWeight: FontWeight.w600)),
                    if (city.stateName != null)
                      Text(city.stateName!,
                          style: AppTypography.caption
                              .copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
              _statusBadge(city.isActive),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              if (city.pinCode != null)
                _info(CupertinoIcons.location_solid, city.pinCode!),
              if (city.latitude != null)
                _info(CupertinoIcons.arrow_up_right_diamond,
                    '${city.latitude}, ${city.longitude}'),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _ActionBtn(
                icon: CupertinoIcons.pencil,
                label: 'Edit',
                color: AppColors.primary,
                onTap: () => onEdit(city),
              ),
              const SizedBox(width: 8),
              _ActionBtn(
                icon: CupertinoIcons.trash,
                label: 'Delete',
                color: AppColors.danger,
                onTap: () => onDelete(city),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.textTertiary),
          const SizedBox(width: 4),
          Text(text,
              style: AppTypography.caption
                  .copyWith(color: AppColors.textSecondary)),
        ],
      );

  Widget _statusBadge(bool active) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: active
              ? Colors.green.withOpacity(0.12)
              : Colors.red.withOpacity(0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          active ? 'Active' : 'Inactive',
          style: AppTypography.caption.copyWith(
            color: active ? Colors.green.shade700 : Colors.red.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color    color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
            Text(label,
                style: AppTypography.caption
                    .copyWith(color: color, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}
