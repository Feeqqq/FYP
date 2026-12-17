import 'supabase_client.dart';

/// Repository for admin broadcasts (the old `broadcasts` collection).
class BroadcastRepository {
  static const _table = 'broadcasts';

  static Future<void> sendBroadcast({
    required String title,
    required String message,
    required String sentBy,
  }) async {
    await supabase.from(_table).insert({
      'title': title,
      'message': message,
      'sent_by': sentBy,
    });
  }

  static Future<List<Map<String, dynamic>>> getAllBroadcasts() async {
    final rows = await supabase
        .from(_table)
        .select()
        .order('created_at', ascending: false);
    return fromRows(rows);
  }
}
