import 'dart:typed_data';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/device_helper.dart';
import '../../models/reference_models.dart';
import '../../models/user_model.dart';

class WarehouseFormView extends StatelessWidget {
  // ── Controllers ──────────────────────────────────────────────────────────
  final TextEditingController nameCtrl;
  final TextEditingController licenseNumberCtrl;
  final TextEditingController contactPersonCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController mobileCtrl;
  final TextEditingController gstinCtrl;
  final TextEditingController panIdCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController pincodeCtrl;
  final TextEditingController ffpCompanyCtrl;
  final TextEditingController finalOfferCtrl;
  final TextEditingController paymentTermsCtrl;
  final TextEditingController faxCtrl;
  final TextEditingController bankAccountCtrl;
  final TextEditingController ifscCtrl;
  final TextEditingController customerCareCtrl;
  final TextEditingController billingAddressCtrl;
  final TextEditingController latCtrl;
  final TextEditingController lngCtrl;

  // ── Dropdown data ─────────────────────────────────────────────────────────
  final List<CountryModel> countries;
  final List<StateModel>   states;
  final List<CityModel>    cities;

  // ── Selected values ───────────────────────────────────────────────────────
  final int?      selectedCountryId;
  final int?      selectedStateId;
  final int?      selectedCityId;
  final int       selectedStatus;
  final DateTime? licenseValidity;
  final bool      isPlantWarehouse;

  // ── Flags ─────────────────────────────────────────────────────────────────
  final bool isStatesLoading;
  final bool isCitiesLoading;
  final bool isSaving;
  final bool isEdit;

  // ── Media ─────────────────────────────────────────────────────────────────
  final Uint8List?      logoBytes;
  final String?         existingLogoUrl;
  final List<Uint8List> docBytes;
  final List<String>    existingDocs;

  // ── Callbacks ─────────────────────────────────────────────────────────────
  final ValueChanged<int?>  onCountryChanged;
  final ValueChanged<int?>  onStateChanged;
  final ValueChanged<int?>  onCityChanged;
  final ValueChanged<int>   onStatusChanged;
  final ValueChanged<bool>  onPlantWarehouseChanged;
  final VoidCallback        onPickLicenseValidity;
  final VoidCallback        onPickLogo;
  final VoidCallback        onPickDocuments;
  final ValueChanged<int>   onRemoveDoc;
  final VoidCallback        onViewLocation;
  final VoidCallback        onClearLocation;
  final VoidCallback        onSave;
  final VoidCallback        onReset;

  const WarehouseFormView({
    super.key,
    required this.nameCtrl,
    required this.licenseNumberCtrl,
    required this.contactPersonCtrl,
    required this.emailCtrl,
    required this.mobileCtrl,
    required this.gstinCtrl,
    required this.panIdCtrl,
    required this.addressCtrl,
    required this.pincodeCtrl,
    required this.ffpCompanyCtrl,
    required this.finalOfferCtrl,
    required this.paymentTermsCtrl,
    required this.faxCtrl,
    required this.bankAccountCtrl,
    required this.ifscCtrl,
    required this.customerCareCtrl,
    required this.billingAddressCtrl,
    required this.latCtrl,
    required this.lngCtrl,
    required this.countries,
    required this.states,
    required this.cities,
    required this.selectedCountryId,
    required this.selectedStateId,
    required this.selectedCityId,
    required this.selectedStatus,
    required this.licenseValidity,
    required this.isPlantWarehouse,
    required this.isStatesLoading,
    required this.isCitiesLoading,
    required this.isSaving,
    required this.isEdit,
    required this.logoBytes,
    required this.existingLogoUrl,
    required this.docBytes,
    required this.existingDocs,
    required this.onCountryChanged,
    required this.onStateChanged,
    required this.onCityChanged,
    required this.onStatusChanged,
    required this.onPlantWarehouseChanged,
    required this.onPickLicenseValidity,
    required this.onPickLogo,
    required this.onPickDocuments,
    required this.onRemoveDoc,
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
      child: isWide ? _wide() : _narrow(),
    );
  }

