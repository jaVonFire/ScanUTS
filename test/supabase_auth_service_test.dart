import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:scan_uts/models/user_role.dart';
import 'package:scan_uts/services/auth_service.dart';
import 'package:scan_uts/services/supabase_auth_service.dart';

void main() {
  const id = '00000000-0000-4000-8000-000000000010';
  String encoded(Map<String, dynamic> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final token =
      '${encoded({'alg': 'HS256', 'typ': 'JWT'})}.${encoded({'sub': id, 'exp': DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000})}.test-signature';
  Map<String, dynamic> session() => {
    'access_token': token,
    'refresh_token': 'test-refresh-token',
    'token_type': 'bearer',
    'expires_in': 3600,
    'user': {
      'id': id,
      'aud': 'authenticated',
      'role': 'authenticated',
      'email': 'support@example.test',
      'created_at': '2026-01-01T00:00:00Z',
      'app_metadata': {},
      'user_metadata': {'role': 'administrator'},
    },
  };

  test('Authentication reads role from profiles, not user-controlled metadata; revocation closes access', () async {
    var role = 'technician';
    var enabled = true;
    final client = sb.SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        final data = request.url.path == '/auth/v1/token'
            ? session()
            : request.url.path == '/rest/v1/profiles'
            ? [
                {
                  'id': id,
                  'display_name': 'Técnico',
                  'role': role,
                  'enabled': enabled,
                },
              ]
            : {};
        return http.Response(
          jsonEncode(data),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final auth = SupabaseAuthService(client);
    addTearDown(() async {
      auth.dispose();
      await client.dispose();
    });
    final signedIn = await auth.signIn(
      email: 'support@example.test',
      password: 'test-only-password',
    );
    expect(signedIn.role, UserRole.technician);
    expect(auth.canManageUsers, isFalse);
    expect(auth.isSupportSignedIn, isTrue);
    role = 'administrator';
    await auth.refreshProfile();
    expect(auth.canManageUsers, isTrue);
    enabled = false;
    await auth.refreshProfile();
    expect(auth.currentUser, isNull);
    expect(auth.isSupportSignedIn, isFalse);
  });

  test('A profile with guest role cannot enter support even with a valid Auth session', () async {
    final client = sb.SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(
        (request) async => http.Response(
          jsonEncode(
            request.url.path == '/auth/v1/token'
                ? session()
                : request.url.path == '/rest/v1/profiles'
                ? [
                    {
                      'id': id,
                      'display_name': '',
                      'role': 'guest',
                      'enabled': true,
                    },
                  ]
                : {},
          ),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    final auth = SupabaseAuthService(client);
    addTearDown(() async {
      auth.dispose();
      await client.dispose();
    });
    await expectLater(
      auth.signIn(
        email: 'support@example.test',
        password: 'test-only-password',
      ),
      throwsA(isA<AuthException>()),
    );
    expect(auth.currentUser, isNull);
    expect(client.auth.currentSession, isNull);
  });
}
