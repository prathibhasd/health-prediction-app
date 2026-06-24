// Phase 9 — Profile & Polish
import 'package:flutter/cupertino.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// Shared edit form used across mobile / tablet / web edit modes.
/// Renders labelled CupertinoTextFields + pickers for DOB, timezone, language.
class ProfileEditForm extends StatelessWidget {
  final TextEditingController displayNameCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController bioCtrl;
  final TextEditingController cityCtrl;
  final TextEditingController countryCtrl;
  final TextEditingController instagramCtrl;
  final TextEditingController facebookCtrl;
  final TextEditingController twitterCtrl;
  final TextEditingController linkedinCtrl;
  final DateTime? dobEdit;
  final String?   timezoneEdit;
  final String?   languageEdit;
  final ValueChanged<DateTime?> onDobChanged;
  final ValueChanged<String?>   onTimezoneChanged;
  final ValueChanged<String?>   onLanguageChanged;

  const ProfileEditForm({
    super.key,
    required this.displayNameCtrl,
    required this.phoneCtrl,
    required this.bioCtrl,
    required this.cityCtrl,
    required this.countryCtrl,
    required this.instagramCtrl,
    required this.facebookCtrl,
    required this.twitterCtrl,
    required this.linkedinCtrl,
    required this.dobEdit,
    required this.timezoneEdit,
    required this.languageEdit,
    required this.onDobChanged,
    required this.onTimezoneChanged,
    required this.onLanguageChanged,
  });

  static const _timezones = [
    'Asia/Kolkata', 'Asia/Dubai', 'Asia/Singapore', 'Asia/Tokyo',
    'Europe/London', 'Europe/Paris', 'America/New_York', 'America/Chicago',
    'America/Los_Angeles', 'Pacific/Auckland',
  ];