  Widget _wide() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 960),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ..._sections(wide: true),
        const SizedBox(height: 24),
        _ActionButtons(isSaving: isSaving, onSave: onSave, onReset: onReset),
        const SizedBox(height: 40),
      ]),
    ),
  );

  Widget _narrow() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    ..._sections(wide: false),
    const SizedBox(height: 24),
    _ActionButtons(isSaving: isSaving, onSave: onSave, onReset: onReset),
    const SizedBox(height: 40),
  ]);

  List<Widget> _sections({required bool wide}) => [
    // ── 1. Basic Information ────────────────────────────────────────────────
    _Section(label: 'Basic Information', children: wide ? [
      _Row2(_field(nameCtrl, 'Name', required: true), _field(licenseNumberCtrl, 'License Number')),
      _Row2(_datePicker(licenseValidity, 'License Validity', onPickLicenseValidity),
            _field(contactPersonCtrl, 'Contact Person')),
      _Row2(_checkboxField('Plant Warehouse', isPlantWarehouse, onPlantWarehouseChanged),
            _intDropdown('Account Status',
              [const DropdownMenuItem(value: 1, child: Text('Active')), const DropdownMenuItem(value: 0, child: Text('Inactive'))],
              selectedStatus, (v) => onStatusChanged(v ?? 1), 'Select status')),
    ] : [
      _field(nameCtrl, 'Name', required: true), const SizedBox(height: 12),
      _field(licenseNumberCtrl, 'License Number'), const SizedBox(height: 12),
      _datePicker(licenseValidity, 'License Validity', onPickLicenseValidity), const SizedBox(height: 12),
      _field(contactPersonCtrl, 'Contact Person'), const SizedBox(height: 12),
      _checkboxField('Plant Warehouse', isPlantWarehouse, onPlantWarehouseChanged), const SizedBox(height: 12),
      _intDropdown('Account Status',
        [const DropdownMenuItem(value: 1, child: Text('Active')), const DropdownMenuItem(value: 0, child: Text('Inactive'))],
        selectedStatus, (v) => onStatusChanged(v ?? 1), 'Select status'),
    ]),

    // ── 2. Contact ──────────────────────────────────────────────────────────
    _Section(label: 'Contact', children: wide ? [
      _Row2(_field(mobileCtrl, 'Mobile No', keyboard: TextInputType.phone),
            _field(emailCtrl, 'Email', keyboard: TextInputType.emailAddress)),
      _Row2(_field(customerCareCtrl, 'Customer Care No', keyboard: TextInputType.phone),
            _field(faxCtrl, 'Fax Number')),
    ] : [
      _field(mobileCtrl, 'Mobile No', keyboard: TextInputType.phone), const SizedBox(height: 12),
      _field(emailCtrl, 'Email', keyboard: TextInputType.emailAddress), const SizedBox(height: 12),
      _field(customerCareCtrl, 'Customer Care No', keyboard: TextInputType.phone), const SizedBox(height: 12),
      _field(faxCtrl, 'Fax Number'),
    ]),

    // ── 3. Identity ─────────────────────────────────────────────────────────
    _Section(label: 'Identity', children: wide ? [
      _Row2(_field(gstinCtrl, 'GSTIN'), _field(panIdCtrl, 'PAN ID')),
    ] : [
      _field(gstinCtrl, 'GSTIN'), const SizedBox(height: 12),
      _field(panIdCtrl, 'PAN ID'),
    ]),

    // ── 4. Location ─────────────────────────────────────────────────────────
    _Section(label: 'Location', children: wide ? [
      _Row2(
        _intDropdown('Country',
          countries.map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.name))).toList(),
          selectedCountryId, onCountryChanged, 'Select country'),
        isStatesLoading
          ? const _LoadingField(label: 'State')
          : _intDropdown('State',
              states.map((s) => DropdownMenuItem<int>(value: s.id, child: Text(s.stateName))).toList(),
              selectedStateId, onStateChanged, 'Select state'),
      ),
      _Row2(
        isCitiesLoading
          ? const _LoadingField(label: 'City')
          : _intDropdown('City',
              cities.map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.name))).toList(),
              selectedCityId, onCityChanged, 'Select city'),
        _field(pincodeCtrl, 'Pincode', keyboard: TextInputType.number),
      ),
      _Row2(_field(addressCtrl, 'Address', maxLines: 2), _field(billingAddressCtrl, 'Billing Address', maxLines: 2)),
      _Row2(
        _field(latCtrl, 'Latitude', keyboard: const TextInputType.numberWithOptions(decimal: true, signed: true)),
        _field(lngCtrl, 'Longitude', keyboard: const TextInputType.numberWithOptions(decimal: true, signed: true)),
      ),
      _locButtons(onViewLocation, onClearLocation),
    ] : [
      _intDropdown('Country',
        countries.map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.name))).toList(),
        selectedCountryId, onCountryChanged, 'Select country'), const SizedBox(height: 12),
      isStatesLoading
        ? const _LoadingField(label: 'State')
        : _intDropdown('State',
            states.map((s) => DropdownMenuItem<int>(value: s.id, child: Text(s.stateName))).toList(),
            selectedStateId, onStateChanged, 'Select state'), const SizedBox(height: 12),
      isCitiesLoading
        ? const _LoadingField(label: 'City')
        : _intDropdown('City',
            cities.map((c) => DropdownMenuItem<int>(value: c.id, child: Text(c.name))).toList(),
            selectedCityId, onCityChanged, 'Select city'), const SizedBox(height: 12),
      _field(pincodeCtrl, 'Pincode', keyboard: TextInputType.number), const SizedBox(height: 12),
      _field(addressCtrl, 'Address', maxLines: 2), const SizedBox(height: 12),
      _field(billingAddressCtrl, 'Billing Address', maxLines: 2), const SizedBox(height: 12),
      _field(latCtrl, 'Latitude', keyboard: const TextInputType.numberWithOptions(decimal: true, signed: true)), const SizedBox(height: 12),
      _field(lngCtrl, 'Longitude', keyboard: const TextInputType.numberWithOptions(decimal: true, signed: true)), const SizedBox(height: 12),
      _locButtons(onViewLocation, onClearLocation),
    ]),

    // ── 5. Financial ────────────────────────────────────────────────────────
    _Section(label: 'Financial', children: wide ? [
      _Row2(_field(ffpCompanyCtrl, 'FFP Procurement Company'), _field(finalOfferCtrl, 'Final Accepted Offer')),
      _Row2(_field(paymentTermsCtrl, 'Payment Terms'), _field(bankAccountCtrl, 'Bank Account Number', keyboard: TextInputType.number)),
      _Row2(_field(ifscCtrl, 'IFSC Code'), const SizedBox.shrink()),
    ] : [
      _field(ffpCompanyCtrl, 'FFP Procurement Company'), const SizedBox(height: 12),
      _field(finalOfferCtrl, 'Final Accepted Offer'), const SizedBox(height: 12),
      _field(paymentTermsCtrl, 'Payment Terms'), const SizedBox(height: 12),
      _field(bankAccountCtrl, 'Bank Account Number', keyboard: TextInputType.number), const SizedBox(height: 12),
      _field(ifscCtrl, 'IFSC Code'),
    ]),

    // ── 6. Media ────────────────────────────────────────────────────────────
    _Section(label: 'Media', children: [
      _LogoPicker(logoBytes: logoBytes, existingUrl: existingLogoUrl, onTap: onPickLogo),
      const SizedBox(height: 16),
      _DocumentsPicker(
        docBytes: docBytes, existingDocs: existingDocs,
        onPick: onPickDocuments, onRemove: onRemoveDoc,
      ),
    ]),
  ];

  // ── Builder helpers ───────────────────────────────────────────────────────
  Widget _field(TextEditingController ctrl, String label, {
    bool required = false, int maxLines = 1, TextInputType? keyboard,
  }) => _FormField(ctrl: ctrl, label: label, required: required, maxLines: maxLines, keyboardType: keyboard);

  Widget _intDropdown(String label, List<DropdownMenuItem<int>> items, int? value,
      ValueChanged<int?> onChanged, String hint) =>
    _IntDropdown(label: label, items: items, value: value, onChanged: onChanged, hint: hint);

  Widget _datePicker(DateTime? value, String label, VoidCallback onTap) =>
    _DateField(label: label, value: value, onTap: onTap);

  Widget _checkboxField(String label, bool value, ValueChanged<bool> onChanged) =>
    _CheckboxField(label: label, value: value, onChanged: onChanged);

  Widget _locButtons(VoidCallback onView, VoidCallback onClear) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(children: [
      _LocBtn(icon: CupertinoIcons.map, label: 'View Location', color: AppColors.primary, onTap: onView),
      const SizedBox(width: 10),
      _LocBtn(icon: CupertinoIcons.xmark_circle, label: 'Clear Location', color: AppColors.textSecondary, onTap: onClear),
    ]),
  );
}

