import 'supabase_client.dart';

/// Repository for reviews, player_reviews and player_reports (moderation).
class ReviewRepository {
  /// Post-match ratings written by the post-match screen's batch
  /// (see also MatchRepository.submitRatings which does the same atomically).
  static Future<void> addReview(Map<String, dynamic> data) async {
    await supabase.from('reviews').insert(toRow(data));
  }

  /// Averages stars for a target email (player stats screen).
  static Future<List<Map<String, dynamic>>> getMemberReviews(String targetEmail) async {
    final rows = await supabase
        .from('reviews')
        .select()
        .ilike('target_email', targetEmail);
    return fromRows(rows);
  }

  /// Player-to-player review from the "review players" screen.
  static Future<void> addPlayerReview(Map<String, dynamic> data) async {
    await supabase.from('player_reviews').insert(toRow(data));
  }

  static Future<void> addPlayerReport(Map<String, dynamic> data) async {
    await supabase.from('player_reports').insert(toRow(data));
  }

  /// Realtime moderation queue: pending reports rated <= 2, lowest first.
  static Stream<List<Map<String, dynamic>>> watchPendingReports() {
    return supabase
        .from('player_reports')
        .stream(primaryKey: ['id'])
        .eq('status', 'pending')
        .lte('rating', 2)
        .order('rating', ascending: true)
        .map((rows) => fromRows(rows));
  }

  /// Resolves a report and applies the penalty to the reported profile.
  /// [action] is 'SUSPEND', 'WARN' or anything else (no penalty).
  static Future<void> resolveReport({
    required String reportId,
    required String action,
    String? targetUserId,
  }) async {
    await supabase.from('player_reports').update({
      'status': 'resolved',
      'resolution': action,
      'resolved_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', reportId);

    final uid = targetUserId;
    if (uid == null) return;

    if (action == 'SUSPEND') {
      await supabase.from('profiles').update({'account_status': 'suspended'}).eq('id', uid);
    } else if (action == 'WARN') {
      await ProfileRepositoryHelper.incrementWarnings(uid);
    }
  }
}

/// Small internal helper so this file does not need to import the profile
/// repository (keeps the data layer dependency-free).
class ProfileRepositoryHelper {
  static Future<void> incrementWarnings(String uid) async {
    final row = await supabase.from('profiles').select('warnings_count').eq('id', uid).maybeSingle();
    final current = (row?['warnings_count'] as num?)?.toInt() ?? 0;
    await supabase.from('profiles').update({'warnings_count': current + 1}).eq('id', uid);
  }
}
