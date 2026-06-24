import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/warehouse_model.dart';

class WarehouseListViewWeb extends StatelessWidget {
  final List<WarehouseModel>          items;
  final bool                          isLoading;
  final String?                       error;
  final int                           total;
  final VoidCallback                  onRefresh;
  final VoidCallback                  onAdd;
  final ValueChanged<WarehouseModel>  onEdit;
  final ValueChanged<WarehouseModel>  onDelete;

  const WarehouseListViewWeb({super.key, required this.items, required this.isLoading,
    required this.error, required this.total, required this.onRefresh,
    required this.onAdd, required this.onEdit, required this.onDelete});

  static const _cols   = ['ID', 'Name', 'License No', 'Contact Person', 'Email', 'Mobile', 'GSTIN', 'City', 'State', 'Status', 'Actions'];
  static const _widths = [50.0, 150.0, 130.0, 130.0, 150.0, 110.0, 110.0, 100.0, 110.0, 80.0, 110.0];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Warehouses', style: AppTypography.title2.copyWith(fontWeight: FontWeight.w700)),
            const Spacer(),
            GestureDetector(
              onTap: onAdd,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(CupertinoIcons.plus, size: 15, color: Colors.white),
                  const SizedBox(width: 6),
                  Text('Add Warehouse', style: AppTypography.subheadline.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text('$total warehouses total', style: AppTypography.footnote.copyWith(color: AppColors.textTertiary)),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 3))],
              ),
              child: Column(children: [
                _headerRow(),
                const Divider(height: 1, color: AppColors.systemBackground),
                Expanded(child: _body()),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _headerRow() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(children: List.generate(_cols.length, (i) => SizedBox(
      width: _widths[i],
      child: Text(_cols[i], style: AppTypography.caption.copyWith(color: AppColors.textTertiary, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
    ))),
  );

  Widget _body() {
    if (isLoading) return const Center(child: CupertinoActivityIndicator());
    if (error != null) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Text(error!, style: AppTypography.subheadline.copyWith(color: AppColors.danger)),
      const SizedBox(height: 12),
      CupertinoButton(onPressed: onRefresh, child: const Text('Retry')),
    ]));
    if (items.isEmpty) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(CupertinoIcons.building_2_fill, size: 40, color: AppColors.textTertiary),
      const SizedBox(height: 10),
      Text('No warehouses found', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary)),
    ]));
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.systemBackground),
      itemBuilder: (ctx, i) => _WhRow(item: items[i], widths: _widths, onEdit: onEdit, onDelete: onDelete),
    );
  }
}

class _WhRow extends StatefulWidget {
  final WarehouseModel               item;
  final List<double>                 widths;
  final ValueChanged<WarehouseModel> onEdit;
  final ValueChanged<WarehouseModel> onDelete;
  const _WhRow({required this.item, required this.widths, required this.onEdit, required this.onDelete});
  @override State<_WhRow> createState() => _WhRowState();
}

class _WhRowState extends State<_WhRow> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    final wh = widget.item;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit:  (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: _hover ? AppColors.primary.withOpacity(0.04) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(children: [
          SizedBox(width: widget.widths[0],  child: Text('${wh.id}', style: AppTypography.subheadline.copyWith(color: AppColors.textTertiary))),
          SizedBox(width: widget.widths[1],  child: Text(wh.name, style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
          SizedBox(width: widget.widths[2],  child: Text(wh.entityLicenseNumber ?? '—', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
          SizedBox(width: widget.widths[3],  child: Text(wh.entityContactPerson ?? '—', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
          SizedBox(width: widget.widths[4],  child: Text(wh.email ?? '—', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
          SizedBox(width: widget.widths[5],  child: Text(wh.mobileNo ?? '—', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary))),
          SizedBox(width: widget.widths[6],  child: Text(wh.gstin ?? '—', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
          SizedBox(width: widget.widths[7],  child: Text(wh.cityName ?? '—', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
          SizedBox(width: widget.widths[8],  child: Text(wh.stateName ?? '—', style: AppTypography.subheadline.copyWith(color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
          SizedBox(width: widget.widths[9],  child: _statusBadge(wh.accountStatus)),
          SizedBox(width: widget.widths[10], child: Row(children: [
            _IconAction(icon: CupertinoIcons.pencil, color: AppColors.primary, onTap: () => widget.onEdit(wh)),
            const SizedBox(width: 6),
            _IconAction(icon: CupertinoIcons.trash, color: AppColors.danger, onTap: () => widget.onDelete(wh)),
          ])),
        ]),
      ),
    );
  }

  Widget _statusBadge(String status) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: status == 'active' ? Colors.green.withOpacity(0.12) : Colors.red.withOpacity(0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(status == 'active' ? 'Active' : 'Inactive',
      style: AppTypography.caption.copyWith(
        color: status == 'active' ? Colors.green.shade700 : Colors.red.shade700, fontWeight: FontWeight.w600)),
  );
}

class _IconAction extends StatelessWidget {
  final IconData icon; final Color color; final VoidCallback onTap;
  const _IconAction({required this.icon, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 32, height: 32,
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 15, color: color),
    ),
  );
}
