import 'package:flutter_test/flutter_test.dart';
import 'package:jombola_app/data/supabase_client.dart';
import 'package:jombola_app/models/user_model.dart';

void main() {
  group('row mapping helpers', () {
    test('fromRow camelizes columns and keeps id', () {
      final row = fromRow({
        'id': 'abc',
        'is_approved': false,
        'field_name': 'Arena A',
        'owner_id': 'u1',
        'created_at': '2026-01-01T00:00:00Z',
      });
      expect(row['id'], 'abc');
      expect(row['isApproved'], false);
      expect(row['fieldName'], 'Arena A');
      expect(row['ownerId'], 'u1');
      expect(row['createdAt'], '2026-01-01T00:00:00Z');
    });

    test('toRow snakeizes screen keys and drops id', () {
      final row = toRow({
        'id': 'should-not-be-written',
        'isApproved': true,
        'pricePerPlayer': 15.0,
        'totalSlots': 10,
        'payoutStatus': 'unpaid',
      });
      expect(row.containsKey('id'), isFalse);
      expect(row['is_approved'], true);
      expect(row['price_per_player'], 15.0);
      expect(row['total_slots'], 10);
      expect(row['payout_status'], 'unpaid');
    });

    test('toRow maps the legacy timestamp key to created_at', () {
      final row = toRow({'timestamp': null, 'stars': 5, 'targetEmail': 'a@b.c'});
      expect(row.containsKey('created_at'), isTrue);
      expect(row.containsKey('timestamp'), isFalse);
      expect(row['target_email'], 'a@b.c');
    });

    test('finance keys inside jsonb are NOT touched', () {
      final row = toRow({
        'fieldName': 'Arena A',
        'financials': {'total_payable_to_owner': 12.5},
      });
      expect(row['field_name'], 'Arena A');
      expect((row['financials'] as Map)['total_payable_to_owner'], 12.5);
    });

    test('fromRows handles a list of rows', () {
      final rows = fromRows([
        {'id': '1', 'field_name': 'A'},
        {'id': '2', 'field_name': 'B'},
      ]);
      expect(rows.length, 2);
      expect(rows[1]['fieldName'], 'B');
    });
  });

  group('JomBolaUser', () {
    test('fromMap reads the camelized profile row', () {
      final map = fromRow({
        'id': 'uid-1',
        'email': 'player@example.com',
        'role': 'PLAYER',
        'is_approved': true,
        'display_name': 'ALI',
        'preferred_position': 'STRIKER',
      });
      final user = JomBolaUser.fromMap(map, map['id'].toString());
      expect(user.uid, 'uid-1');
      expect(user.email, 'player@example.com');
      expect(user.role, 'player');
      expect(user.isApproved, isTrue);
      expect(user.displayName, 'ALI');
      expect(user.preferredPosition, 'STRIKER');
    });
  });
}
