import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  // 🔥 FIRE THIS ANYTIME YOU WANT TO ALERT A USER
  static Future<void> sendInAppNotification({
    required String targetUserId, // The UID of the person getting the alert
    required String type,         // 'MATCH', 'PAYMENT', 'ALERT', 'SYSTEM'
    required String title,
    required String message,
  }) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(targetUserId)
        .collection('notifications')
        .add({
      'type': type,
      'title': title,
      'message': message,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}