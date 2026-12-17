import 'supabase_client.dart';

/// thin client for the ToyyibPay Edge Function. The ToyyibPay secret key
/// now lives only in Supabase secrets — never in the app bundle.
class PaymentRepository {
  /// Creates a ToyyibPay bill via the `create-bill` Edge Function and returns
  /// the bill code. Throws with a readable message when the gateway refuses.
  static Future<String> createBill({
    required String matchId,
    required String team,
    required String position,
    required double price,
    required String playerName,
    required String playerEmail,
  }) async {
    final res = await supabase.functions.invoke('create-bill', body: {
      'matchId': matchId,
      'team': team,
      'position': position,
      'price': price,
      'playerName': playerName,
      'playerEmail': playerEmail,
    });

    final data = res.data;
    if (res.status != 200 && res.status != 201) {
      final detail = data is Map ? data['error'] : data;
      throw Exception('Failed to generate payment link. $detail');
    }
    final billCode = data is Map ? data['billCode'] : null;
    if (billCode == null) {
      throw Exception('Failed to generate payment link.');
    }
    return billCode.toString();
  }
}
