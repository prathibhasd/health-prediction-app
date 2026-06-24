import 'package:flutter/material.dart';
import 'package:dropdown_search/dropdown_search.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/tour_plan_model.dart';

/// Apple-styled searchable pending documents dropdown using dropdown_search v5.0.6.
/// Allows multiple selection of pending documents.
class PendingDocumentsDropdown extends StatelessWidget {
  final List<PendingDocumentModel> items;
  final List<PendingDocumentModel> selectedItems;
  final ValueChanged<List<PendingDocumentModel>> onChanged;
  final String? errorText;
  final bool isLoading;

  const PendingDocumentsDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    required this.selectedItems,
    this.errorText,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownSearch<PendingDocumentModel>.multiSelection(
          items: items,
          filterFn: (d, filter) => d.name.toLowerCase().contains(filter.toLowerCase()),
          selectedItems: selectedItems,
          compareFn: (a, b) => a.id == b.id,
          itemAsString: (d) => d.name,
          onChanged: onChanged,
          dropdownDecoratorProps: DropDownDecoratorProps(
            dropdownSearchDecoration: InputDecoration(
              hintText: isLoading ? 'Loading...' : 'Select documents',
              hintStyle: const TextStyle(
                fontFamily: '.SF Pro Text',
                fontSize: 15,
                color: AppColors.textTertiary,
              ),
              filled: true,
              fillColor: AppColors.systemBackground,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          popupProps: PopupPropsMultiSelection.menu(
            showSearchBox: true,
            menuProps: MenuProps(
              borderRadius: BorderRadius.circular(12),
              elevation: 4,
            ),
            searchFieldProps: const TextFieldProps(
              decoration: InputDecoration(
                hintText: 'Search documents...',
                hintStyle: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  color: AppColors.textTertiary,
                ),
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.textTertiary, size: 18),
                border: InputBorder.none,
              ),
            ),
            itemBuilder: (ctx, item, isSelected) => ListTile(
              dense: true,
              selected: isSelected,
              selectedColor: AppColors.primary,
              title: Text(
                item?.name ?? '',
                style: TextStyle(
                  fontFamily: '.SF Pro Text',
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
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
