import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/device_helper.dart';
import '../../models/entity_model.dart';
import '../../models/reference_models.dart';
import '../../models/user_model.dart';

/// Pure UI for Add / Edit User form.
/// All state and callbacks come from UserFormPage.
class UserFormView extends StatelessWidget {
  // ── Text controllers ──────────────────────────────────────────────────────
  final TextEditingController nameCtrl;
  final TextEditingController mobileCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController panIdCtrl;
  final TextEditingController aadharIdCtrl;
  final TextEditingController pinCodeCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController latitudeCtrl;
  final TextEditingController longitudeCtrl;
  final TextEditingController usernameCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController confirmPasswordCtrl;

  // ── Dropdown data ─────────────────────────────────────────────────────────
  final List<ParentEntityModel> entities;
  final List<RoleModel>         roles;
  final List<CountryModel>      countries;
  final List<StateModel>        states;
  final List<CityModel>         cities;

  // ── Selected / scalar values ──────────────────────────────────────────────
  final int?      selectedEntityId;
  final int?      selectedRoleId;
  final String?   selectedGender;
  final int       selectedAccountStatus;
  final int?      selectedCountryId;
  final int?      selectedStateId;
  final int?      selectedCityId;
  final DateTime? dateOfBirth;

  // ── Flags ─────────────────────────────────────────────────────────────────
  final bool isStatesLoading;
  final bool isCitiesLoading;
  final bool isSaving;
  final bool isEdit;

  // ── Profile picture ───────────────────────────────────────────────────────
  final Uint8List? profileBytes;
  final String?    existingProfileUrl;

  // ── Callbacks ─────────────────────────────────────────────────────────────
  final ValueChanged<int?>    onEntityChanged;
  final ValueChanged<int?>    onRoleChanged;
  final ValueChanged<String?> onGenderChanged;
  final ValueChanged<int>     onStatusChanged;
  final ValueChanged<int?>    onCountryChanged;
  final ValueChanged<int?>    onStateChanged;
  final ValueChanged<int?>    onCityChanged;
  final VoidCallback          onPickDob;
  final VoidCallback          onPickProfilePic;
  final VoidCallback          onSave;
  final VoidCallback          onReset;

  const UserFormView({
    super.key,
    required this.nameCtrl,
    required this.mobileCtrl,
    required this.emailCtrl,
    required this.panIdCtrl,
    required this.aadharIdCtrl,
    required this.pinCodeCtrl,
    required this.addressCtrl,
    required this.latitudeCtrl,
    required this.longitudeCtrl,
    required this.usernameCtrl,
    required this.passwordCtrl,
    required this.confirmPasswordCtrl,
    required this.entities,
    required this.roles,
    required this.countries,
    required this.states,
    required this.cities,
    required this.selectedEntityId,
    required this.selectedRoleId,
    required this.selectedGender,
    required this.selectedAccountStatus,
    required this.selectedCountryId,
    required this.selectedStateId,
    required this.selectedCityId,
    required this.dateOfBirth,
    required this.isStatesLoading,
    required this.isCitiesLoading,
    required this.isSaving,
    required this.isEdit,
    required this.profileBytes,
    required this.existingProfileUrl,
    required this.onEntityChanged,
    required this.onRoleChanged,
    required this.onGenderChanged,
    required this.onStatusChanged,
    required this.onCountryChanged,
    required this.onStateChanged,
    required this.onCityChanged,
    required this.onPickDob,
    required this.onPickProfilePic,
    required this.onSave,
    required this.onReset,
  });

  static const _genders = ['Male', 'Female', 'Other'];

