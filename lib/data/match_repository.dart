import 'supabase_client.dart';

/// Repository for matches (the old Firestore `matches` collection) plus the
/// RPCs that replace Firestore's FieldValue.arrayUnion / increment / batches.
///
/// Maps returned are camelCase maps identical to the old Firestore documents
/// plus `id`. NOTE: `financials` and `joinedPlayers` keep their existing
/// camelCase/snake_case inner keys — only top-level columns are translated.
class MatchRepository {
  static const _table = 'matches';

  /// Realtime feed of all matches. Newest first by default (Battle Feed /
  /// owner list); use `newestFirst: false` for the old `orderBy('createdAt',
  /// descending: false)` queries.
  static Stream<List<Map<String, dynamic>>> watchAll({bool newestFirst = true}) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: !newestFirst)
        .map((rows) => fromRows(rows));
  }

  /// Realtime stream of a single match. Emits null when the match is deleted.
  static Stream<Map<String, dynamic>?> watchMatch(String matchId) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('id', matchId)
        .map((rows) => rows.isEmpty
            ? null
            : fromRow(Map<String, dynamic>.from(rows.first)));
  }

  static Future<Map<String, dynamic>?> getMatch(String matchId) async {
    final row = await supabase.from(_table).select().eq('id', matchId).maybeSingle();
    if (row == null) return null;
    return fromRow(Map<String, dynamic>.from(row as Map));
  }

  static Future<List<Map<String, dynamic>>> getAllMatches({bool newestFirst = true}) async {
    final rows = await supabase
        .from(_table)
        .select()
        .order('created_at', ascending: !newestFirst);
    return fromRows(rows);
  }

  static Stream<List<Map<String, dynamic>>> watchByOwner(String ownerId) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('owner_id', ownerId)
        .map((rows) => fromRows(rows));
  }

  static Stream<List<Map<String, dynamic>>> watchByField(String fieldId) {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('field_id', fieldId)
        .order('created_at', ascending: false)
        .map((rows) => fromRows(rows));
  }

  /// Ended matches waiting for payout (admin payout screen).
  /// Stream unfiltered and filter client-side so matches transition out of the
  /// list immediately when marked paid.
  static Stream<List<Map<String, dynamic>>> watchUnpaidEnded() {
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .map((rows) => fromRows(rows)
            .where((m) => m['isEnded'] == true && m['payoutStatus'] == 'unpaid')
            .toList());
  }

  /// One-shot ended matches (player stats screen).
  static Future<List<Map<String, dynamic>>> getEndedMatches() async {
    final rows = await supabase.from(_table).select().eq('is_ended', true);
    return fromRows(rows);
  }

  /// Creates a match and returns its id. `createdAt` is set by the database.
  static Future<String> createMatch(Map<String, dynamic> data) async {
    final row = await supabase
        .from(_table)
        .insert(toRow(data))
        .select('id')
        .single();
    return row['id'].toString();
  }

  static Future<void> updateMatch(String matchId, Map<String, dynamic> data) async {
    await supabase.from(_table).update(toRow(data)).eq('id', matchId);
  }

  static Future<void> deleteMatch(String matchId) async {
    await supabase.from(_table).delete().eq('id', matchId);
  }

  /// Marks a match paid (admin payout screen). Sets payout_status='paid' and
  /// stamps payout_date server-side.
  static Future<void> markPayoutPaid(String matchId) async {
    await supabase.from(_table).update({
      'payout_status': 'paid',
      'payout_date': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', matchId);
  }

  /// Atomic replacement for the payment screen's arrayUnion + increment block.
  /// Fee math matches the old client code:
  ///   owner_fee    = RM1.50 taken from the owner's cut
  ///   jombola_profit = RM3.00 (RM1.50 player fee + RM1.50 owner fee)
  static Future<void> joinMatch({
    required String matchId,
    required String email,
    required String name,
    required String position,
    required String team,
    required double price,
  }) async {
    await supabase.rpc('join_match', params: {
      'p_match_id': matchId,
      'p_email': email,
      'p_name': name,
      'p_position': position,
      'p_team': team,
      'p_price': price,
      'p_owner_fee': 1.50,
      'p_jombola_profit': 3.00,
    });
  }

  /// Staff check-in toggle (was FieldValue.arrayUnion/arrayRemove).
  static Future<void> setCheckIn({
    required String matchId,
    required String email,
    required bool checkedIn,
  }) async {
    await supabase.rpc('set_checkin', params: {
      'p_match_id': matchId,
      'p_email': email,
      'p_checked_in': checkedIn,
    });
  }

  /// Staff finalize: stores matchStats / blueScore / orangeScore / winner and
  /// locks the match (isEnded = true).
  static Future<void> finalizeMatch({
    required String matchId,
    required Map<String, dynamic> matchStats,
    required int blueScore,
    required int orangeScore,
    required String winner,
  }) async {
    await supabase.rpc('finalize_match', params: {
      'p_match_id': matchId,
      'p_match_stats': matchStats,
      'p_blue_score': blueScore,
      'p_orange_score': orangeScore,
      'p_winner': winner,
    });
  }

  /// Post-match rating batch: inserts all reviews, queues moderation reports
  /// for stars <= 2 and appends the reviewer to ratedByEmails atomically.
  static Future<void> submitRatings({
    required String matchId,
    required String reviewerEmail,
    required Map<String, int> ratings,
    Map<String, String> comments = const {},
  }) async {
    await supabase.rpc('submit_ratings', params: {
      'p_match_id': matchId,
      'p_reviewer_email': reviewerEmail,
      'p_ratings': ratings,
      'p_comments': comments,
    });
  }
}
