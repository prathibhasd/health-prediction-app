import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Single labelled unit row used inside CollectionFormView and CollectionDetailView.
///
/// In view-only mode (readOnly: true) shows value as text.
/// In edit mode shows a stepper (− value +).
class CollectionUnitRow extends StatelessWidget {
  final String label;
  final int value;
  final bool readOnly;
  final ValueChanged<int>? onChanged;
  final Color accentColor;

  const CollectionUnitRow({
    super.key,
    required this.label,
    required this.value,
    this.readOnly = false,
    this.onChanged,
    this.accentColor = AppColors.appleBlue,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.subheadline.copyWith(
                color: AppColors.appleLabelPrimary,
              ),
            ),
          ),
          if (readOnly)
            _ReadValue(value: value, accentColor: accentColor)
          else
            _Stepper(
              value: value,
              accentColor: accentColor,
              onChanged: onChanged ?? (_) {},
            ),
        ],
      ),
    );
  }
}

class _ReadValue extends StatelessWidget {
  final int value;
  final Color accentColor;

  const _ReadValue({required this.value, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: accentColor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$value',
        style: AppTypography.headline.copyWith(
          color: accentColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int value;
  final Color accentColor;
  final ValueChanged<int> onChanged;

  const _Stepper({
    required this.value,
    required this.accentColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepBtn(
          icon: CupertinoIcons.minus,
          enabled: value > 0,
          accentColor: accentColor,
          onTap: () => onChanged(value - 1),
        ),
        Container(
          width: 40,
          alignment: Alignment.center,
          child: Text(
            '$value',
            style: AppTypography.headline.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.appleLabelPrimary,
            ),
          ),
        ),
        _StepBtn(
          icon: CupertinoIcons.plus,
          enabled: true,
          accentColor: accentColor,
          onTap: () => onChanged(value + 1),
        ),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final Color accentColor;
  final VoidCallback onTap;

  const _StepBtn({
    required this.icon,
    required this.enabled,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? accentColor.withOpacity(0.12) : AppColors.appleBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 14,
          color: enabled ? accentColor : AppColors.appleGray2,
        ),
      ),
    );
  }
}
