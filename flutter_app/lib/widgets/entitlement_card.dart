// lib/widgets/entitlement_card.dart
//
// EntitlementCard — Display travel entitlements in a formatted card.
//
// Shows:
// - Travel zone badge (HQ, EX_HQ, OUTSTATION, etc.)
// - Daily allowance
// - Fuel rate (if applicable)
// - Lodging limit (if applicable)
// - Boarding/Conveyance
// - Flat rate option
// - Rules (bullet list)

import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import './apple_card.dart';

class EntitlementCard extends StatelessWidget {
  final String? zone;
  final double? dailyAllowance;
  final double? fuelRate;
  final double? lodgingLimitMetro;
  final double? lodgingLimitNonMetro;
  final double? boardingLimit;
  final double? flatRate;
  final List<String>? rules;
  final bool isLoading;
  final String? errorMessage;
  final bool isMetro;
  final String? distance;

  const EntitlementCard({
    super.key,
    this.zone,
    this.dailyAllowance,
    this.fuelRate,
    this.lodgingLimitMetro,
    this.lodgingLimitNonMetro,
    this.boardingLimit,
    this.flatRate,
    this.rules,
    this.isLoading = false,
    this.errorMessage,
    this.isMetro = false,
    this.distance,
  });

  /// Format rupees with comma separator
  String _formatRupees(double? amount) {
    if (amount == null) return 'N/A';
    return '₹${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        )}';
  }

  /// Get zone badge color
  Color _getZoneBgColor() {
    switch (zone?.toUpperCase()) {
      case 'HQ':
        return const Color(0xFFE8F5E9); // light green
      case 'EX_HQ':
        return const Color(0xFFFFF3E0); // light orange
      case 'OUTSTATION':
        return const Color(0xFFF3E5F5); // light purple
      case 'MEETING':
        return const Color(0xFFE3F2FD); // light blue
      case 'TEAM_ENGAGEMENT':
        return const Color(0xFFFCE4EC); // light pink
      case 'PLASMA_TRANSPORT':
        return const Color(0xFFE0F2F1); // light teal
      case 'MULTI_CITY':
        return const Color(0xFFEDE7F6); // light indigo
      default:
        return AppColors.tableHeader;
    }
  }

  Color _getZoneTextColor() {
    switch (zone?.toUpperCase()) {
      case 'HQ':
        return const Color(0xFF1B5E20); // dark green
      case 'EX_HQ':
        return const Color(0xFFE65100); // dark orange
      case 'OUTSTATION':
        return const Color(0xFF6A1B9A); // dark purple
      case 'MEETING':
        return const Color(0xFF0D47A1); // dark blue
      case 'TEAM_ENGAGEMENT':
        return const Color(0xFFC2185B); // dark pink
      case 'PLASMA_TRANSPORT':
        return const Color(0xFF00695C); // dark teal
      case 'MULTI_CITY':
        return const Color(0xFF3F51B5); // dark indigo
      default:
        return AppColors.textPrimary;
    }
  }

  /// Get zone label
  String _getZoneLabel() {
    switch (zone?.toUpperCase()) {
      case 'HQ':
        return 'HQ ALLOWANCE';
      case 'EX_HQ':
        return 'EX HQ ALLOWANCE';
      case 'OUTSTATION':
        return 'OUTSTATION';
      case 'MEETING':
        return 'MEETING TRAVEL';
      case 'TEAM_ENGAGEMENT':
        return 'TEAM ENGAGEMENT';
      case 'PLASMA_TRANSPORT':
        return 'PLASMA TRANSPORT';
      case 'MULTI_CITY':
        return 'MULTI-CITY TRAVEL';
      default:
        return 'TRAVEL ENTITLEMENT';
    }
  }

  /// Get zone icon
  IconData _getZoneIcon() {
    switch (zone?.toUpperCase()) {
      case 'HQ':
        return Icons.location_city;
      case 'EX_HQ':
        return Icons.directions_car;
      case 'OUTSTATION':
        return Icons.flight_takeoff;
      case 'MEETING':
        return Icons.meeting_room;
      case 'TEAM_ENGAGEMENT':
        return Icons.people;
      case 'PLASMA_TRANSPORT':
        return Icons.local_shipping;
      case 'MULTI_CITY':
        return Icons.route;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Error state
    if (errorMessage != null && errorMessage!.isNotEmpty) {
      return AppleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline,
                    color: AppColors.danger, size: 20),
                const SizedBox(width: 12),
                Text(
                  'Unable to load entitlements',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ?? 'An error occurred',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    // Loading state
    if (isLoading) {
      return AppleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(
              height: 120,
              child: Center(
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Empty state (no zone)
    if (zone == null || zone!.isEmpty) {
      return AppleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline,
                    color: AppColors.textTertiary, size: 20),
                const SizedBox(width: 12),
                Text(
                  'No entitlements to display',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Select distance, designation, and city to view entitlements',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      );
    }

    // Entitlement card
    final lodgingLimit = isMetro ? lodgingLimitMetro : lodgingLimitNonMetro;

    return AppleCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Zone badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getZoneBgColor(),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getZoneIcon(),
                  color: _getZoneTextColor(),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  _getZoneLabel(),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: _getZoneTextColor(),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Distance label
          if (distance != null && distance!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                distance!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ),

          // Daily Allowance Row
          if (dailyAllowance != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daily Allowance',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    _formatRupees(dailyAllowance),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          // Fuel Rate Row
          if (fuelRate != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Fuel Rate',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '₹${fuelRate?.toStringAsFixed(0)}/km',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          // Lodging Limit Row
          if (lodgingLimit != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Lodging Limit${isMetro ? ' (Metro)' : ' (Non-Metro)'}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    _formatRupees(lodgingLimit),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          // Boarding & Conveyance Row
          if (boardingLimit != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Boarding & Conveyance',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    _formatRupees(boardingLimit),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          // Flat Rate Option Row
          if (flatRate != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Flat Rate Option',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    _formatRupees(flatRate),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

          // Rules Section
          if (rules != null && rules!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rules & Guidelines',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...rules!.map((rule) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '•',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              rule,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
