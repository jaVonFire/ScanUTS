import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:scan_uts/core/config/supabase_config.dart';
import 'package:scan_uts/models/failure_category.dart';

// Opt-in, read-only integration checks. Never signs in or sends an invitation.
// flutter test test/supabase_public_smoke_test.dart --dart-define=SCANUTS_LIVE_CHECK=true
void main() {
  const enabled = bool.fromEnvironment('SCANUTS_LIVE_CHECK');
  late SupabaseClient client;
  setUp(() {
    client = SupabaseClient(
      SupabaseConfig.url,
      SupabaseConfig.publishableKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
  });
  tearDown(() => client.dispose());

  test(
    'Live project has the hardware catalog and rejects invalid QR receipts',
    () async {
      final catalog = await client.from('failure_categories').select('code');
      expect(
        catalog.map((row) => row['code']).toSet(),
        FailureCategory.values.map((category) => category.name).toSet(),
      );
      await expectLater(
        client.rpc(
          'scanuts_submit_report_v2',
          params: {
            'p_room_id': null,
            'p_token': '0' * 64,
            'p_computer_code': '0000',
            'p_category_code': 'monitorNoSignal',
            'p_description': '',
          },
        ),
        throwsA(
          isA<PostgrestException>().having(
            (error) => error.code,
            'code',
            'P0001',
          ),
        ),
      );
    },
    skip: !enabled,
  );

  test('Live anonymous access cannot read staff data', () async {
    for (final table in ['profiles', 'incidents', 'incident_history']) {
      await expectLater(
        client.from(table).select('id').limit(1),
        throwsA(
          isA<PostgrestException>().having(
            (error) => error.code,
            'code',
            '42501',
          ),
        ),
      );
    }
  }, skip: !enabled);

  test(
    'Live invite function exists and rejects unauthenticated callers',
    () async {
      await expectLater(
        client.functions.invoke(
          SupabaseConfig.inviteFunction,
          body: <String, dynamic>{},
        ),
        throwsA(
          isA<FunctionException>().having(
            (error) => error.status,
            'status',
            401,
          ),
        ),
      );
    },
    skip: !enabled,
  );
}