  @override
  Widget build(BuildContext context) {
    final isWide = DeviceHelper.isWeb(context) || DeviceHelper.isTablet(context);
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
          horizontal: isWide ? 40 : 16, vertical: 20),
      child: isWide ? _wideLayout() : _narrowLayout(),
    );
  }

  // ── Wide layout: 2-column ─────────────────────────────────────────────────
  Widget _wideLayout() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Section(label: 'Personal Information', children: [
              _Row2(
                _TextField(ctrl: nameCtrl, label: 'Name', required: true),
                _ProfilePicker(
                  profileBytes: profileBytes,
                  existingUrl: existingProfileUrl,
                  onTap: onPickProfilePic,
                ),
              ),
              _Row2(
                _IntDropdown(
                  label: 'Entity',
                  items: entities.map((e) =>
                      DropdownMenuItem(value: e.id, child: Text(e.name))).toList(),
                  value: selectedEntityId,
                  onChanged: onEntityChanged,
                  hint: 'Select entity',
                ),
                _IntDropdown(
                  label: 'Role',
                  items: roles.map((r) =>
                      DropdownMenuItem(value: r.id, child: Text(r.name))).toList(),
                  value: selectedRoleId,
                  onChanged: onRoleChanged,
                  hint: 'Select role',
                  required: true,
                ),
              ),
              _Row2(
                _StrDropdown(
                  label: 'Gender',
                  items: _genders.map((g) =>
                      DropdownMenuItem(value: g, child: Text(g))).toList(),
                  value: selectedGender,
                  onChanged: onGenderChanged,
                  hint: 'Select gender',
                ),
                _IntDropdown(
                  label: 'Account Status',
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Active')),
                    DropdownMenuItem(value: 0, child: Text('Inactive')),
                  ],
                  value: selectedAccountStatus,
                  onChanged: (v) => onStatusChanged(v ?? 1),
                  hint: 'Select status',
                ),
              ),
              _Row2(
                _DateField(
                    label: 'Date of Birth',
                    value: dateOfBirth,
                    onTap: onPickDob),
                const SizedBox.shrink(),
              ),
              _Row2(
                _TextField(ctrl: panIdCtrl, label: 'PAN ID', required: true),
                _TextField(ctrl: aadharIdCtrl, label: 'Aadhar ID', required: true),
              ),
            ]),
            _Section(label: 'Location', children: [
              _Row2(
                _IntDropdown(
                  label: 'Country',
                  items: countries.map((c) =>
                      DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                  value: selectedCountryId,
                  onChanged: onCountryChanged,
                  hint: 'Select country',
                ),
                isStatesLoading
                    ? const _LoadingField(label: 'State')
                    : _IntDropdown(
                        label: 'State',
                        items: states.map((s) => DropdownMenuItem(
                            value: s.id, child: Text(s.stateName))).toList(),
                        value: selectedStateId,
                        onChanged: onStateChanged,
                        hint: 'Select state',
                      ),
              ),
              _Row2(
                isCitiesLoading
                    ? const _LoadingField(label: 'City')
                    : _IntDropdown(
                        label: 'City',
                        items: cities.map((c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                        value: selectedCityId,
                        onChanged: onCityChanged,
                        hint: 'Select city',
                      ),
                _TextField(ctrl: pinCodeCtrl, label: 'Pincode', required: true,
                    keyboardType: TextInputType.number),
              ),
              _Row2(
                _TextField(ctrl: addressCtrl, label: 'Address', maxLines: 2),
                const SizedBox.shrink(),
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
                    required: true, keyboardType: TextInputType.emailAddress),
              ),
            ]),
            _Section(label: 'Credentials', children: [
              _Row2(
                _TextField(ctrl: usernameCtrl, label: 'Username', required: true),
                const SizedBox.shrink(),
              ),
              _Row2(
                _PasswordField(ctrl: passwordCtrl, label: 'Password',
                    required: !isEdit),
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

  // ── Narrow layout: single column ──────────────────────────────────────────
  Widget _narrowLayout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Section(label: 'Personal Information', children: [
          _ProfilePicker(
            profileBytes: profileBytes,
            existingUrl: existingProfileUrl,
            onTap: onPickProfilePic,
          ),
          const SizedBox(height: 12),
          _TextField(ctrl: nameCtrl, label: 'Name', required: true),
          const SizedBox(height: 12),
          _IntDropdown(
            label: 'Entity',
            items: entities.map((e) =>
                DropdownMenuItem(value: e.id, child: Text(e.name))).toList(),
            value: selectedEntityId,
            onChanged: onEntityChanged,
            hint: 'Select entity',
          ),
          const SizedBox(height: 12),
          _IntDropdown(
            label: 'Role',
            items: roles.map((r) =>
                DropdownMenuItem(value: r.id, child: Text(r.name))).toList(),
            value: selectedRoleId,
            onChanged: onRoleChanged,
            hint: 'Select role',
            required: true,
          ),
          const SizedBox(height: 12),
          _StrDropdown(
            label: 'Gender',
            items: _genders.map((g) =>
                DropdownMenuItem(value: g, child: Text(g))).toList(),
            value: selectedGender,
            onChanged: onGenderChanged,
            hint: 'Select gender',
          ),
          const SizedBox(height: 12),
          _IntDropdown(
            label: 'Account Status',
            items: const [
              DropdownMenuItem(value: 1, child: Text('Active')),
              DropdownMenuItem(value: 0, child: Text('Inactive')),
            ],
            value: selectedAccountStatus,
            onChanged: (v) => onStatusChanged(v ?? 1),
            hint: 'Select status',
          ),
          const SizedBox(height: 12),
          _DateField(label: 'Date of Birth', value: dateOfBirth, onTap: onPickDob),
          const SizedBox(height: 12),
          _TextField(ctrl: panIdCtrl, label: 'PAN ID', required: true),
          const SizedBox(height: 12),
          _TextField(ctrl: aadharIdCtrl, label: 'Aadhar ID', required: true),
        ]),
        _Section(label: 'Location', children: [
          _IntDropdown(
            label: 'Country',
            items: countries.map((c) =>
                DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
            value: selectedCountryId,
            onChanged: onCountryChanged,
            hint: 'Select country',
          ),
          const SizedBox(height: 12),
          isStatesLoading
              ? const _LoadingField(label: 'State')
              : _IntDropdown(
                  label: 'State',
                  items: states.map((s) => DropdownMenuItem(
                      value: s.id, child: Text(s.stateName))).toList(),
                  value: selectedStateId,
                  onChanged: onStateChanged,
                  hint: 'Select state',
                ),
          const SizedBox(height: 12),
          isCitiesLoading
              ? const _LoadingField(label: 'City')
              : _IntDropdown(
                  label: 'City',
                  items: cities.map((c) =>
                      DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                  value: selectedCityId,
                  onChanged: onCityChanged,
                  hint: 'Select city',
                ),
          const SizedBox(height: 12),
          _TextField(ctrl: pinCodeCtrl, label: 'Pincode', required: true,
              keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          _TextField(ctrl: addressCtrl, label: 'Address', maxLines: 2),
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
              required: true, keyboardType: TextInputType.emailAddress),
        ]),
        _Section(label: 'Credentials', children: [
          _TextField(ctrl: usernameCtrl, label: 'Username', required: true),
          const SizedBox(height: 12),
          _PasswordField(ctrl: passwordCtrl, label: 'Password', required: !isEdit),
          const SizedBox(height: 12),
          _PasswordField(ctrl: confirmPasswordCtrl,
              label: 'Confirm Password', required: !isEdit),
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
  final String                label;
  final bool                  required;
  final int                   maxLines;
  final TextInputType?        keyboardType;

  const _TextField({
    required this.ctrl,
    required this.label,
    this.required    = false,
    this.maxLines    = 1,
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
  final String                label;
  final bool                  required;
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

class _IntDropdown extends StatelessWidget {
  final String                      label;
  final List<DropdownMenuItem<int>>  items;
  final int?                         value;
  final ValueChanged<int?>           onChanged;
  final String                       hint;
  final bool                         required;

  const _IntDropdown({
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
    required this.hint,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: label, required: required),
        const SizedBox(height: 4),
        DropdownButtonFormField<int>(
          value:     value,
          items:     items,
          onChanged: onChanged,
          hint: Text(hint,
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textTertiary)),
          style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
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

class _StrDropdown extends StatelessWidget {
  final String                         label;
  final List<DropdownMenuItem<String>>  items;
  final String?                         value;
  final ValueChanged<String?>           onChanged;
  final String                          hint;

  const _StrDropdown({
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
        DropdownButtonFormField<String>(
          value:     value,
          items:     items,
          onChanged: onChanged,
          hint: Text(hint,
              style: AppTypography.subheadline
                  .copyWith(color: AppColors.textTertiary)),
          style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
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
              color: AppColors.systemBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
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
            ]),
          ),
        ),
      ],
    );
  }
}

class _ProfilePicker extends StatelessWidget {
  final Uint8List? profileBytes;
  final String?    existingUrl;
  final VoidCallback onTap;
  const _ProfilePicker(
      {this.profileBytes, this.existingUrl, required this.onTap});

  @override
  Widget build(BuildContext context) {
    Widget avatar;
    if (profileBytes != null) {
      avatar = CircleAvatar(
          radius: 32,
          backgroundImage: MemoryImage(profileBytes!));
    } else if (existingUrl != null) {
      avatar = CircleAvatar(
          radius: 32,
          backgroundImage: NetworkImage(existingUrl!),
          onBackgroundImageError: (_, __) {});
    } else {
      avatar = CircleAvatar(
        radius: 32,
        backgroundColor: AppColors.primary.withOpacity(0.1),
        child: const Icon(CupertinoIcons.person,
            size: 28, color: AppColors.primary),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _FieldLabel(label: 'Profile Picture'),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.systemBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              avatar,
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  profileBytes != null
                      ? 'Photo selected'
                      : 'Tap to upload photo',
                  style: AppTypography.subheadline.copyWith(
                      color: profileBytes != null
                          ? AppColors.textPrimary
                          : AppColors.textTertiary),
                ),
              ),
              const Icon(CupertinoIcons.camera,
                  size: 18, color: AppColors.primary),
            ]),
          ),
        ),
      ],
    );
  }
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
            color: AppColors.systemBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(children: [
            const CupertinoActivityIndicator(radius: 8),
            const SizedBox(width: 8),
            Text('Loading…',
                style: AppTypography.subheadline
                    .copyWith(color: AppColors.textTertiary)),
          ]),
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
      {required this.isSaving, required this.onSave, required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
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
}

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
              style:
                  AppTypography.footnote.copyWith(color: AppColors.danger)),
      ]);
}