// ── Reusable widgets ──────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String label;
  final List<Widget> children;
  const _Section({required this.label, required this.children});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const SizedBox(height: 24),
    Text(label.toUpperCase(), style: AppTypography.caption.copyWith(
      color: AppColors.textTertiary, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
    const SizedBox(height: 10),
    Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    ),
  ]);
}

class _Row2 extends StatelessWidget {
  final Widget left; final Widget right;
  const _Row2(this.left, this.right);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: left), const SizedBox(width: 14), Expanded(child: right),
    ]),
  );
}

class _FormField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final bool required;
  final int maxLines;
  final TextInputType? keyboardType;
  const _FormField({required this.ctrl, required this.label,
    this.required = false, this.maxLines = 1, this.keyboardType});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _FieldLabel(label: label, required: required),
    const SizedBox(height: 4),
    TextField(
      controller: ctrl, maxLines: maxLines, keyboardType: keyboardType,
      style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        filled: true, fillColor: AppColors.systemBackground, hintText: label,
        hintStyle: AppTypography.subheadline.copyWith(color: AppColors.textTertiary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    ),
  ]);
}

class _IntDropdown extends StatelessWidget {
  final String label;
  final List<DropdownMenuItem<int>> items;
  final int? value;
  final ValueChanged<int?> onChanged;
  final String hint;
  const _IntDropdown({required this.label, required this.items, required this.value,
    required this.onChanged, required this.hint});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _FieldLabel(label: label),
    const SizedBox(height: 4),
    DropdownButtonFormField<int>(
      value: value, items: items, onChanged: onChanged, isExpanded: true,
      hint: Text(hint, style: AppTypography.subheadline.copyWith(color: AppColors.textTertiary)),
      style: AppTypography.subheadline.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        filled: true, fillColor: AppColors.systemBackground,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    ),
  ]);
}

