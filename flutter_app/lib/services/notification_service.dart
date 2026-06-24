import '../core/network/api_service.dart';
import '../url_api.dart';

class Notification {
  final int id;
  final String notificationType;
  final int? entityId;
  final String title;
  final String message;
  final String priority;
  final String? eventType;
  final Map<String, dynamic>? metadata;
  final DateTime? readAt;
  final DateTime createdAt;

  Notification({
    required this.id,
    required this.notificationType,
    this.entityId,
    required this.title,
    required this.message,
    required this.priority,
    this.eventType,
    this.metadata,
    this.readAt,
    required this.createdAt,
  });

  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: (json['id'] as num).toInt(),
      notificationType: json['notification_type']?.toString() ?? '',
      entityId: (json['entity_id'] as num?)?.toInt(),
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      priority: json['priority']?.toString() ?? 'normal',
      eventType: json['event_type']?.toString(),
      metadata: json['metadata'] is Map ? Map<String, dynamic>.from(json['metadata']) : null,
      readAt: json['read_at'] != null ? DateTime.tryParse(json['read_at'].toString()) : null,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  bool get isUnread => readAt == null;
  bool get isHighPriority => priority == 'high';
  bool get isUrgentAirTicket => notificationType == 'urgent_air_ticket';
}

class NotificationService {
  /// Get all notifications for the current user
  static Future<List<Notification>> getNotifications({
    String? priority,
    String? type,
    bool unreadOnly = false,
  }) async {
    final params = <String, String>{};
    if (priority != null) params['priority'] = priority;
    if (type != null) params['type'] = type;
    if (unreadOnly) params['unread_only'] = 'true';

    final response = await ApiService.get(
      UrlApi.notificationsList,
      queryParams: params.isEmpty ? null : params,
    );

    if (response['success'] == true) {
      final List data = response['data'] ?? [];
      return data.map((json) => Notification.fromJson(json)).toList();
    }
    throw Exception(response['error'] ?? 'Failed to fetch notifications');
  }

  /// Get count of unread notifications
  static Future<int> getUnreadCount() async {
    final response = await ApiService.get(UrlApi.notificationsUnreadCount);
    if (response['success'] == true) {
      return (response['unread_count'] as num?)?.toInt() ?? 0;
    }
    throw Exception(response['error'] ?? 'Failed to get unread count');
  }

  /// Get urgent air ticket notifications
  static Future<List<Notification>> getUrgentAirTicketNotifications({
    bool unreadOnly = true,
  }) async {
    try {
      return await getNotifications(
        type: 'urgent_air_ticket',
        priority: 'high',
        unreadOnly: unreadOnly,
      );
    } catch (_) {
      return [];
    }
  }

  /// Mark a notification as read
  static Future<void> markAsRead(int notificationId) async {
    final response = await ApiService.put(
      UrlApi.notificationMarkRead(notificationId),
      {},
    );
    if (response['success'] != true) {
      throw Exception(response['error'] ?? 'Failed to mark as read');
    }
  }

  /// Mark all notifications as read
  static Future<void> markAllAsRead() async {
    final response = await ApiService.put(
      UrlApi.notificationsMarkAllRead,
      {},
    );
    if (response['success'] != true) {
      throw Exception(response['error'] ?? 'Failed to mark all as read');
    }
  }
}
