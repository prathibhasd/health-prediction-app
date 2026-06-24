import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/entity_model.dart';

class EntityListViewMobile extends StatelessWidget {
  final List<EntityModel> items;
  final bool    isLoading;
  final String? error;
  final Future<void> Function({bool reset}) onRefresh;
  final VoidCallback onAddEntity;
  final ValueChanged<EntityModel> onEditEntity;

  const EntityListViewMobile({
    super.key,
    required this.items,
    required this.isLoading,
    required this.error,
    required this.onRefresh,
    required this.onAddEntity,
    required this.onEditEntity,
  });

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
          child: const Icon(CupertinoIcons.chevron_left,
              color: AppColors.primary, size: 20),
        ),
        title: Text('Entities',
            style: AppTypography.headline
                .copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        actions: [
          GestureDetector(
            onTap: onAddEntity,
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Add',
                  style: AppTypography.footnote
                      .copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(CupertinoIcons.exclamationmark_circle,
                  color: AppColors.danger, size: 36),
              const SizedBox(height: 12),
              Text(error!,
                  style: AppTypography.body.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              CupertinoButton(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
                onPressed: () => onRefresh(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.building_2_fill,
                color: AppColors.textTertiary, size: 48),
            const SizedBox(height: 12),
            Text('No entities found',
                style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            CupertinoButton(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
              onPressed: onAddEntity,
              child: const Text('Add Entity'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => onRefresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _EntityCard(
          entity: items[i],
          onEdit: () => onEditEntity(items[i]),
        ),
      ),
    );
  }
}

class _EntityCard extends StatelessWidget {
  final EntityModel entity;
  final VoidCallback onEdit;
  const _EntityCard({required this.entity, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(entity.name,
                    style: AppTypography.headline
                        .copyWith(fontWeight: FontWeight.w600)),
              ),
              _StatusBadge(isActive: entity.isActive),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Edit',
                      style: AppTypography.footnote.copyWith(
                          color: AppColors.primary, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          if (entity.entityTypeName != null) ...[
            const SizedBox(height: 4),
            Text(entity.entityTypeName!,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary)),
          ],
          if (entity.parentEntityName != null) ...[
            const SizedBox(height: 2),
            Row(children: [
              const Icon(CupertinoIcons.link, size: 12, color: AppColors.textTertiary),
              const SizedBox(width: 4),
              Text(entity.parentEntityName!,
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textTertiary)),
            ]),
          ],
          const SizedBox(height: 6),
          _InfoRow(icon: CupertinoIcons.phone,     text: entity.mobileNo),
          if (entity.email?.isNotEmpty == true)
            _InfoRow(icon: CupertinoIcons.mail,    text: entity.email!),
          if (entity.cityName?.isNotEmpty == true)
            _InfoRow(icon: CupertinoIcons.location, text: entity.cityName!),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String   text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Expanded(
            child: Text(text,
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textSecondary),
                overflow: TextOverflow.ellipsis),
          ),
        ]),
      );
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: (isActive ? AppColors.success : AppColors.appleGray)
              .withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          isActive ? 'Active' : 'Inactive',
          style: AppTypography.caption.copyWith(
              color: isActive ? AppColors.success : AppColors.appleGray,
              fontWeight: FontWeight.w600),
        ),
      );
}
