// Phase 6 — Basic Expenses. Will be replaced by full T&E module in Phases 10–18.
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Segmented control for selecting a GST rate from the allowed values.
class GstRatePicker extends StatelessWidget {
  static const rates = [0, 5, 12, 18, 28];

  final double                 selected;
  final ValueChanged<double>   onChanged;

  const GstRatePicker({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: rates
          .map((r) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _RateChip(
                    rate:       r,
                    isSelected: selected == r,
                    onTap:      () => onChanged(r.toDouble()),
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class _RateChip extends StatelessWidget {
  final int  rate;
  final bool isSelected;
  final VoidCallback onTap;

  const _RateChip({
    required this.rate,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.systemBackground,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.separator,
          ),
        ),
        child: Text(
          '$rate%',
          textAlign: TextAlign.center,
          style: AppTypography.footnote.copyWith(
            color:      isSelected ? CupertinoColors.white : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            fontSize:   13,
          ),
        ),
      ),
    );
  }
}