class _CheckboxField extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _CheckboxField({required this.label, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _FieldLabel(label: label),
    const SizedBox(height: 4),
    GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.systemBackground, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(
            value ? CupertinoIcons.checkmark_square_fill : CupertinoIcons.square,
            size: 20,
            color: value ? AppColors.primary : AppColors.textTertiary,
          ),
          const SizedBox(width: 10),
          Text('Yes, this is a plant warehouse',
            style: AppTypography.subheadline.copyWith(
              color: value ? AppColors.primary : AppColors.textSecondary)),
        ]),
      ),
    ),
  ]);
}

class _DateField extends StatelessWidget {
  final String label; final DateTime? value; final VoidCallback onTap;
  const _DateField({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _FieldLabel(label: label),
    const SizedBox(height: 4),
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.systemBackground, borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Expanded(child: Text(
            value != null ? DateFormat('dd MMM yyyy').format(value!) : 'Select date',
            style: AppTypography.subheadline.copyWith(
              color: value != null ? AppColors.textPrimary : AppColors.textTertiary),
          )),
          const Icon(CupertinoIcons.calendar, size: 16, color: AppColors.primary),
        ]),
      ),
    ),
  ]);
}

class _LoadingField extends StatelessWidget {
  final String label;
  const _LoadingField({required this.label});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _FieldLabel(label: label),
    const SizedBox(height: 4),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.systemBackground, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        const CupertinoActivityIndicator(radius: 8), const SizedBox(width: 8),
        Text('Loading…', style: AppTypography.subheadline.copyWith(color: AppColors.textTertiary)),
      ]),
    ),
  ]);
}

class _LogoPicker extends StatelessWidget {
  final Uint8List? logoBytes; final String? existingUrl; final VoidCallback onTap;
  const _LogoPicker({this.logoBytes, this.existingUrl, required this.onTap});

