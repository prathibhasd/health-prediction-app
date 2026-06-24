import 'dart:ui';
import 'package:flutter/cupertino.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Frosted-glass dialog that collects travel information before the
/// Final DCR is submitted.
///
/// Returns via [onConfirm] with:
///   travelMode   — "public" | "private"
///   kmTravelled  — only set when travelMode == "private"
///   remarks      — optional free-text
class TravelInfoDialog extends StatefulWidget {
  final bool isSubmitting;
  final void Function(String travelMode, int? kmTravelled, String? remarks) onConfirm;

  const TravelInfoDialog({
    super.key,
    required this.isSubmitting,
    required this.onConfirm,
  });

  @override
  State<TravelInfoDialog> createState() => _TravelInfoDialogState();
}

class _TravelInfoDialogState extends State<TravelInfoDialog> {
  String _travelMode = 'public'; // "public" | "private"
  final _kmCtrl      = TextEditingController();
  final _remarksCtrl = TextEditingController();

  @override
  void dispose() {
    _kmCtrl.dispose();
    _remarksCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final km = _travelMode == 'private'
        ? int.tryParse(_kmCtrl.text.trim())
        : null;
    if (_travelMode == 'private' && km == null) {
      _showError('Please enter a valid KM travelled value.');
      return;
    }
    widget.onConfirm(
      _travelMode,
      km,
      _remarksCtrl.text.trim().isEmpty ? null : _remarksCtrl.text.trim(),
    );
  }

  void _showError(String msg) {
    showCupertinoDialog<void>(
      context: context,
      builder: (_) => CupertinoAlertDialog(
        title: const Text('Invalid Input'),
        content: Text(msg),
        actions: [
          CupertinoDialogAction(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.appleSurface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.appleLabelPrimary.withOpacity(0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Icon + title
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.appleBlue.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      CupertinoIcons.car_detailed,
                      size: 22,
                      color: AppColors.appleBlue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Travel Information',
                          style: AppTypography.headline
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Required before submitting DCR',
                          style: AppTypography.caption.copyWith(
                              color: AppColors.appleLabelSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Travel mode
              Text(
                'Travel Mode',
                style: AppTypography.subheadline
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _RadioOption(
                    label: 'Public Transport',
                    icon: CupertinoIcons.bus,
                    selected: _travelMode == 'public',
                    onTap: () => setState(() => _travelMode = 'public'),
                  ),
                  const SizedBox(width: 10),
                  _RadioOption(
                    label: 'Private Transport',
                    icon: CupertinoIcons.car_fill,
                    selected: _travelMode == 'private',
                    onTap: () => setState(() => _travelMode = 'private'),
                  ),
                ],
              ),

              // KM input — only when private
              if (_travelMode == 'private') ...[
                const SizedBox(height: 16),
                Text(
                  'KM Travelled',
                  style: AppTypography.subheadline
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                CupertinoTextField(
                  controller: _kmCtrl,
                  keyboardType: TextInputType.number,
                  placeholder: 'e.g. 45',
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.appleBackground,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.appleSecondary),
                  ),
                  style: AppTypography.subheadline,
                  placeholderStyle: AppTypography.subheadline
                      .copyWith(color: AppColors.appleLabelSecondary),
                ),
              ],

              const SizedBox(height: 16),
              // Remarks
              Text(
                'Remarks (optional)',
                style: AppTypography.subheadline
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: _remarksCtrl,
                placeholder: 'Any travel notes…',
                maxLines: 3,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.appleBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.appleSecondary),
                ),
                style: AppTypography.subheadline,
                placeholderStyle: AppTypography.subheadline
                    .copyWith(color: AppColors.appleLabelSecondary),
              ),

              const SizedBox(height: 24),

              // Submit button
              GestureDetector(
                onTap: widget.isSubmitting ? null : _submit,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.isSubmitting
                          ? [AppColors.appleGray, AppColors.appleGray2]
                          : [AppColors.appleBlue, const Color(0xFF5856D6)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: widget.isSubmitting
                        ? const CupertinoActivityIndicator(
                            color: AppColors.appleSurface)
                        : Text(
                            'Submit Final DCR',
                            style: AppTypography.headline.copyWith(
                              color: AppColors.appleSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Center(
                  child: Text(
                    'Cancel',
                    style: AppTypography.subheadline
                        .copyWith(color: AppColors.appleLabelSecondary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RadioOption extends StatelessWidget {
  final String   label;
  final IconData icon;
  final bool     selected;
  final VoidCallback onTap;

  const _RadioOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.appleBlue.withOpacity(0.10)
                : AppColors.appleBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.appleBlue : AppColors.appleSecondary,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected
                    ? AppColors.appleBlue
                    : AppColors.appleLabelSecondary,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: selected
                      ? AppColors.appleBlue
                      : AppColors.appleLabelSecondary,
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
