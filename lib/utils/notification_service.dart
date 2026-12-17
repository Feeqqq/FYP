import '../data/notification_repository.dart';

/// Kept as a static facade so existing call sites don't change: the old
/// Firestore subcollection write now goes to the `notifications` table.
class NotificationService {
  /// FIRE THIS ANYTIME YOU WANT TO ALERT A USER
  static Future<void> sendInAppNotification({
    required String targetUserId, // The UID of the person getting the alert
    required String type, // 'MATCH', 'PAYMENT', 'ALERT', 'SYSTEM'
    required String title,
    required String message,
  }) {
    return NotificationRepository.sendInAppNotification(
      targetUserId: targetUserId,
      type: type,
      title: title,
      message: message,
    );
  }
}