  @override
  Widget build(BuildContext context) {
    Widget preview;
    if (logoBytes != null) {
      preview = ClipRRect(borderRadius: BorderRadius.circular(10),
        child: Image.memory(logoBytes!, width: 64, height: 64, fit: BoxFit.cover));
    } else if (existingUrl != null) {
      preview = ClipRRect(borderRadius: BorderRadius.circular(10),
        child: Image.network(existingUrl!, width: 64, height: 64, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder()));
    } else {
      preview = _placeholder();
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _FieldLabel(label: 'Logo'),
      const SizedBox(height: 4),
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.systemBackground, borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            preview, const SizedBox(width: 14),
            Expanded(child: Text(
              logoBytes != null ? 'Logo selected' : 'Tap to upload logo',
              style: AppTypography.subheadline.copyWith(
                color: logoBytes != null ? AppColors.textPrimary : AppColors.textTertiary))),
            const Icon(CupertinoIcons.camera, size: 18, color: AppColors.primary),
          ]),
        ),
      ),
    ]);
  }

  Widget _placeholder() => Container(
    width: 64, height: 64,
    decoration: BoxDecoration(
      color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
    child: const Icon(CupertinoIcons.building_2_fill, size: 28, color: AppColors.primary),
  );
}

class _DocumentsPicker extends StatelessWidget {
  final List<Uint8List> docBytes;
  final List<String>    existingDocs;
  final VoidCallback    onPick;
  final ValueChanged<int> onRemove;
  const _DocumentsPicker({required this.docBytes, required this.existingDocs,
    required this.onPick, required this.onRemove});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const _FieldLabel(label: 'Documents'),
    const SizedBox(height: 8),
    if (existingDocs.isNotEmpty) ...[
      Wrap(spacing: 8, runSpacing: 8, children: existingDocs.map((d) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(CupertinoIcons.doc, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(d.split('/').last,
            style: AppTypography.caption.copyWith(color: AppColors.primary)),
        ]),
      )).toList()),
      const SizedBox(height: 8),
    ],
    if (docBytes.isNotEmpty)
      Wrap(spacing: 8, runSpacing: 8, children: List.generate(docBytes.length, (i) =>
        Stack(children: [
          ClipRRect(borderRadius: BorderRadius.circular(8),
            child: Image.memory(docBytes[i], width: 72, height: 72, fit: BoxFit.cover)),
          Positioned(top: 2, right: 2,
            child: GestureDetector(
              onTap: () => onRemove(i),
              child: Container(
                width: 20, height: 20,
                decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle),
                child: const Icon(CupertinoIcons.xmark, size: 11, color: Colors.white),
              ),
            ),
          ),
        ]),
      )),
    const SizedBox(height: 8),
    GestureDetector(
      onTap: onPick,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.systemBackground, borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.primary.withOpacity(0.3), width: 1.5),
        ),
        child: Row(children: [
          const Icon(CupertinoIcons.plus_circle, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Text('Add Documents', style: AppTypography.subheadline.copyWith(
            color: AppColors.primary, fontWeight: FontWeight.w500)),
        ]),
      ),
    ),
  ]);
}

class _LocBtn extends StatelessWidget {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _LocBtn({required this.icon, required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color), const SizedBox(width: 6),
        Text(label, style: AppTypography.caption.copyWith(
          color: color, fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}

class _ActionButtons extends StatelessWidget {
  final bool isSaving; final VoidCallback onSave; final VoidCallback onReset;
  const _ActionButtons({required this.isSaving, required this.onSave, required this.onReset});

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: FilledButton(
      onPressed: isSaving ? null : onSave,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: isSaving
          ? const CupertinoActivityIndicator(color: Colors.white)
          : Text('Submit', style: AppTypography.subheadline.copyWith(
              color: Colors.white, fontWeight: FontWeight.w600)),
    )),
    const SizedBox(width: 12),
    Expanded(child: OutlinedButton(
      onPressed: isSaving ? null : onReset,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14),
        side: BorderSide(color: AppColors.textTertiary.withOpacity(0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text('Reset', style: AppTypography.subheadline.copyWith(
        color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
    )),
  ]);
}

class _FieldLabel extends StatelessWidget {
  final String label; final bool required;
  const _FieldLabel({required this.label, this.required = false});
  @override
  Widget build(BuildContext context) => Row(children: [
    Text(label, style: AppTypography.footnote.copyWith(
      color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
    if (required) Text(' *', style: AppTypography.footnote.copyWith(color: AppColors.danger)),
  ]);
}
