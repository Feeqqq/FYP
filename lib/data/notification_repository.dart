import 'supabase_client.dart';

/// Repository for notifications (the old `users/{uid}/notifications`
/// subcollection, flattened into one table). Maps returned are camelCase maps
/// plus `id`.
class NotificationRepository {
  static const _table = 'notifications';

  /// Realtime notifications for one user, newest first.
  static Stream<List<Map<String, dynamic>>> watchNotifications(String userId) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => fromRows(rows));
  }

  /// Realtime unread notifications for one user (badge counters).
  /// Only filter server-side on immutable user_id so rows disappear once read.
  static Stream<List<Map<String, dynamic>>> watchUnread(String userId) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .map((rows) => fromRows(rows)
            .where((n) => n['isRead'] == false)
            .toList());
  }

  /// One-shot unread count.
  static Future<int> unreadCount(String userId) async {
    final rows = await supabase
        .from(_table)
        .select('id')
        .eq('user_id', userId)
        .eq('is_read', false);
    return rows.length;
  }

  /// In-app notification (same signature as the old NotificationService).
  static Future<void> sendInAppNotification({
    required String targetUserId,
    required String type,
    required String title,
    required String message,
  }) async {
    await supabase.from(_table).insert({
      'user_id': targetUserId,
      'type': type,
      'title': title,
      'message': message,
      'is_read': false,
    });
  }

  static Future<void> markRead(String notificationId) async {
    await supabase.from(_table).update({'is_read': true}).eq('id', notificationId);
  }

  static Future<void> markAllRead(String userId) async {
    await supabase
        .from(_table)
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }
}
