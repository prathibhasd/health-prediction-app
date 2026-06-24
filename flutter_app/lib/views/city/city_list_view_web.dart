import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../models/reference_models.dart';

class CityListViewWeb extends StatelessWidget {
  final List<CityModel>          cities;
  final bool                     isLoading;
  final String?                  error;
  final int                      total;
  final VoidCallback             onRefresh;
  final VoidCallback             onAdd;
  final ValueChanged<CityModel>  onEdit;
  final ValueChanged<CityModel>  onDelete;
  final VoidCallback             onExport;

  const CityListViewWeb({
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

  static const _cols = ['ID', 'Name', 'State', 'Pin Code', 'Latitude', 'Longitude', 'Actions'];
  static const _colWidths = [60.0, 180.0, 160.0, 100.0, 110.0, 110.0, 120.0];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.systemBackground,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Row(
              children: [
                Text('View Cities',
                    style: AppTypography.title2
                        .copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                _HeaderBtn(
                  icon:  CupertinoIcons.arrow_down_doc,
                  label: 'Export',
                  onTap: onExport,
                  outlined: true,
                ),
                const SizedBox(width: 10),
                _HeaderBtn(
                  icon:  CupertinoIcons.plus,
                  label: 'Add City',
                  onTap: onAdd,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('$total cities total',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.textTertiary)),
            const SizedBox(height: 16),

            // ── Table ────────────────────────────────────────────────────────
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // header row
                    _TableHeader(cols: _cols, widths: _colWidths),
                    const Divider(height: 1, color: AppColors.systemBackground),
                    // body
                    Expanded(child: _body()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    if (isLoading) {
      return const Center(child: CupertinoActivityIndicator());
    }
    if (error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(error!,
              style: AppTypography.subheadline.copyWith(color: AppColors.danger)),
          const SizedBox(height: 12),
          CupertinoButton(onPressed: onRefresh, child: const Text('Retry')),
        ]),
      );
    }
    if (cities.isEmpty) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(CupertinoIcons.map, size: 40, color: AppColors.textTertiary),
          const SizedBox(height: 10),
          Text('No cities found',
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textSecondary)),
        ]),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: cities.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: AppColors.systemBackground),
      itemBuilder: (ctx, i) => _CityRow(
        city:      cities[i],
        widths:    _colWidths,
        onEdit:    onEdit,
        onDelete:  onDelete,
      ),
    );
  }
}

// ── Header row ────────────────────────────────────────────────────────────────
class _TableHeader extends StatelessWidget {
  final List<String> cols;
  final List<double> widths;
  const _TableHeader({required this.cols, required this.widths});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: List.generate(cols.length, (i) => SizedBox(
            width: i == cols.length - 1 ? widths[i] : widths[i],
            child: Text(
              cols[i],
              style: AppTypography.caption.copyWith(
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          )),
        ),
      );
}

// ── Data row ──────────────────────────────────────────────────────────────────
class _CityRow extends StatefulWidget {
  final CityModel               city;
  final List<double>            widths;
  final ValueChanged<CityModel> onEdit;
  final ValueChanged<CityModel> onDelete;

  const _CityRow({
    required this.city,
    required this.widths,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_CityRow> createState() => _CityRowState();
}

class _CityRowState extends State<_CityRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.city;
    return MouseRegion(
      onEnter:  (_) => setState(() => _hover = true),
      onExit:   (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: _hover
            ? AppColors.primary.withOpacity(0.04)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            // ID
            SizedBox(
              width: widget.widths[0],
              child: Text('${c.id}',
                  style: AppTypography.subheadline.copyWith(
                      color: AppColors.textTertiary,
                      fontWeight: FontWeight.w500)),
            ),
            // Name
            SizedBox(
              width: widget.widths[1],
              child: Text(c.name,
                  style: AppTypography.subheadline
                      .copyWith(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ),
            // State
            SizedBox(
              width: widget.widths[2],
              child: Text(c.stateName ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis),
            ),
            // Pin Code
            SizedBox(
              width: widget.widths[3],
              child: Text(c.pinCode ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary)),
            ),
            // Latitude
            SizedBox(
              width: widget.widths[4],
              child: Text(c.latitude ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary)),
            ),
            // Longitude
            SizedBox(
              width: widget.widths[5],
              child: Text(c.longitude ?? '—',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textSecondary)),
            ),
            // Actions
            SizedBox(
              width: widget.widths[6],
              child: Row(children: [
                _IconAction(
                  icon:  CupertinoIcons.pencil,
                  color: AppColors.primary,
                  onTap: () => widget.onEdit(c),
                ),
                const SizedBox(width: 6),
                _IconAction(
                  icon:  CupertinoIcons.trash,
                  color: AppColors.danger,
                  onTap: () => widget.onDelete(c),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData     icon;
  final Color        color;
  final VoidCallback onTap;
  const _IconAction({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
      );
}

class _HeaderBtn extends StatelessWidget {
  final IconData icon;
  final String   label;
  final VoidCallback onTap;
  final bool     outlined;
  const _HeaderBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color:  outlined ? Colors.transparent : AppColors.primary,
            border: outlined
                ? Border.all(color: AppColors.primary.withOpacity(0.5))
                : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon,
                size: 15,
                color: outlined ? AppColors.primary : Colors.white),
            const SizedBox(width: 6),
            Text(label,
                style: AppTypography.subheadline.copyWith(
                  color: outlined ? AppColors.primary : Colors.white,
                  fontWeight: FontWeight.w600,
                )),
          ]),
        ),
      );
}
