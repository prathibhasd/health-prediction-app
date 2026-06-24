// lib/widgets/entitlement_form_integration_example.dart
//
// Example: How to integrate EntitlementCard into a travel request form.
//
// This demonstrates a complete integration pattern:
// 1. User inputs: designation, distance, city
// 2. Form triggers API call to fetch entitlements
// 3. EntitlementCard renders the results
// 4. Rules help user understand requirements
//
// To use this pattern:
// - Include distance, designation, and city pickers in your form
// - Call fetchEntitlement() when any of these values change
// - Display EntitlementCard with the fetched data

import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../services/entitlement_service.dart';
import './apple_card.dart';
import './entitlement_card.dart';

/// Example state for entitlement form integration
class EntitlementFormExample extends StatefulWidget {
  final String? initialDesignation;
  final double? initialDistance;
  final String? initialCity;
  final bool isMetro;

  const EntitlementFormExample({
    super.key,
    this.initialDesignation,
    this.initialDistance,
    this.initialCity,
    this.isMetro = false,
  });

  @override
  State<EntitlementFormExample> createState() =>
      _EntitlementFormExampleState();
}

class _EntitlementFormExampleState extends State<EntitlementFormExample> {
  final _entitlementService = EntitlementService();

  // Form fields
  String? _selectedDesignation;
  String? _selectedCity;
  double? _distance;

  // Entitlement data
  Map<String, dynamic>? _entitlementData;
  bool _isLoadingEntitlement = false;
  String? _entitlementError;

  // Available options (in real app, fetch from API or database)
  final List<String> _designations = [
    'Executive',
    'Assistant Manager',
    'Deputy Manager',
    'Manager',
    'Regional Manager',
  ];

  final List<String> _cities = [
    'Bangalore',
    'Mumbai',
    'Delhi NCR',
    'Chennai',
    'Hyderabad',
    'Kolkata',
    'Pune',
    'Ahmedabad',
    'Jaipur',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDesignation = widget.initialDesignation;
    _selectedCity = widget.initialCity;
    _distance = widget.initialDistance;

    // Fetch initial entitlements if data provided
    if (_selectedDesignation != null &&
        _distance != null &&
        _selectedCity != null) {
      _fetchEntitlement();
    }
  }

  /// Fetch entitlements from backend
  Future<void> _fetchEntitlement() async {
    if (_selectedDesignation == null ||
        _distance == null ||
        _selectedCity == null) {
      setState(() {
        _entitlementData = null;
        _entitlementError = null;
      });
      return;
    }

    setState(() {
      _isLoadingEntitlement = true;
      _entitlementError = null;
    });

    try {
      final data = await _entitlementService.getEntitlement(
        designation: _selectedDesignation!,
        distance: _distance!,
        cityType: _isMetroCity(_selectedCity) ? 'Metro' : 'Non-Metro',
        cityName: _selectedCity,
        flags: {
          'is_meeting': false,
          'is_team_engagement': false,
          'is_plasma_transport': false,
          'is_multi_city': false,
        },
      );

      setState(() {
        _entitlementData = data;
        _isLoadingEntitlement = false;
      });
    } catch (e) {
      setState(() {
        _entitlementError = e.toString();
        _isLoadingEntitlement = false;
      });
    }
  }

  /// Check if city is metro
  bool _isMetroCity(String? city) {
    const metros = [
      'Bangalore',
      'Mumbai',
      'Delhi NCR',
      'Chennai',
      'Hyderabad',
      'Kolkata',
    ];
    return city != null && metros.contains(city);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Form Title
            Text(
              'Travel Request',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 24),

            // Designation Dropdown
            AppleCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Designation',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedDesignation,
                    hint: const Text('Select designation'),
                    onChanged: (value) {
                      if (value != null && _selectedDesignation != value) {
                        setState(() => _selectedDesignation = value);
                        _fetchEntitlement();
                      }
                    },
                    items: _designations.map((des) {
                      return DropdownMenuItem(
                        value: des,
                        child: Text(des),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // City Dropdown
            AppleCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'City',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedCity,
                    hint: const Text('Select city'),
                    onChanged: (value) {
                      if (value != null && _selectedCity != value) {
                        setState(() => _selectedCity = value);
                        _fetchEntitlement();
                      }
                    },
                    items: _cities.map((city) {
                      return DropdownMenuItem(
                        value: city,
                        child: Text(city),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isMetroCity(_selectedCity) ? 'Metro city' : 'Non-metro city',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Distance Input
            AppleCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'One-Way Distance (km)',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) {
                      final distance = double.tryParse(value);
                      if (distance != null && _distance != distance) {
                        setState(() => _distance = distance);
                        _fetchEntitlement();
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Enter distance',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Entitlement Display
            Text(
              'Entitlements',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),

            // Entitlement Card
            EntitlementCard(
              zone: _entitlementData?['zone']?.toString(),
              dailyAllowance:
                  (_entitlementData?['daily_allowance'] as num?)?.toDouble(),
              fuelRate:
                  (_entitlementData?['fuel_rate'] as num?)?.toDouble(),
              lodgingLimitMetro:
                  (_entitlementData?['lodging_limit'] as num?)?.toDouble(),
              lodgingLimitNonMetro:
                  (_entitlementData?['lodging_limit'] as num?)?.toDouble(),
              boardingLimit:
                  (_entitlementData?['boarding_limit'] as num?)?.toDouble(),
              flatRate:
                  (_entitlementData?['flat_rate'] as num?)?.toDouble(),
              rules: (_entitlementData?['rules'] as List<dynamic>?)
                  ?.map((r) => r.toString())
                  .toList(),
              isLoading: _isLoadingEntitlement,
              errorMessage: _entitlementError,
              isMetro: _isMetroCity(_selectedCity),
              distance: _distance != null
                  ? '${_distance?.toStringAsFixed(0)} km from home base'
                  : null,
            ),

            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _entitlementData != null && !_isLoadingEntitlement
                    ? () {
                      // Handle form submission
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Travel request submitted!'),
                        ),
                      );
                    }
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.textTertiary,
                ),
                child: Text(
                  'Submit Travel Request',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
