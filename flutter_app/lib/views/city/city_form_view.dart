import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/device_helper.dart';
import '../../models/reference_models.dart';

class CityFormView extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController pinCodeCtrl;
  final TextEditingController latCtrl;
  final TextEditingController lngCtrl;

  final List<StateModel> states;
  final int?             selectedStateId;

  final bool         isSaving;
  final bool         isEdit;
  final ValueChanged<int?> onStateChanged;
  final VoidCallback       onViewLocation;
  final VoidCallback       onClearLocation;
  final VoidCallback       onSave;
  final VoidCallback       onReset;

  const CityFormView({
    super.key,
    required this.nameCtrl,
    required this.pinCodeCtrl,
    required this.latCtrl,
    required this.lngCtrl,
    required this.states,
    required this.selectedStateId,
    required this.isSaving,
    required this.isEdit,
    required this.onStateChanged,
    required this.onViewLocation,
    required this.onClearLocation,
    required this.onSave,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = DeviceHelper.isWeb(context) || DeviceHelper.isTablet(context);
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 40 : 16, vertical: 20),
      child: isWide ? _wideLayout() : _narrowLayout(),
    );
  }

  // ── Wide (2-col) ──────────────────────────────────────────────────────────
  Widget _wideLayout() => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Section(label: 'City Details', children: [
                _Row2(
                  _FormField(ctrl: nameCtrl, label: 'City Name', required: true),
                  _StateDropdown(
                    states: states,
                    value: selectedStateId,
                    onChanged: onStateChanged,
                  ),
                ),
                _Row2(
                  _FormField(
                    ctrl: pinCodeCtrl,
                    label: 'Pin Code',
                    required: true,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox.shrink(),
                ),
              ]),
              _Section(label: 'Location', children: [
                _Row2(
                  _FormField(
                    ctrl: latCtrl,
                    label: 'Latitude',
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                  ),
                  _FormField(
                    ctrl: lngCtrl,
                    label: 'Longitude',
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true, signed: true),
                  ),
                ),
                _LocationButtons(
                  onView: onViewLocation,
                  onClear: onClearLocation,
                ),
              ]),
              const SizedBox(height: 24),
              _ActionButtons(isSaving: isSaving, onSave: onSave, onReset: onReset),
              const SizedBox(height: 40),
            ],
          ),
        ),
      );

  // ── Narrow (single-col) ───────────────────────────────────────────────────
  Widget _narrowLayout() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Section(label: 'City Details', children: [
            _FormField(ctrl: nameCtrl, label: 'City Name', required: true),
            const SizedBox(height: 12),
            _StateDropdown(
              states: states,
              value: selectedStateId,
              onChanged: onStateChanged,
            ),
            const SizedBox(height: 12),
            _FormField(
              ctrl: pinCodeCtrl,
              label: 'Pin Code',
              required: true,
              keyboardType: TextInputType.number,
            ),
          ]),
          _Section(label: 'Location', children: [
            _FormField(
              ctrl: latCtrl,
              label: 'Latitude',
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
            ),
            const SizedBox(height: 12),
            _FormField(
              ctrl: lngCtrl,
              label: 'Longitude',
              keyboardType: const TextInputType.numberWithOptions(
                  decimal: true, signed: true),
            ),
            const SizedBox(height: 12),
            _LocationButtons(onView: onViewLocation, onClear: onClearLocation),
          ]),
          const SizedBox(height: 24),
          _ActionButtons(isSaving: isSaving, onSave: onSave, onReset: onReset),
          const SizedBox(height: 40),
        ],
      );
}

// ── Section container ─────────────────────────────────────────────────────────
class _Section extends StatelessWidget {
  final String       label;
  final List<Widget> children;
  const _Section({required this.label, required this.children});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text(label.toUpperCase(),
              style: AppTypography.caption.copyWith(
                  color: AppColors.textTertiary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8)),
          const SizedBox(height: 10),
          Container(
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
                children: children),
          ),
        ],
      );
}

