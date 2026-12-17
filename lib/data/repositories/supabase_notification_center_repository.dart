import 'package:supabase_flutter/supabase_flutter.dart';

/// Persistent in-app notification backed by `public.notifications`.
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.referenceId,
    this.route,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;
  final String? referenceId;
  final String? route;

  factory AppNotificationItem.fromMap(Map<String, dynamic> map) {
    return AppNotificationItem(
      id: map['id'] as String,
      type: (map['type'] as String?) ?? 'account_info',
      title: (map['title'] as String?) ?? '',
      body: (map['body'] as String?) ?? '',
      isRead: (map['is_read'] as bool?) ?? false,
      referenceId: map['reference_id'] as String?,
      route: map['route'] as String?,
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Repository for the persistent Notification Center (`public.notifications`).
class SupabaseNotificationCenterRepository {
  SupabaseNotificationCenterRepository(this._client);

  final SupabaseClient _client;

  Stream<List<AppNotificationItem>> watchNotifications(String userId) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(AppNotificationItem.fromMap).toList());
  }

  Future<void> markAsRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  Future<void> markAllAsRead(String userId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }
}
