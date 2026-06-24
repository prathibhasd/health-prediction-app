import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/entity_model.dart';

/// Web layout — full data table with header + "Add Entity" button.
class EntityListViewWeb extends StatelessWidget {
  final List<EntityModel> items;
  final bool    isLoading;
  final String? error;
  final int     total;
  final Future<void> Function({bool reset}) onRefresh;
  final VoidCallback onAddEntity;
  final ValueChanged<EntityModel> onEditEntity;

  const EntityListViewWeb({
    super.key,
    required this.items,
    required this.isLoading,
    required this.error,
    required this.total,
    required this.onRefresh,
    required this.onAddEntity,
    required this.onEditEntity,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header row ─────────────────────────────────────────────────
              Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: const Icon(CupertinoIcons.chevron_left,
                        color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Entities',
                          style: AppTypography.title2
                              .copyWith(fontWeight: FontWeight.w700)),
                      Text('$total ${total == 1 ? 'entity' : 'entities'} total',
                          style: AppTypography.footnote
                              .copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                  const Spacer(),
                  // Refresh
                  GestureDetector(
                    onTap: () => onRefresh(),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.separator),
                      ),
                      child: const Icon(CupertinoIcons.refresh,
                          size: 16, color: AppColors.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Add Entity button
                  GestureDetector(
                    onTap: onAddEntity,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(CupertinoIcons.plus,
                              color: Colors.white, size: 14),
                          const SizedBox(width: 6),
                          Text('Add Entity',
                              style: AppTypography.subheadline.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Table card ─────────────────────────────────────────────────
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 2)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _buildContent(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(CupertinoIcons.exclamationmark_circle,
                color: AppColors.danger, size: 40),
            const SizedBox(height: 12),
            Text(error!,
                style: AppTypography.body
                    .copyWith(color: AppColors.textSecondary)),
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
            Text('No entities yet',
                style: AppTypography.title3
                    .copyWith(color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            Text('Click "Add Entity" to create the first one.',
                style: AppTypography.body
                    .copyWith(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return Column(
      children: [
        // ── Column header row ───────────────────────────────────────────────
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(
                bottom: BorderSide(color: AppColors.separator, width: 1)),
          ),
          child: Row(
            children: [
              _hdr('Name',          flex: 3),
              _hdr('Entity Type',   flex: 2),
              _hdr('Parent Entity', flex: 2),
              _hdr('Mobile No',     flex: 2),
              _hdr('Email',         flex: 2),
              _hdr('City',          flex: 2),
              _hdr('Status',        flex: 1),
              _hdr('Actions',       flex: 1, center: true),
            ],
          ),
        ),
        // ── Rows ────────────────────────────────────────────────────────────
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: AppColors.separator),
            itemBuilder: (_, i) => _TableRow(
              entity: items[i],
              onEdit: () => onEditEntity(items[i]),
            ),
          ),
        ),
      ],
    );
  }

  static Widget _hdr(String label,
          {int flex = 1, bool center = false}) =>
      Expanded(
        flex: flex,
        child: Text(
          label,
          style: AppTypography.footnote.copyWith(
              color: AppColors.textSecondary, fontWeight: FontWeight.w600),
          textAlign: center ? TextAlign.center : TextAlign.left,
        ),
      );
}

class _TableRow extends StatefulWidget {
  final EntityModel entity;
  final VoidCallback onEdit;
  const _TableRow({required this.entity, required this.onEdit});

  @override
  State<_TableRow> createState() => _TableRowState();
}

class _TableRowState extends State<_TableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit:  (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        color: _hovered
            ? AppColors.systemBackground
            : AppColors.cardBackground,
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            // Name
            Expanded(
              flex: 3,
              child: Text(widget.entity.name,
                  style: AppTypography.subheadline
                      .copyWith(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ),
            // Entity Type
            Expanded(
              flex: 2,
              child: Text(widget.entity.entityTypeName ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
            ),
            // Parent Entity
            Expanded(
              flex: 2,
              child: Text(widget.entity.parentEntityName ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
            ),
            // Mobile No
            Expanded(
              flex: 2,
              child: Text(widget.entity.mobileNo,
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
            ),
            // Email
            Expanded(
              flex: 2,
              child: Text(widget.entity.email ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
            ),
            // City
            Expanded(
              flex: 2,
              child: Text(widget.entity.cityName ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
            ),
            // Status
            Expanded(
              flex: 1,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (widget.entity.isActive
                          ? AppColors.success
                          : AppColors.appleGray)
                      .withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.entity.isActive ? 'Active' : 'Inactive',
                  style: AppTypography.caption.copyWith(
                      color: widget.entity.isActive
                          ? AppColors.success
                          : AppColors.appleGray,
                      fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            // Actions
            Expanded(
              flex: 1,
              child: Center(
                child: GestureDetector(
                  onTap: widget.onEdit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Edit',
                        style: AppTypography.footnote.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
