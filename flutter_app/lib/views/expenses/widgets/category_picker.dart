// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/expense_model.dart';

/// 4-per-row icon grid for selecting an expense category on mobile.
/// On web/tablet, shows as a dropdown-style list.
class CategoryPicker extends StatelessWidget {
  final List<ExpenseCategoryModel> categories;
  final int?                       selectedId;
  final ValueChanged<ExpenseCategoryModel> onSelected;

  const CategoryPicker({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap:      true,
      physics:         const NeverScrollableScrollPhysics(),
      gridDelegate:    const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount:    4,
        mainAxisSpacing:   10,
        crossAxisSpacing:  10,
        childAspectRatio:  0.9,
      ),
      itemCount:  categories.length,
      itemBuilder: (_, i) {
        final cat      = categories[i];
        final selected = cat.id == selectedId;
        return _CategoryCell(
          category: cat,
          selected: selected,
          onTap:    () => onSelected(cat),
        );
      },
    );
  }
}

class _CategoryCell extends StatelessWidget {
  final ExpenseCategoryModel category;
  final bool                 selected;
  final VoidCallback         onTap;

  const _CategoryCell({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = category.color;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected
              ? color.withOpacity(0.15)
              : AppColors.systemBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color:  selected ? color : AppColors.separator,
            width:  selected ? 1.5  : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width:  36,
              height: 36,
              decoration: BoxDecoration(
                color:        color.withOpacity(selected ? 0.20 : 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                CupertinoIcons.creditcard_fill,
                size:  17,
                color: color,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              style: AppTypography.caption.copyWith(
                fontSize:   10,
                color:      selected ? color : AppColors.textPrimary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
              maxLines:  2,
              textAlign: TextAlign.center,
              overflow:  TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact dropdown-style list used in web/tablet forms.
class CategoryDropdown extends StatelessWidget {
  final List<ExpenseCategoryModel> categories;
  final int?                       selectedId;
  final ValueChanged<ExpenseCategoryModel> onSelected;

  const CategoryDropdown({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final selected = selectedId != null
        ? categories.where((c) => c.id == selectedId).firstOrNull
        : null;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color:        AppColors.systemBackground,
          borderRadius: BorderRadius.circular(10),
          border:       Border.all(color: AppColors.separator),
        ),
        child: Row(
          children: [
            if (selected != null) ...[
              Container(
                width:  24,
                height: 24,
                decoration: BoxDecoration(
                  color:        selected.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(CupertinoIcons.creditcard_fill,
                    size: 12, color: selected.color),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                selected?.name ?? 'Select category',
                style: AppTypography.subheadline.copyWith(
                  color: selected != null
                      ? AppColors.textPrimary
                      : AppColors.textTertiary,
                  fontSize: 14,
                ),
              ),
            ),
            const Icon(CupertinoIcons.chevron_down,
                size: 13, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 340,
        decoration: const BoxDecoration(
          color:        AppColors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              width:  40,
              height: 4,
              decoration: BoxDecoration(
                color:        AppColors.separator,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'Select Category',
                style: AppTypography.headline.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: categories.length,
                itemBuilder: (ctx, i) {
                  final cat      = categories[i];
                  final isActive = cat.id == selectedId;
                  return GestureDetector(
                    onTap: () {
                      onSelected(cat);
                      Navigator.of(ctx).pop();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      color: isActive
                          ? AppColors.primary.withOpacity(0.06)
                          : null,
                      child: Row(
                        children: [
                          Container(
                            width:  32,
                            height: 32,
                            decoration: BoxDecoration(
                              color:        cat.color.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(CupertinoIcons.creditcard_fill,
                                size: 14, color: cat.color),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            cat.name,
                            style: AppTypography.subheadline.copyWith(
                              color:      isActive
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                              fontWeight: isActive
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              fontSize: 15,
                            ),
                          ),
                          if (isActive) ...[
                            const Spacer(),
                            const Icon(CupertinoIcons.checkmark,
                                size: 15, color: AppColors.primary),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
