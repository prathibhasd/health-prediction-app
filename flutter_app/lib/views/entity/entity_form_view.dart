import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/device_helper.dart';
import '../../models/entity_model.dart';
import '../../models/reference_models.dart';

/// Pure UI for Add / Edit Entity form.
/// All state and callbacks come from EntityFormPage.
class EntityFormView extends StatelessWidget {
  // ── Text controllers ──────────────────────────────────────────────────────
  final TextEditingController nameCtrl;
  final TextEditingController licenseCtrl;
  final TextEditingController panCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController pincodeCtrl;
  final TextEditingController faxCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController mobileCtrl;
  final TextEditingController bankAccountCtrl;
  final TextEditingController ifscCtrl;
  final TextEditingController customerCareCtrl;
  final TextEditingController gstinCtrl;
  final TextEditingController billingAddressCtrl;
  final TextEditingController latitudeCtrl;
  final TextEditingController longitudeCtrl;
  final TextEditingController manufacturerMarketingCtrl;
  final TextEditingController usernameCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController confirmPasswordCtrl;

  // ── Dropdown data ─────────────────────────────────────────────────────────
  final List<EntityTypeModel> entityTypes;
  final List<StateModel>      states;
  final List<CityModel>       cities;

  // ── Selected values ───────────────────────────────────────────────────────
  final int?      selectedEntityTypeId;
  final int?      selectedStateId;
  final int?      selectedCityId;
  final DateTime? licenseValidity;
  final bool      isCitiesLoading;

  // ── Logo ──────────────────────────────────────────────────────────────────
  final Uint8List? logoBytes;
  final String?    existingLogoUrl;

  // ── State flags ───────────────────────────────────────────────────────────
  final bool isSaving;
  final bool isEdit;

  // ── Callbacks ─────────────────────────────────────────────────────────────
  final ValueChanged<int?> onEntityTypeChanged;
  final ValueChanged<int?> onStateChanged;
  final ValueChanged<int?> onCityChanged;
  final VoidCallback       onPickLicenseDate;
  final VoidCallback       onPickLogo;
  final VoidCallback       onSave;
  final VoidCallback       onReset;

