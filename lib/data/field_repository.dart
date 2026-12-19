import 'supabase_client.dart';

/// Repository for fields (the old Firestore `fields` collection).
/// Maps returned are camelCase maps identical to the old Firestore documents
/// plus `id`.
class FieldRepository {
  static const _table = 'fields';

  /// Realtime fields owned by one owner.
  static Stream<List<Map<String, dynamic>>> watchFieldsByOwner(String ownerId) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('owner_id', ownerId)
        .map((rows) => fromRows(rows));
  }

  /// Realtime fields waiting for HQ approval.
  /// Stream unfiltered and filter client-side so rows that get approved leave
  /// the list immediately instead of staying stale in the realtime cache.
  static Stream<List<Map<String, dynamic>>> watchPendingFields() {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .map((rows) => fromRows(rows)
            .where((f) => f['isApproved'] == false)
            .toList());
  }

  /// Realtime list of all fields (optionally only approved ones).
  static Stream<List<Map<String, dynamic>>> watchAllFields({bool approvedOnly = false}) {
    var query = supabase.from(_table).stream(primaryKey: ['id']);
    if (approvedOnly) query = query.eq('is_approved', true);
    return query.map((rows) => fromRows(rows));
  }

  static Future<List<Map<String, dynamic>>> getAllFields() async {
    final rows = await supabase.from(_table).select();
    return fromRows(rows);
  }

  static Future<Map<String, dynamic>?> getField(String id) async {
    final row = await supabase.from(_table).select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return fromRow(Map<String, dynamic>.from(row as Map));
  }

  /// Creates a field and returns its id. `createdAt` is set by the database.
  static Future<String> addField(Map<String, dynamic> data) async {
    final row = await supabase
        .from(_table)
        .insert(toRow(data))
        .select('id')
        .single();
    return row['id'].toString();
  }

  static Future<void> updateField(String id, Map<String, dynamic> data) async {
    await supabase.from(_table).update(toRow(data)).eq('id', id);
  }

  static Future<void> deleteField(String id) async {
    await supabase.from(_table).delete().eq('id', id);
  }
}
