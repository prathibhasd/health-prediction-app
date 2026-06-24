import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Web/desktop → localhost, Android emulator → 10.0.2.2, physical device → local IP
  static const String _webBaseUrl = 'http://localhost:3000/api';
  static const String _defaultAndroidBaseUrl = 'http://10.244.33.67:3000/api';
  static const String _prodBaseUrl = 'https://api.plasmagen.in/api';

  static const bool _isProduction = false;
  static String? _cachedCustomBaseUrl; // Cache the custom URL after init

  /// Initialize API Service - call this from main.dart
  static Future<void> init() async {
    _cachedCustomBaseUrl = await getCustomBaseUrl();
  }

  static Future<String?> getCustomBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_base_url_override');
  }

  static Future<void> setCustomBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    if (url.isEmpty) {
      await prefs.remove('api_base_url_override');
      _cachedCustomBaseUrl = null;
    } else {
      await prefs.setString('api_base_url_override', url);
      _cachedCustomBaseUrl = url;
    }
  }

  static String get baseUrl {
    // If a custom URL was set, use it
    if (_cachedCustomBaseUrl != null && _cachedCustomBaseUrl!.isNotEmpty) {
      return _cachedCustomBaseUrl!;
    }

    if (_isProduction) return _prodBaseUrl;
    if (kIsWeb) return _webBaseUrl;
    // For Android: will be overridden by custom URL if set
    return _defaultAndroidBaseUrl;
  }

  static Future<String> getEffectiveBaseUrl() async {
    final custom = await getCustomBaseUrl();
    if (custom != null && custom.isNotEmpty) {
      return custom;
    }
    return baseUrl;
  }

  /// Converts a relative path (e.g., /uploads/...) to a full URL
  static String fullUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    // Remove the /api suffix from baseUrl to get the server root
    final base = baseUrl.replaceAll('/api', '');
    return '$base$path';
  }

  // ── Token ──────────────────────────────────────────────────────
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('pg_token');
  }

  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pg_token', token);
  }

  static Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pg_token');
    await prefs.remove('pg_user');
  }

  // ── Headers ────────────────────────────────────────────────────
  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ── Response Parser Helper ──────────────────────────────────────
  /// Parses HTTP response and validates status code.
  /// Returns a map with 'success' field set based on HTTP status code.
  static Map<String, dynamic> _parseResponse(http.Response response) {
    try {
      // Only treat 2xx status codes as success
      final isSuccess = response.statusCode >= 200 && response.statusCode < 300;

      // Try to parse JSON response
      final data = jsonDecode(response.body) as Map<String, dynamic>? ?? {};

      // If backend already set 'success' field, respect it
      if (data.containsKey('success')) {
        return data;
      }

      // Otherwise, set 'success' based on HTTP status code
      data['success'] = isSuccess;
      if (!isSuccess && !data.containsKey('error')) {
        // If there's an error status but no error message, create one
        data['error'] = 'Server error (HTTP ${response.statusCode})';
      }

      return data;
    } catch (e) {
      // If JSON parsing fails, return error
      return {
        'success': false,
        'error': 'Failed to parse server response: ${e.toString()}',
        'rawStatus': response.statusCode,
      };
    }
  }

  // ── POST ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool auth = false,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(auth: auth),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      // Always include status code for debugging
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── PUT ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    try {
      final response = await http
          .put(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(auth: auth),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      // Always include status code for debugging
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── DELETE ─────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl$endpoint'), headers: await _headers())
          .timeout(const Duration(seconds: 30));

      // Always include status code for debugging
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── PATCH ──────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> patch(
    String endpoint,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    try {
      final response = await http
          .patch(
            Uri.parse('$baseUrl$endpoint'),
            headers: await _headers(auth: auth),
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 30));

      // Always include status code for debugging
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── GET ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool auth = true,
  }) async {
    try {
      var uri = Uri.parse('$baseUrl$endpoint');
      if (queryParams != null) uri = uri.replace(queryParameters: queryParams);
      final response = await http.get(uri, headers: await _headers(auth: auth)).timeout(const Duration(seconds: 30));

      // Always include status code for debugging
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── POST multipart (for form-data with optional file) ─────────
  static Future<Map<String, dynamic>> postMultipart(
    String endpoint,
    Map<String, String> fields, {
    Uint8List? fileBytes,
    String? fileName,
    String fileField = 'logo',
  }) async {
    try {
      final token = await getToken();
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$endpoint'));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.fields.addAll(fields);
      if (fileBytes != null && fileName != null) {
        request.files.add(http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: fileName,
        ));
      }
      final streamed = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── PUT multipart ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> putMultipart(
    String endpoint,
    Map<String, String> fields, {
    Uint8List? fileBytes,
    String? fileName,
    String fileField = 'logo',
  }) async {
    try {
      final token = await getToken();
      final request = http.MultipartRequest('PUT', Uri.parse('$baseUrl$endpoint'));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.fields.addAll(fields);
      if (fileBytes != null && fileName != null) {
        request.files.add(http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: fileName,
        ));
      }
      final streamed = await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── POST multipart with logo + multiple documents ──────────────
  static Future<Map<String, dynamic>> postMultipartFull(
    String endpoint,
    Map<String, String> fields, {
    Uint8List? logoBytes,
    String? logoFileName,
    List<MapEntry<String, Uint8List>> documents = const [],
  }) async {
    try {
      final token = await getToken();
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$endpoint'));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.fields.addAll(fields);
      if (logoBytes != null && logoFileName != null) {
        request.files.add(http.MultipartFile.fromBytes('logo', logoBytes, filename: logoFileName));
      }
      for (final doc in documents) {
        request.files.add(http.MultipartFile.fromBytes('documents', doc.value, filename: doc.key));
      }
      final streamed = await request.send().timeout(const Duration(seconds: 120));
      final response = await http.Response.fromStream(streamed);
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── PUT multipart with logo + multiple documents ───────────────
  static Future<Map<String, dynamic>> putMultipartFull(
    String endpoint,
    Map<String, String> fields, {
    Uint8List? logoBytes,
    String? logoFileName,
    List<MapEntry<String, Uint8List>> documents = const [],
  }) async {
    try {
      final token = await getToken();
      final request = http.MultipartRequest('PUT', Uri.parse('$baseUrl$endpoint'));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.fields.addAll(fields);
      if (logoBytes != null && logoFileName != null) {
        request.files.add(http.MultipartFile.fromBytes('logo', logoBytes, filename: logoFileName));
      }
      for (final doc in documents) {
        request.files.add(http.MultipartFile.fromBytes('documents', doc.value, filename: doc.key));
      }
      final streamed = await request.send().timeout(const Duration(seconds: 120));
      final response = await http.Response.fromStream(streamed);
      final result = _parseResponse(response);
      result['statusCode'] = response.statusCode;
      return result;
    } catch (e) {
      return {'success': false, 'error': e.toString(), 'statusCode': -1};
    }
  }

  // ── Convenience: States & Cities ──────────────────────────────
  static Future<Map<String, dynamic>> getStates() => get('/states');

  static Future<Map<String, dynamic>> getCitiesForState(int stateId) => get('/states/$stateId/cities');

  static Future<Map<String, dynamic>> getAllCities() => get('/states/cities/all');

  // ── Convenience: Warehouses ────────────────────────────────────
  static Future<Map<String, dynamic>> getWarehouses({String? status}) =>
      get('/warehouses', queryParams: status != null ? {'status': status} : null);

  // ── Convenience: Transport Partners ────────────────────────────
  static Future<Map<String, dynamic>> getTransportPartners({bool? activeOnly}) =>
      get('/transport-partners', queryParams: activeOnly == true ? {'active': 'true'} : null);

  // ── Convenience: Core Sourcing Blood Banks ─────────────────────
  static Future<Map<String, dynamic>> getCoreSourcingBloodBanks({
    int? cityId,
    bool? activeOnly,
  }) {
    final params = <String, String>{};
    if (cityId != null) params['cityId'] = cityId.toString();
    if (activeOnly == true) params['active'] = 'true';
    return get('/core-sourcing-blood-banks', queryParams: params.isEmpty ? null : params);
  }

  // ── Convenience: Pending Documents ────────────────────────────
  static Future<Map<String, dynamic>> getPendingDocuments({String? status}) =>
      get('/pending-documents', queryParams: status != null ? {'status': status} : null);

  // ── Convenience: Tour Plan sub-routes ─────────────────────────
  static Future<Map<String, dynamic>> getTourPlan(int tourPlanId) => get('/tour-plans/$tourPlanId');

  static Future<Map<String, dynamic>> getTourPlanTransport(int tourPlanId) => get('/tour-plans/$tourPlanId/transport');

  static Future<Map<String, dynamic>> upsertTourPlanTransport(
    int tourPlanId,
    Map<String, dynamic> body,
  ) =>
      put('/tour-plans/$tourPlanId/transport', body);

  static Future<Map<String, dynamic>> getTourPlanVisits(int tourPlanId) => get('/tour-plans/$tourPlanId/visits');

  static Future<Map<String, dynamic>> addTourPlanVisit(
    int tourPlanId,
    Map<String, dynamic> body,
  ) =>
      post('/tour-plans/$tourPlanId/visits', body);

  static Future<Map<String, dynamic>> deleteTourPlanVisit(
    int tourPlanId,
    int visitId,
  ) =>
      delete('/tour-plans/$tourPlanId/visits/$visitId');

  static Future<Map<String, dynamic>> getTourPlanPendingDocs(int tourPlanId) =>
      get('/tour-plans/$tourPlanId/pending-docs');

  static Future<Map<String, dynamic>> setTourPlanPendingDocs(
    int tourPlanId,
    List<int> documentIds,
  ) =>
      post('/tour-plans/$tourPlanId/pending-docs', {'pendingDocumentIds': documentIds});

  // ── Convenience: TP Expenses ───────────────────────────────────
  static Future<Map<String, dynamic>> getTpExpenses({
    String? status,
    int? tourPlanId,
    int? page,
    int? limit,
  }) {
    final params = <String, String>{};
    if (status != null) params['status'] = status;
    if (tourPlanId != null) params['tourPlanId'] = tourPlanId.toString();
    if (page != null) params['page'] = page.toString();
    if (limit != null) params['limit'] = limit.toString();
    return get('/tp-expenses', queryParams: params.isEmpty ? null : params);
  }

  static Future<Map<String, dynamic>> getExpenseMonthSummary(String month) =>
      get('/tp-expenses/month-summary', queryParams: {'month': month});

  static Future<Map<String, dynamic>> getDateEntitlement(String date, {double? lat, double? lng}) {
    final params = <String, String>{'date': date};
    if (lat != null) params['lat'] = lat.toString();
    if (lng != null) params['lng'] = lng.toString();
    return get('/policy/date-entitlement', queryParams: params);
  }

  /// Get travel entitlement based on designation, distance, and city type
  /// Returns { zone, daily_allowance, fuel_rate, lodging_limit, boarding_limit, flat_rate, rules }
  static Future<Map<String, dynamic>> getEntitlement({
    required String designation,
    required double distance,
    required String cityType,
    String? cityName,
  }) =>
      post(
        '/entitlement',
        {
          'designation': designation,
          'distance': distance,
          'city_type': cityType,
          if (cityName != null) 'city_name': cityName,
          'flags': {
            'is_meeting': false,
            'is_team_engagement': false,
            'is_plasma_transport': false,
            'is_multi_city': false,
          },
        },
        auth: true,
      );

  static Future<Map<String, dynamic>> requestSundayTravel(String date, String reason) =>
      post('/tp-expenses/sunday-travel', {'date': date, 'reason': reason});

  static Future<Map<String, dynamic>> checkTourPlan(String date) =>
      get('/tour-plans/check', queryParams: {'date': date});

  static Future<Map<String, dynamic>> submitExpense(Map<String, dynamic> body) =>
      post('/expenses/submit', body, auth: true);

  static Future<Map<String, dynamic>> requestOvernightApproval(String date, String reason) =>
      post('/expenses/overnight-request', {'date': date, 'reason': reason}, auth: true);

  /// Upload a single T&E attachment (image or PDF).
  /// Returns { success, url, fileName }.
  static Future<Map<String, dynamic>> uploadTeFile(Uint8List bytes, String fileName) => postMultipart(
        '/te/files',
        {},
        fileBytes: bytes,
        fileName: fileName,
        fileField: 'file',
      );

  static Future<Map<String, dynamic>> getExpensesFlatRateUsed(String month) =>
      get('/expenses/flat-rate-used', queryParams: {'month': month});

  // ── Approval Queue ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> getApprovalsPending({String? since}) =>
      get('/approvals/pending', queryParams: since != null ? {'since': since} : null);
  static Future<Map<String, dynamic>> approveItem(String approvalId, {String? remarks}) =>
      post('/approvals/$approvalId/approve', remarks != null ? {'remarks': remarks} : {}, auth: true);
  static Future<Map<String, dynamic>> rejectItem(String approvalId, String remarks) =>
      post('/approvals/$approvalId/reject', {'remarks': remarks}, auth: true);
  static Future<Map<String, dynamic>> flagItems(String approvalId, List<Map<String, dynamic>> flaggedItems) =>
      post('/approvals/$approvalId/flag-items', {'flagged_items': flaggedItems}, auth: true);

  // ── Multi-City Personal Vehicle ────────────────────────────────
  static Future<Map<String, dynamic>> getMultiCityEligibility(String month) =>
      get('/expenses/multi-city/eligibility', queryParams: {'month': month});
  static Future<Map<String, dynamic>> submitMultiCityClaim(Map<String, dynamic> body) =>
      post('/expenses/multi-city/submit', body, auth: true);

  // ── Team Engagement ────────────────────────────────────────────
  static Future<Map<String, dynamic>> getTeamEngagementQuota(String quarter) =>
      get('/team-engagement/quota', queryParams: {'quarter': quarter});
  static Future<Map<String, dynamic>> submitTeamEngagementPreApproval(Map<String, dynamic> body) =>
      post('/team-engagement/pre-approval', body, auth: true);
  static Future<Map<String, dynamic>> getTeamEngagementPreApproval(String id) =>
      get('/team-engagement/pre-approval/$id');
  static Future<Map<String, dynamic>> submitTeamEngagementClaim(Map<String, dynamic> body) =>
      post('/team-engagement/submit', body, auth: true);

  // ── Air travel ─────────────────────────────────────────────────
  static Future<Map<String, dynamic>> submitAirTravelRequest(Map<String, dynamic> body) =>
      post('/air-travel/request', body, auth: true);
  static Future<Map<String, dynamic>> getAirTravelRequests() => get('/air-travel');
  static Future<Map<String, dynamic>> getAirTravelRequest(String id) => get('/air-travel/$id');
  static Future<Map<String, dynamic>> confirmAirTravel(String id) =>
      post('/air-travel/$id/confirm-travel', {}, auth: true);

  // ── Air travel — admin ────────────────────────────────────────
  static Future<Map<String, dynamic>> getAirTravelAdminList({String? status}) =>
      get('/air-travel/admin/list', queryParams: status != null ? {'status': status} : null);
  static Future<Map<String, dynamic>> approveAirTravel(String id) => patch('/air-travel/$id/approve', {});
  static Future<Map<String, dynamic>> rejectAirTravel(String id, String notes) =>
      patch('/air-travel/$id/reject', {'admin_notes': notes});
  static Future<Map<String, dynamic>> bookAirTravel(String id, String bookingRef, String? ticketUrl, String? notes) =>
      patch('/air-travel/$id/book', {
        'booking_reference': bookingRef,
        if (ticketUrl != null) 'ticket_url': ticketUrl,
        if (notes != null && notes.isNotEmpty) 'admin_notes': notes,
      });

  // ── COO Approvals ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getCOOPending() => get('/approvals/coo-pending');
  static Future<Map<String, dynamic>> cooApprove(String approvalId, {String? remarks}) =>
      post('/approvals/$approvalId/coo-approve', remarks != null ? {'remarks': remarks} : {}, auth: true);
  static Future<Map<String, dynamic>> cooReject(String approvalId, String remarks) =>
      post('/approvals/$approvalId/coo-reject', {'remarks': remarks}, auth: true);
  static Future<Map<String, dynamic>> cooDismissFlag(String approvalId, String reason) =>
      patch('/approvals/$approvalId/dismiss-flag', {'reason': reason});
  static Future<Map<String, dynamic>> requestLateSubmission(String month, String reason) =>
      post('/approvals/late-submission/request', {'month': month, 'reason': reason}, auth: true);

  static Future<Map<String, dynamic>> getTpExpense(int id) => get('/tp-expenses/$id');
  static Future<Map<String, dynamic>> getClaimDetail(String id) => get('/tp-expenses/$id');
  static Future<Map<String, dynamic>> resubmitClaim(String id) => put('/tp-expenses/$id/resubmit', {});

  static Future<Map<String, dynamic>> createTpExpense(Map<String, dynamic> body) =>
      post('/tp-expenses', body, auth: true);

  static Future<Map<String, dynamic>> updateTpExpense(int id, Map<String, dynamic> body) =>
      patch('/tp-expenses/$id', body);

  static Future<Map<String, dynamic>> approveTpExpense(int id) => patch('/tp-expenses/$id/approve', {});

  static Future<Map<String, dynamic>> rejectTpExpense(int id, String remarks) =>
      patch('/tp-expenses/$id/reject', {'remarks': remarks});

  static Future<Map<String, dynamic>> reviewTpExpense(
    int id, {
    required String status,
    String? remarks,
    Map<String, dynamic>? lineItemStatuses,
  }) =>
      patch('/tp-expenses/$id/review', {
        'status': status,
        'remarks': remarks,
        'lineItemStatuses': lineItemStatuses,
      });

  // ── Convenience: DCR two-level approval ────────────────────────
  static Future<Map<String, dynamic>> dcrManagerApprove(int id, {String? remarks}) =>
      patch('/dcr-approvals/$id/manager-approve', {'remarks': remarks});

  static Future<Map<String, dynamic>> dcrManagerReject(int id, String remarks) =>
      patch('/dcr-approvals/$id/manager-reject', {'remarks': remarks});

  static Future<Map<String, dynamic>> dcrCaApprove(int id, {String? remarks}) =>
      patch('/dcr-approvals/$id/ca-approve', {'remarks': remarks});

  static Future<Map<String, dynamic>> dcrCaReject(int id, String remarks) =>
      patch('/dcr-approvals/$id/ca-reject', {'remarks': remarks});

  // ── Lodging & Boarding Assignments ────────────────────────────────────────────
  static Future<Map<String, dynamic>> getLodgingBoarding({
    String? userId,
    String? status,
    int page = 1,
    int limit = 20,
  }) {
    final params = <String, String>{};
    if (userId != null) params['userId'] = userId;
    if (status != null) params['status'] = status;
    params['page'] = page.toString();
    params['limit'] = limit.toString();
    return get('/lodging-boarding', queryParams: params.isEmpty ? null : params);
  }

  static Future<Map<String, dynamic>> getLodgingBoardingUsers({String? search}) {
    final params = search != null ? {'search': search} : null;
    return get('/lodging-boarding/users', queryParams: params);
  }

  static Future<Map<String, dynamic>> getLodgingBoardingDetail(int id) => get('/lodging-boarding/$id');

  static Future<Map<String, dynamic>> createLodgingBoarding(Map<String, dynamic> body) =>
      post('/lodging-boarding', body, auth: true);

  static Future<Map<String, dynamic>> updateLodgingBoarding(int id, Map<String, dynamic> body) =>
      patch('/lodging-boarding/$id', body);

  static Future<Map<String, dynamic>> deleteLodgingBoarding(int id) => delete('/lodging-boarding/$id');

  /// Comprehensive Policy Validation (Step 6)
  /// Checks entitlement limits, frequency rules, documents, and duplicates.
  static Future<Map<String, dynamic>> validatePolicyComprehensive(Map<String, dynamic> body) =>
      post('/policy/validate-comprehensive', body, auth: true);
}