  const EntityFormView({
    super.key,
    required this.nameCtrl,
    required this.licenseCtrl,
    required this.panCtrl,
    required this.addressCtrl,
    required this.pincodeCtrl,
    required this.faxCtrl,
    required this.emailCtrl,
    required this.mobileCtrl,
    required this.bankAccountCtrl,
    required this.ifscCtrl,
    required this.customerCareCtrl,
    required this.gstinCtrl,
    required this.billingAddressCtrl,
    required this.latitudeCtrl,
    required this.longitudeCtrl,
    required this.manufacturerMarketingCtrl,
    required this.usernameCtrl,
    required this.passwordCtrl,
    required this.confirmPasswordCtrl,
    required this.entityTypes,
    required this.states,
    required this.cities,
    required this.selectedEntityTypeId,
    required this.selectedStateId,
    required this.selectedCityId,
    required this.licenseValidity,
    required this.isCitiesLoading,
    required this.logoBytes,
    required this.existingLogoUrl,
    required this.isSaving,
    required this.isEdit,
    required this.onEntityTypeChanged,
    required this.onStateChanged,
    required this.onCityChanged,
    required this.onPickLicenseDate,
    required this.onPickLogo,
    required this.onSave,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = DeviceHelper.isWeb(context) || DeviceHelper.isTablet(context);
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
          horizontal: isWide ? 40 : 16, vertical: 20),
      child: isWide ? _wideLayout(context) : _narrowLayout(context),
    );
  }

  // ── Wide (web / tablet): 2-column grid ───────────────────────────────────
  Widget _wideLayout(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Section(label: 'Basic Information', children: [
              _Row2(
                _DropdownField(
                  label: 'Entity Type',
                  items: entityTypes
                      .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                      .toList(),
                  value: selectedEntityTypeId,
                  onChanged: onEntityTypeChanged,
                  hint: 'Select type',
                ),
                _TextField(ctrl: nameCtrl, label: 'Name', required: true),
              ),
              _Row2(
                _TextField(ctrl: licenseCtrl, label: 'License Number'),
                _TextField(ctrl: panCtrl, label: 'PAN'),
              ),
              _Row2(
                _TextField(ctrl: gstinCtrl, label: 'GSTIN'),
                _DateField(
                  label: 'License Validity',
                  value: licenseValidity,
                  onTap: onPickLicenseDate,
                ),
              ),
              _Row2(
                _TextField(ctrl: manufacturerMarketingCtrl, label: 'Manufacturer & Marketing'),
                _LogoPicker(
                  logoBytes: logoBytes,
                  existingLogoUrl: existingLogoUrl,
                  onTap: onPickLogo,
                ),
              ),
            ]),
            _Section(label: 'Location', children: [
              _Row2(
                _DropdownField(
                  label: 'State',
                  items: states
                      .map((s) => DropdownMenuItem(value: s.id, child: Text(s.stateName)))
                      .toList(),
                  value: selectedStateId,
                  onChanged: onStateChanged,
                  hint: 'Select state',
                ),
                isCitiesLoading
                    ? const _LoadingField(label: 'City')
                    : _DropdownField(
                        label: 'City',
                        items: cities
                            .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                            .toList(),
                        value: selectedCityId,
                        onChanged: onCityChanged,
                        hint: 'Select city',
                      ),
              ),
              _Row2(
                _TextField(ctrl: addressCtrl, label: 'Address', maxLines: 2),
                _TextField(ctrl: pincodeCtrl, label: 'Pincode',
                    keyboardType: TextInputType.number),
              ),
              _Row2(
                _TextField(ctrl: latitudeCtrl, label: 'Latitude',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                _TextField(ctrl: longitudeCtrl, label: 'Longitude',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true)),
              ),
            ]),
            _Section(label: 'Contact', children: [
              _Row2(
                _TextField(ctrl: mobileCtrl, label: 'Mobile No',
                    required: true, keyboardType: TextInputType.phone),
                _TextField(ctrl: emailCtrl, label: 'Email',
                    keyboardType: TextInputType.emailAddress),
              ),
              _Row2(
                _TextField(ctrl: faxCtrl, label: 'Fax Number'),
                _TextField(ctrl: customerCareCtrl, label: 'Customer Care No',
                    keyboardType: TextInputType.phone),
              ),
            ]),
            _Section(label: 'Banking', children: [
              _Row2(
                _TextField(ctrl: bankAccountCtrl, label: 'Bank Account Number'),
                _TextField(ctrl: ifscCtrl, label: 'IFSC Code'),
              ),
            ]),
            _Section(label: 'Other', children: [
              _TextField(ctrl: billingAddressCtrl,
                  label: 'Billing Address', maxLines: 3),
            ]),
            _Section(label: 'Credentials', children: [
              _Row2(
                _TextField(ctrl: usernameCtrl, label: 'Username', required: true),
                const SizedBox.shrink(),
              ),
              _Row2(
                _PasswordField(ctrl: passwordCtrl,
                    label: 'Password', required: !isEdit),
                _PasswordField(ctrl: confirmPasswordCtrl,
                    label: 'Confirm Password', required: !isEdit),
              ),
            ]),
            const SizedBox(height: 24),
            _ActionButtons(isSaving: isSaving, onSave: onSave, onReset: onReset),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // ── Narrow (mobile): single column ───────────────────────────────────────
  Widget _narrowLayout(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Section(label: 'Basic Information', children: [
          _DropdownField(
            label: 'Entity Type',
            items: entityTypes
                .map((t) => DropdownMenuItem(value: t.id, child: Text(t.name)))
                .toList(),
            value: selectedEntityTypeId,
            onChanged: onEntityTypeChanged,
            hint: 'Select type',
          ),
          const SizedBox(height: 12),
          _TextField(ctrl: nameCtrl, label: 'Name', required: true),
          const SizedBox(height: 12),
          _TextField(ctrl: licenseCtrl, label: 'License Number'),
          const SizedBox(height: 12),
          _TextField(ctrl: panCtrl, label: 'PAN'),
          const SizedBox(height: 12),
          _TextField(ctrl: gstinCtrl, label: 'GSTIN'),
          const SizedBox(height: 12),
          _DateField(label: 'License Validity', value: licenseValidity, onTap: onPickLicenseDate),
          const SizedBox(height: 12),
          _TextField(ctrl: manufacturerMarketingCtrl, label: 'Manufacturer & Marketing'),
          const SizedBox(height: 12),
          _LogoPicker(
            logoBytes: logoBytes,
            existingLogoUrl: existingLogoUrl,
            onTap: onPickLogo,
          ),
        ]),
        _Section(label: 'Location', children: [
          _DropdownField(
            label: 'State',
            items: states
                .map((s) => DropdownMenuItem(value: s.id, child: Text(s.stateName)))
                .toList(),
            value: selectedStateId,
            onChanged: onStateChanged,
            hint: 'Select state',
          ),
          const SizedBox(height: 12),
          isCitiesLoading
              ? const _LoadingField(label: 'City')
              : _DropdownField(
                  label: 'City',
                  items: cities
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  value: selectedCityId,
                  onChanged: onCityChanged,
                  hint: 'Select city',
                ),
          const SizedBox(height: 12),
          _TextField(ctrl: addressCtrl, label: 'Address', maxLines: 2),
          const SizedBox(height: 12),
          _TextField(ctrl: pincodeCtrl, label: 'Pincode',
              keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          _TextField(ctrl: latitudeCtrl, label: 'Latitude',
              keyboardType: const TextInputType.numberWithOptions(decimal: true)),
          const SizedBox(height: 12),
          _TextField(ctrl: longitudeCtrl, label: 'Longitude',
              keyboardType: const TextInputType.numberWithOptions(decimal: true)),
        ]),
        _Section(label: 'Contact', children: [
          _TextField(ctrl: mobileCtrl, label: 'Mobile No',
              required: true, keyboardType: TextInputType.phone),
          const SizedBox(height: 12),
          _TextField(ctrl: emailCtrl, label: 'Email',
              keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 12),
          _TextField(ctrl: faxCtrl, label: 'Fax Number'),
          const SizedBox(height: 12),
          _TextField(ctrl: customerCareCtrl, label: 'Customer Care No',
              keyboardType: TextInputType.phone),
        ]),
        _Section(label: 'Banking', children: [
          _TextField(ctrl: bankAccountCtrl, label: 'Bank Account Number'),
          const SizedBox(height: 12),
          _TextField(ctrl: ifscCtrl, label: 'IFSC Code'),
        ]),
        _Section(label: 'Other', children: [
          _TextField(ctrl: billingAddressCtrl,
              label: 'Billing Address', maxLines: 3),
        ]),
        _Section(label: 'Credentials', children: [
          _TextField(ctrl: usernameCtrl, label: 'Username', required: true),
          const SizedBox(height: 12),
          _PasswordField(ctrl: passwordCtrl, label: 'Password', required: !isEdit),
          const SizedBox(height: 12),
          _PasswordField(ctrl: confirmPasswordCtrl, label: 'Confirm Password',
              required: !isEdit),
        ]),
        const SizedBox(height: 24),
        _ActionButtons(isSaving: isSaving, onSave: onSave, onReset: onReset),
        const SizedBox(height: 40),
      ],
    );
  }
}