  static const _languages = ['en', 'hi', 'mr', 'ta', 'te', 'kn', 'gu'];
  static const _languageLabels = {
    'en': 'English', 'hi': 'हिन्दी', 'mr': 'मराठी',
    'ta': 'தமிழ்',  'te': 'తెలుగు', 'kn': 'ಕನ್ನಡ',
    'gu': 'ગુજરાતી',
  };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Personal Info'),
        _card([
          _fieldRow('Full Name',    displayNameCtrl, 'Your display name'),
          _fieldRow('Phone',        phoneCtrl,       '+91 98765 43210',
              keyboardType: TextInputType.phone),
          _fieldRow('Bio',          bioCtrl,         'A short bio…',
              maxLines: 3),
        ]),
        const SizedBox(height: 16),
        _sectionLabel('Location'),
        _card([
          _fieldRow('City',    cityCtrl,    'Mumbai'),
          _fieldRow('Country', countryCtrl, 'India'),
        ]),
        const SizedBox(height: 16),
        _sectionLabel('Personal'),
        _card([
          _dobRow(context),
          _pickerRow(
            context,
            label:       'Language',
            value:       _languageLabels[languageEdit] ?? languageEdit ?? 'English',
            options:     _languages,
            optionLabels: _languages.map((l) => _languageLabels[l] ?? l).toList(),
            onChanged:   onLanguageChanged,
          ),
          _pickerRow(
            context,
            label:    'Timezone',
            value:    timezoneEdit ?? 'Asia/Kolkata',
            options:  _timezones,
            onChanged: onTimezoneChanged,
          ),
        ]),
        const SizedBox(height: 16),
        _sectionLabel('Social Links'),
        _card([
          _fieldRow('Instagram', instagramCtrl, '@username'),
          _fieldRow('Facebook',  facebookCtrl,  '@username'),
          _fieldRow('Twitter',   twitterCtrl,   '@username'),
          _fieldRow('LinkedIn',  linkedinCtrl,  'profile URL'),
        ]),
      ],
    );
  }

  Widget _sectionLabel(String label) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
    child: Text(
      label.toUpperCase(),
      style: AppTypography.caption.copyWith(
        color:         AppColors.textTertiary,
        fontWeight:    FontWeight.w600,
        fontSize:      11,
        letterSpacing: 0.5,
      ),
    ),
  );

  Widget _card(List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color:        AppColors.cardBackground,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [
        BoxShadow(color: Color(0x08000000), blurRadius: 6, offset: Offset(0,1)),
      ],
    ),
    child: Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          rows[i],
          if (i < rows.length - 1)
            Padding(
              padding: const EdgeInsets.only(left: 100),
              child: Container(height: 0.5, color: AppColors.separator),
            ),
        ],
      ],
    ),
  );

  Widget _fieldRow(
    String label,
    TextEditingController ctrl,
    String placeholder, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          crossAxisAlignment: maxLines > 1
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 86,
              child: Text(label,
                  style: AppTypography.subheadline.copyWith(
                    color:    AppColors.textSecondary,
                    fontSize: 14,
                  )),
            ),
            Expanded(
              child: CupertinoTextField(
                controller:   ctrl,
                placeholder:  placeholder,
                keyboardType: keyboardType,
                maxLines:     maxLines,
                minLines:     1,
                padding:      const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color:        AppColors.systemBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.separator),
                ),
                style: AppTypography.subheadline.copyWith(
                  color:    AppColors.textPrimary,
                  fontSize: 14,
                ),
                placeholderStyle: AppTypography.subheadline.copyWith(
                  color:    AppColors.textTertiary,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _dobRow(BuildContext context) => GestureDetector(
    onTap: () => _pickDob(context),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            child: Text('Date of Birth',
                style: AppTypography.subheadline.copyWith(
                  color:    AppColors.textSecondary,
                  fontSize: 14,
                )),
          ),
          Expanded(
            child: Text(
              dobEdit != null
                  ? DateFormat('d MMM yyyy').format(dobEdit!)
                  : 'Select date',
              style: AppTypography.subheadline.copyWith(
                color:    dobEdit != null
                    ? AppColors.textPrimary
                    : AppColors.textTertiary,
                fontSize: 14,
              ),
            ),
          ),
          const Icon(CupertinoIcons.chevron_right,
              size: 13, color: AppColors.textTertiary),
        ],
      ),
    ),
  );

  Future<void> _pickDob(BuildContext context) async {
    DateTime picked = dobEdit ?? DateTime(1990);
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 280,
        color:  AppColors.cardBackground,
        child: Column(
          children: [
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding:  EdgeInsets.zero,
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel',
                        style: AppTypography.body
                            .copyWith(color: AppColors.danger)),
                  ),
                  CupertinoButton(
                    padding:  EdgeInsets.zero,
                    onPressed: () {
                      onDobChanged(picked);
                      Navigator.of(context).pop();
                    },
                    child: Text('Done',
                        style: AppTypography.body.copyWith(
                          color:      AppColors.primary,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoDatePicker(
                mode:         CupertinoDatePickerMode.date,
                initialDateTime: picked,
                maximumDate:  DateTime.now(),
                minimumYear:  1940,
                onDateTimeChanged: (d) => picked = d,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pickerRow(
    BuildContext context, {
    required String        label,
    required String        value,
    required List<String>  options,
    List<String>?          optionLabels,
    required ValueChanged<String?> onChanged,
  }) =>
      GestureDetector(
        onTap: () => _showPicker(context,
            title:        label,
            options:      options,
            optionLabels: optionLabels,
            current:      value,
            onChanged:    onChanged),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              SizedBox(
                width: 86,
                child: Text(label,
                    style: AppTypography.subheadline.copyWith(
                      color:    AppColors.textSecondary,
                      fontSize: 14,
                    )),
              ),
              Expanded(
                child: Text(value,
                    style: AppTypography.subheadline.copyWith(
                      color:    AppColors.textPrimary,
                      fontSize: 14,
                    )),
              ),
              const Icon(CupertinoIcons.chevron_right,
                  size: 13, color: AppColors.textTertiary),
            ],
          ),
        ),
      );

  Future<void> _showPicker(
    BuildContext context, {
    required String        title,
    required List<String>  options,
    List<String>?          optionLabels,
    required String        current,
    required ValueChanged<String?> onChanged,
  }) async {
    int idx = options.indexOf(current);
    if (idx < 0) idx = 0;
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (_) => Container(
        height: 280,
        color:  AppColors.cardBackground,
        child: Column(
          children: [
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding:  EdgeInsets.zero,
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel',
                        style: AppTypography.body
                            .copyWith(color: AppColors.danger)),
                  ),
                  CupertinoButton(
                    padding:  EdgeInsets.zero,
                    onPressed: () {
                      onChanged(options[idx]);
                      Navigator.of(context).pop();
                    },
                    child: Text('Done',
                        style: AppTypography.body.copyWith(
                          color:      AppColors.primary,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CupertinoPicker(
                scrollController:
                    FixedExtentScrollController(initialItem: idx),
                itemExtent: 36,
                onSelectedItemChanged: (i) => idx = i,
                children: [
                  for (int i = 0; i < options.length; i++)
                    Center(
                      child: Text(
                        optionLabels?[i] ?? options[i],
                        style: AppTypography.body.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
