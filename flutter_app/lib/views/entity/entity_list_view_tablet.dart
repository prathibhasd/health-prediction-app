import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/entity_model.dart';

/// Tablet layout — 2-column card grid.
class EntityListViewTablet extends StatelessWidget {
  final List<EntityModel> items;
  final bool    isLoading;
  final String? error;
  final Future<void> Function({bool reset}) onRefresh;
  final VoidCallback onAddEntity;
  final ValueChanged<EntityModel> onEditEntity;

  const EntityListViewTablet({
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
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
              onPressed: onAddEntity,
              child: Text('Add Entity',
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
    if (isLoading) return const Center(child: CupertinoActivityIndicator());

    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle,
                color: AppColors.danger, size: 36),
            const SizedBox(height: 12),
            Text(error!,
                style: AppTypography.body.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            CupertinoButton(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
              onPressed: () => onRefresh(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.building_2_fill,
                color: AppColors.textTertiary, size: 56),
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
      child: GridView.builder(
        padding: const EdgeInsets.all(20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 2.0,
        ),
        itemCount: items.length,
        itemBuilder: (_, i) => _EntityGridCard(
          entity: items[i],
          onEdit: () => onEditEntity(items[i]),
        ),
      ),
    );
  }
}

class _EntityGridCard extends StatelessWidget {
  final EntityModel entity;
  final VoidCallback onEdit;
  const _EntityGridCard({required this.entity, required this.onEdit});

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
              offset: const Offset(0, 2)),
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
                        .copyWith(fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ),
              _StatusBadge(isActive: entity.isActive),
            ],
          ),
          if (entity.entityTypeName != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(entity.entityTypeName!,
                  style: AppTypography.footnote
                      .copyWith(color: AppColors.textSecondary)),
            ),
          const Spacer(),
          Row(
            children: [
              const Icon(CupertinoIcons.phone,
                  size: 12, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(entity.mobileNo,
                    style: AppTypography.footnote
                        .copyWith(color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis),
              ),
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Edit',
                      style: AppTypography.caption.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
