import 'package:flutter/material.dart';
import 'package:dropdown_search/dropdown_search.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/tour_plan_model.dart';

/// Apple-styled searchable blood bank dropdown using dropdown_search v5.0.6.
class BloodBankDropdown extends StatelessWidget {
  final List<BloodBankModel> items;
  final BloodBankModel? selectedItem;
  final ValueChanged<BloodBankModel?> onChanged;
  final String? errorText;
  final bool isLoading;

  const BloodBankDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.selectedItem,
    this.errorText,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownSearch<BloodBankModel>(
          // v5.0.6: items is List<T>, filtering handled via filterFn
          items: items,
          filterFn: (b, filter) =>
              b.name.toLowerCase().contains(filter.toLowerCase()) ||
              b.city.toLowerCase().contains(filter.toLowerCase()),
          selectedItem: selectedItem,
          compareFn: (a, b) => a.id == b.id,
          itemAsString: (b) => b.name,
          onChanged: onChanged,
          // v5.0.6: correct parameter name is dropdownDecoratorProps
          dropdownDecoratorProps: DropDownDecoratorProps(
            dropdownSearchDecoration: InputDecoration(
              hintText: isLoading ? 'Loading...' : 'Select blood bank',
              hintStyle: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 15,
                color: AppColors.textTertiary,
              ),
              filled: true,
              fillColor: AppColors.systemBackground,
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                    color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          popupProps: PopupProps.menu(
            showSearchBox: true,
            menuProps: MenuProps(
              borderRadius: BorderRadius.circular(12),
              elevation: 4,
            ),
            searchFieldProps: const TextFieldProps(
              decoration: InputDecoration(
                hintText: 'Search by name or city...',
                hintStyle: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  color: AppColors.textTertiary,
                ),
                prefixIcon: Icon(Icons.search_rounded,
                    color: AppColors.textTertiary, size: 18),
                border: InputBorder.none,
              ),
            ),
            // v5.0.6: itemBuilder has 3 params (no isDisabled)
            itemBuilder: (ctx, item, isSelected) => ListTile(
              dense: true,
              selected: isSelected,
              selectedColor: AppColors.primary,
              title: Text(
                item.name,
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
              ),
              subtitle: Text(
                item.city,
                style: const TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(
              fontFamily: '.SF Pro Text',
              fontSize: 12,
              color: AppColors.danger,
            ),
          ),
        ],
      ],
    );
  }
}
