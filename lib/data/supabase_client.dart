import 'package:supabase_flutter/supabase_flutter.dart';

/// Single entry point to the Supabase client (replaces FirebaseFirestore).
SupabaseClient get supabase => Supabase.instance.client;

String _toCamel(String s) {
  final parts = s.split('_');
  if (parts.length == 1) return s;
  return parts.first +
      parts
          .skip(1)
          .map((p) => p.isEmpty ? '' : p[0].toUpperCase() + p.substring(1))
          .join();
}

String _toSnake(String s) {
  return s
      .replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]}_${m[2]}')
      .toLowerCase();
}

/// Converts a Postgres row (snake_case columns) into the camelCase map shape
/// the screens already use (the old Firestore document shape). The `id`
/// column is always present in the returned map.
Map<String, dynamic> fromRow(Map<String, dynamic> row) {
  final out = <String, dynamic>{};
  row.forEach((key, value) {
    out[_toCamel(key)] = value;
  });
  out['id'] = row['id'];
  return out;
}

List<Map<String, dynamic>> fromRows(List<dynamic> rows) =>
    rows.map((r) => fromRow(Map<String, dynamic>.from(r as Map))).toList();

/// Column-name overrides where a camelCase screen key maps to a different
/// Postgres column name.
const _columnAliases = {
  'timestamp': 'created_at',
  'uid': 'id',
};

/// Converts a camelCase map from a screen into snake_case columns for a
/// Postgres insert / update. Never forwards the read-only `id`.
Map<String, dynamic> toRow(Map<String, dynamic> data) {
  final out = <String, dynamic>{};
  data.forEach((key, value) {
    if (key == 'id') return;
    out[_columnAliases[key] ?? _toSnake(key)] = value;
  });
  return out;
}

/// Turns the common Supabase / Postgres errors into a readable string.
String errorMessage(Object error) {
  if (error is PostgrestException) return error.message;
  if (error is AuthException) return error.message;
  return error.toString();
}
