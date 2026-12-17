import '../models/user_model.dart';
import 'supabase_client.dart';

/// Repository for profiles (the old Firestore `users` collection).
/// All maps returned use the same camelCase keys the screens used to read
/// from Firestore documents, plus `id`.
class ProfileRepository {
  static const _table = 'profiles';

  static JomBolaUser _toUser(Map<String, dynamic> row) {
    final map = fromRow(row);
    return JomBolaUser.fromMap(map, map['id'].toString());
  }

  static Future<JomBolaUser?> getUser(String uid) async {
    final row = await supabase.from(_table).select().eq('id', uid).maybeSingle();
    if (row == null) return null;
    return _toUser(Map<String, dynamic>.from(row as Map));
  }

  /// Live profile stream (used where a screen needs to react to role/ban
  /// changes). Returns null when the profile does not exist.
  static Stream<JomBolaUser?> watchUser(String uid) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('id', uid)
        .map((rows) => rows.isEmpty ? null : _toUser(Map<String, dynamic>.from(rows.first)));
  }

  static Future<JomBolaUser?> findByEmail(String email) async {
    final rows = await supabase
        .from(_table)
        .select()
        .ilike('email', email)
        .limit(1);
    if (rows.isEmpty) return null;
    return _toUser(Map<String, dynamic>.from(rows.first as Map));
  }

  /// Realtime list of all profiles, optionally filtered by role.
  static Stream<List<Map<String, dynamic>>> watchAllUsers({String? role}) {
    var query = supabase.from(_table).stream(primaryKey: ['id']);
    if (role != null) query = query.eq('role', role);
    return query.map((rows) => fromRows(rows));
  }

  /// One-shot list of all profiles, optionally filtered by role.
  static Future<List<Map<String, dynamic>>> getAllUsers({String? role}) async {
    final query = role == null
        ? supabase.from(_table).select()
        : supabase.from(_table).select().eq('role', role);
    return fromRows(await query);
  }

  static Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await supabase.from(_table).update(toRow(data)).eq('id', uid);
  }

  /// Admin moderation: bumps warnings_count atomically in SQL.
  static Future<void> incrementWarnings(String uid) async {
    final user = await supabase.from(_table).select('warnings_count').eq('id', uid).maybeSingle();
    final current = (user?['warnings_count'] as num?)?.toInt() ?? 0;
    await supabase.from(_table).update({'warnings_count': current + 1}).eq('id', uid);
  }
}
