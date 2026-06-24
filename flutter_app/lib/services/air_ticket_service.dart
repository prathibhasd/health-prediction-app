import '../core/network/api_service.dart';
import '../models/air_travel_model.dart';
import '../url_api.dart';

class AirTicketService {
  static Future<List<AirTravelRequest>> getRequests({
    String? status,
    String? date,
    int? employeeId,
  }) async {
    final Map<String, String> queryParams = {};
    if (status != null) queryParams['status'] = status;
    if (date != null) queryParams['date'] = date;
    if (employeeId != null) queryParams['employee_id'] = employeeId.toString();

    final response = await ApiService.get(
      UrlApi.airTicketRequests,
      queryParams: queryParams.isEmpty ? null : queryParams,
    );

    if (response['success'] == true) {
      final List data = response['data'] ?? [];
      return data.map((j) => AirTravelRequest.fromJson(j)).toList();
    }
    throw Exception(response['error'] ?? 'Failed to fetch requests');
  }

  static Future<AirTravelRequest> getRequestDetail(int id) async {
    final response = await ApiService.get(UrlApi.airTicketRequestDetail(id));
    if (response['success'] == true) {
      return AirTravelRequest.fromJson(response['data']);
    }
    throw Exception(response['error'] ?? 'Failed to fetch request details');
  }

  static Future<void> submitRequest(Map<String, dynamic> data) async {
    final response = await ApiService.post(
      UrlApi.airTicketRequestSubmit,
      data,
      auth: true,
    );
    if (response['success'] != true) {
      throw Exception(response['error'] ?? 'Failed to submit request');
    }
  }

  static Future<void> updateRequest(int id, Map<String, dynamic> data) async {
    final response = await ApiService.put(
      UrlApi.airTicketRequestUpdate(id),
      data,
    );
    if (response['success'] != true) {
      throw Exception(response['error'] ?? 'Failed to update request');
    }
  }

  // Get COO pending urgent air ticket requests
  static Future<List<AirTravelRequest>> getCOOPendingRequests() async {
    final response = await ApiService.get(UrlApi.airTicketRequestCOOPending);
    if (response['success'] == true) {
      final List data = response['data'] ?? [];
      return data.map((j) => AirTravelRequest.fromJson(j)).toList();
    }
    throw Exception(response['error'] ?? 'Failed to fetch COO pending requests');
  }

  // COO approve urgent air ticket request
  static Future<void> cooApproveRequest(int id, {String? remarks}) async {
    final response = await ApiService.post(
      UrlApi.airTicketRequestCOOApprove(id),
      {'remarks': remarks},
    );
    if (response['success'] != true) {
      throw Exception(response['error'] ?? 'Failed to approve request');
    }
  }

  // COO reject urgent air ticket request
  static Future<void> cooRejectRequest(int id, {required String remarks}) async {
    if (remarks.length < 10) {
      throw Exception('Rejection remarks must be at least 10 characters');
    }
    final response = await ApiService.post(
      UrlApi.airTicketRequestCOOReject(id),
      {'remarks': remarks},
    );
    if (response['success'] != true) {
      throw Exception(response['error'] ?? 'Failed to reject request');
    }
  }
}