// ── Shared form widgets ───────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String       label;
  final List<Widget> children;
  const _Section({required this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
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
            children: children,
          ),
        ),
      ],
    );
  }
}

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

class _TextField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final bool required;
  final int maxLines;
  final TextInputType? keyboardType;

  const _TextField({
    required this.ctrl,
    required this.label,
    this.required = false,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: label, required: required),
        const SizedBox(height: 4),
        TextField(
          controller:   ctrl,
          maxLines:     maxLines,
          keyboardType: keyboardType,
          style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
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
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }
}

class _PasswordField extends StatefulWidget {
  final TextEditingController ctrl;
  final String label;
  final bool required;
  const _PasswordField(
      {required this.ctrl, required this.label, this.required = false});

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: widget.label, required: widget.required),
        const SizedBox(height: 4),
        TextField(
          controller:  widget.ctrl,
          obscureText: _obscure,
          style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
          decoration: InputDecoration(
            filled:    true,
            fillColor: AppColors.systemBackground,
            hintText:  widget.label,
            hintStyle: AppTypography.subheadline
                .copyWith(color: AppColors.textTertiary),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:   BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            suffixIcon: GestureDetector(
              onTap: () => setState(() => _obscure = !_obscure),
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Icon(
                  _obscure ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String                     label;
  final List<DropdownMenuItem<int>> items;
  final int?                        value;
  final ValueChanged<int?>          onChanged;
  final String                      hint;

  const _DropdownField({
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.hint,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: label),
        const SizedBox(height: 4),
        DropdownButtonFormField<int>(
          value:    value,
          items:    items,
          onChanged: onChanged,
          hint: Text(hint,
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
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
          ),
          isExpanded: true,
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  final String    label;
  final DateTime? value;
  final VoidCallback onTap;
  const _DateField(
      {required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: label),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color:        AppColors.systemBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value != null
                        ? DateFormat('dd MMM yyyy').format(value!)
                        : 'Select date',
                    style: AppTypography.subheadline.copyWith(
                        color: value != null
                            ? AppColors.textPrimary
                            : AppColors.textTertiary),
                  ),
                ),
                const Icon(CupertinoIcons.calendar,
                    size: 16, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LogoPicker extends StatelessWidget {
  final Uint8List? logoBytes;
  final String?    existingLogoUrl;
  final VoidCallback onTap;

  const _LogoPicker(
      {this.logoBytes, this.existingLogoUrl, required this.onTap});

  @override
  Widget build(BuildContext context) {
    Widget preview;
    if (logoBytes != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(logoBytes!,
            width: 64, height: 64, fit: BoxFit.cover),
      );
    } else if (existingLogoUrl != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(existingLogoUrl!,
            width: 64, height: 64, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _placeholder()),
      );
    } else {
      preview = _placeholder();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel(label: 'Logo'),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color:        AppColors.systemBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                preview,
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    logoBytes != null ? 'Logo selected' : 'Tap to upload logo',
                    style: AppTypography.subheadline.copyWith(
                        color: logoBytes != null
                            ? AppColors.textPrimary
                            : AppColors.textTertiary),
                  ),
                ),
                const Icon(CupertinoIcons.photo,
                    size: 18, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _placeholder() => Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color:        AppColors.cardBackground,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(CupertinoIcons.building_2_fill,
            size: 28, color: AppColors.textTertiary),
      );
}

class _LoadingField extends StatelessWidget {
  final String label;
  const _LoadingField({required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: label),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color:        AppColors.systemBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              const CupertinoActivityIndicator(radius: 8),
              const SizedBox(width: 8),
              Text('Loading cities…',
                  style: AppTypography.subheadline
                      .copyWith(color: AppColors.textTertiary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final bool         isSaving;
  final VoidCallback onSave;
  final VoidCallback onReset;
  const _ActionButtons(
      {required this.isSaving,
      required this.onSave,
      required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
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
              side: BorderSide(color: AppColors.textTertiary.withOpacity(0.5)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Reset',
                style: AppTypography.subheadline.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500)),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final bool   required;
  const _FieldLabel({required this.label, this.required = false});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(label,
              style: AppTypography.footnote.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500)),
          if (required)
            Text(' *',
                style: AppTypography.footnote
                    .copyWith(color: AppColors.danger)),
        ],
      );
}
