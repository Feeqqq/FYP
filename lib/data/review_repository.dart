import 'profile_repository.dart';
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
  /// Stream unfiltered and filter/sort client-side so resolved reports leave
  /// the queue immediately.
  static Stream<List<Map<String, dynamic>>> watchPendingReports() {
    return supabase
        .from('player_reports')
        .stream(primaryKey: ['id'])
        .map((rows) {
          final filtered = fromRows(rows)
              .where((r) =>
                  r['status'] == 'pending' &&
                  ((r['rating'] as num?) ?? 0) <= 2)
              .toList();
          filtered.sort((a, b) =>
              ((a['rating'] as num?) ?? 0).compareTo((b['rating'] as num?) ?? 0));
          return filtered;
        });
  }

  /// Resolves a report and applies the penalty to the reported profile.
  /// [action] is 'SUSPEND', 'WARN' or anything else (no penalty).
  /// Penalty is applied BEFORE closing the report so a failure leaves the
  /// report pending for retry.
  static Future<void> resolveReport({
    required String reportId,
    required String action,
    String? targetUserId,
  }) async {
    String? uid = targetUserId?.trim();
    if (uid != null && uid.contains('@')) {
      final profile = await ProfileRepository.findByEmail(uid);
      uid = profile?.uid;
    }

    if (uid != null && uid.isNotEmpty) {
      if (action == 'SUSPEND') {
        await supabase
            .from('profiles')
            .update({'account_status': 'suspended'}).eq('id', uid);
      } else if (action == 'WARN') {
        await ProfileRepository.incrementWarnings(uid);
      }
    }

    await supabase.from('player_reports').update({
      'status': 'resolved',
      'resolution': action,
      'resolved_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', reportId);
  }
}