// ── Two-column row ────────────────────────────────────────────────────────────
class _Row2 extends StatelessWidget {
  final Widget left;
  final Widget right;
  const _Row2(this.left, this.right);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 14),
            Expanded(child: right),
          ],
        ),
      );
}

// ── Text field ────────────────────────────────────────────────────────────────
class _FormField extends StatelessWidget {
  final TextEditingController ctrl;
  final String                label;
  final bool                  required;
  final TextInputType?        keyboardType;

  const _FormField({
    required this.ctrl,
    required this.label,
    this.required    = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FieldLabel(label: label, required: required),
          const SizedBox(height: 4),
          TextField(
            controller:   ctrl,
            keyboardType: keyboardType,
            style: AppTypography.subheadline
                .copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              filled:    true,
              fillColor: AppColors.systemBackground,
              hintText:  label,
              hintStyle: AppTypography.subheadline
                  .copyWith(color: AppColors.textTertiary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:   BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ],
      );
}

// ── State dropdown ────────────────────────────────────────────────────────────
class _StateDropdown extends StatelessWidget {
  final List<StateModel>  states;
  final int?              value;
  final ValueChanged<int?> onChanged;

  const _StateDropdown({
    required this.states,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel(label: 'State', required: true),
          const SizedBox(height: 4),
          DropdownButtonFormField<int>(
            value:     value,
            items:     states
                .map((s) => DropdownMenuItem(value: s.id, child: Text(s.stateName)))
                .toList(),
            onChanged: onChanged,
            hint: Text('Select state',
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textTertiary)),
            style: AppTypography.subheadline
                .copyWith(color: AppColors.textPrimary),
            decoration: InputDecoration(
              filled:    true,
              fillColor: AppColors.systemBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide:   BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            isExpanded: true,
          ),
        ],
      );
}

// ── Location action buttons ───────────────────────────────────────────────────
class _LocationButtons extends StatelessWidget {
  final VoidCallback onView;
  final VoidCallback onClear;
  const _LocationButtons({required this.onView, required this.onClear});

  @override
  Widget build(BuildContext context) => Row(children: [
        _LocBtn(
          icon:  CupertinoIcons.map,
          label: 'View Location',
          color: AppColors.primary,
          onTap: onView,
        ),
        const SizedBox(width: 10),
        _LocBtn(
          icon:  CupertinoIcons.xmark_circle,
          label: 'Clear Location',
          color: AppColors.textSecondary,
          onTap: onClear,
        ),
      ]);
}

class _LocBtn extends StatelessWidget {
  final IconData     icon;
  final String       label;
  final Color        color;
  final VoidCallback onTap;
  const _LocBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: AppTypography.caption.copyWith(
                    color: color, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

// ── Submit / Reset ────────────────────────────────────────────────────────────
class _ActionButtons extends StatelessWidget {
  final bool         isSaving;
  final VoidCallback onSave;
  final VoidCallback onReset;
  const _ActionButtons(
      {required this.isSaving, required this.onSave, required this.onReset});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: FilledButton(
            onPressed: isSaving ? null : onSave,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: isSaving
                ? const CupertinoActivityIndicator(color: Colors.white)
                : Text('Submit',
                    style: AppTypography.subheadline.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton(
            onPressed: isSaving ? null : onReset,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: BorderSide(
                  color: AppColors.textTertiary.withOpacity(0.5)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Reset',
                style: AppTypography.subheadline.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500)),
          ),
        ),
      ]);
}

// ── Field label with optional red star ───────────────────────────────────────
class _FieldLabel extends StatelessWidget {
  final String label;
  final bool   required;
  const _FieldLabel({required this.label, this.required = false});

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(label,
            style: AppTypography.footnote.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500)),
        if (required)
          Text(' *',
              style: AppTypography.footnote
                  .copyWith(color: AppColors.danger)),
      ]);
}
