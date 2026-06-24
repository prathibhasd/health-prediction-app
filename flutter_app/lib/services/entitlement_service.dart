// lib/services/entitlement_service.dart
//
// EntitlementService — Fetch and cache travel entitlements from the backend.
//
// Usage:
//   final service = EntitlementService();
//   final ent = await service.getEntitlement(
//     designation: 'Manager',
//     distance: 120,
//     cityType: 'Metro',
//     flags: {...},
//   );

import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/network/api_service.dart';
import '../url_api.dart';

class EntitlementService {
  static final EntitlementService _instance = EntitlementService._internal();
  factory EntitlementService() => _instance;
  EntitlementService._internal();

  /// Fetch entitlement from backend.
  ///
  /// Parameters:
  /// - designation: Job title (e.g., "Manager", "Executive")
  /// - distance: One-way distance in KM
  /// - cityType: "Metro" or "Non-Metro"
  /// - cityName: Optional city name for Metro detection
  /// - flags: Map with is_meeting, is_team_engagement, is_plasma_transport, is_multi_city
  Future<Map<String, dynamic>> getEntitlement({
    required String designation,
    required double distance,
    required String cityType,
    String? cityName,
    Map<String, bool>? flags,
  }) async {
    try {
      final body = {
        'designation': designation,
        'distance': distance,
        'city_type': cityType,
        if (cityName != null) 'city_name': cityName,
        'flags': flags ??
            {
              'is_meeting': false,
              'is_team_engagement': false,
              'is_plasma_transport': false,
              'is_multi_city': false,
            },
      };

      final response = await ApiService.post(
        UrlApi.entitlementCalculate,
        body,
        auth: true,
      );

      if (response['success'] == true && response['data'] != null) {
        return response['data'] as Map<String, dynamic>;
      }

      throw Exception(response['error'] ?? 'Failed to fetch entitlement');
    } catch (e) {
      if (kDebugMode) {
        print('[EntitlementService] Error: $e');
      }
      rethrow;
    }
  }

  /// Fetch list of metro cities from backend (for reference)
  Future<List<String>> getMetroCities() async {
    try {
      final response = await ApiService.get(
        UrlApi.entitlementMetroCities,
      );

      if (response['success'] == true && response['data'] != null) {
        final data = response['data'] as Map<String, dynamic>;
        final cities = data['metro_cities'];
        if (cities is List) {
          return cities.map((c) => c.toString()).toList();
        }
      }

      return [];
    } catch (e) {
      if (kDebugMode) {
        print('[EntitlementService] Get metro cities error: $e');
      }
      return [];
    }
  }
}
