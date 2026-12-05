import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:scan_uts/models/app_user.dart';
import 'package:scan_uts/models/component_status.dart';
import 'package:scan_uts/models/equipment_component.dart';
import 'package:scan_uts/models/failure_category.dart';
import 'package:scan_uts/models/incident.dart';
import 'package:scan_uts/models/incident_status.dart';
import 'package:scan_uts/models/user_role.dart';
import 'package:scan_uts/repositories/scan_uts_repository.dart';
import 'package:scan_uts/repositories/supabase_data_codec.dart';
import 'package:scan_uts/repositories/supabase_scan_uts_repository.dart';
import 'package:scan_uts/services/auth_service.dart';

class _Auth implements AuthService {
  _Auth(this.role);
  final UserRole role;
  @override
  AppUser? get currentUser => role == UserRole.guest
      ? null
      : AppUser(
          id: '00000000-0000-4000-8000-000000000010',
          displayName: 'Soporte',
          email: 'test@example.test',
          role: role,
        );
  @override
  bool get isSupportSignedIn => role.canReviewIncidents;
  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async => currentUser!;
  @override
  Future<void> signOut() async {}
}

const _roomId = '00000000-0000-4000-8000-000000000001';
const _pcId = '00000000-0000-4000-8000-000000000003';
const _serverId = '00000000-0000-4000-8000-000000000004';
Map<String, dynamic> _map() => {
  'id': _roomId,
  'code': 'A101',
  'name': 'Sala A101',
  'revision': 7,
  'tables': [
    {
      'id': '00000000-0000-4000-8000-000000000002',
      'row_number': 1,
      'table_number': 1,
      'workstations': [
        {
          'id': _pcId,
          'computer_code': '0007',
          'seat_number': 1,
          'component_statuses': {
            'monitor': 'operational',
            'keyboard': 'quarantined',
            'mouse': 'issueReported',
            'computer': 'operational',
          },
        },
      ],
    },
  ],
};
Incident _draft() => Incident(
  id: 'local-not-the-server-id',
  roomId: _roomId,
  roomCode: 'A101',
  roomName: 'Sala A101',
  columnNumber: 1,
  tableNumber: 1,
  workstationId: _pcId,
  computerCode: '0007',
  component: EquipmentComponent.monitor,
  category: FailureCategory.monitorNoSignal,
  description: 'Sin imagen',
  createdAt: DateTime.utc(2020),
  updatedAt: DateTime.utc(2020),
  status: IncidentStatus.reported,
  history: const [],
);

void main() {
  SupabaseScanUtsRepository repository(
    UserRole role,
    Future<http.Response> Function(http.Request) handler,
  ) {
    final client = sb.SupabaseClient(
      'https://example.supabase.co',
      'test-public-key',
      httpClient: MockClient(handler),
      authOptions: const sb.AuthClientOptions(autoRefreshToken: false),
    );
    addTearDown(client.dispose);
    return SupabaseScanUtsRepository(client, _Auth(role));
  }

  test('Guest does not read private tables; only resolves the map using the scanned token', () async {
    final requests = <String>[];
    final repo = repository(UserRole.guest, (request) async {
      requests.add(request.url.path);
      expect(jsonDecode(request.body)['p_token'], 'authorized-token');
      return http.Response(
        jsonEncode(_map()),
        200,
        request: request,
        headers: {'content-type': 'application/json'},
      );
    });
    expect(await repo.fetchRooms(), isEmpty);
    expect(await repo.fetchIncidents(), isEmpty);
    expect(requests, isEmpty);
    final room = await repo.fetchRoomByToken('authorized-token');
    expect(room!.qrToken, 'authorized-token');
    expect(room.revision, 7);
    expect(
      room.firstColumnTables.first.workstations.first.computerCode,
      '0007',
    );
    expect(
      room.firstColumnTables.first.workstations.first.statusFor(
        EquipmentComponent.keyboard,
      ),
      ComponentStatus.quarantined,
    );
    expect(requests, ['/rest/v1/rpc/scanuts_room_map']);
    repo.clearGuestAccess();
    expect(await repo.fetchRooms(), isEmpty);
  });

  test(
    'Public receipt uses server ID/time and never sends client audit fields',
    () async {
      final repo = repository(UserRole.guest, (request) async {
        expect(request.url.path, '/rest/v1/rpc/scanuts_submit_report_v2');
        final body = jsonDecode(request.body) as Map;
        expect(body['p_room_id'], isNull);
        expect(body['p_token'], 'authorized-token');
        expect(body['p_category_code'], 'monitorNoSignal');
        expect(body.containsKey('history'), isFalse);
        expect(body.containsKey('created_at'), isFalse);
        return http.Response(
          jsonEncode({'id': _serverId, 'created_at': '2026-12-05T00:18:00Z'}),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      });
      final saved = await repo.createIncident(
        _draft(),
        roomToken: 'authorized-token',
      );
      expect(saved.id, _serverId);
      expect(saved.createdAt, DateTime.utc(2026, 12, 5, 0, 18));
      expect(saved.history, isEmpty);
    },
  );

  test('Room definition preserves revision and server UUIDs, not client-generated placeholders', () {
    final room = SupabaseDataCodec.room(_map());
    final definition = SupabaseDataCodec.roomDefinition(room);
    expect(definition['revision'], 7);
    final table = (definition['tables'] as List).first as Map;
    expect((table['workstations'] as List).first['id'], _pcId);
    expect(definition.containsKey('qr_token'), isFalse);
    expect(definition.toString().contains('component_statuses'), isFalse);
  });

  test(
    'Missing server RPC gives an actionable error without local fallback',
    () async {
      final repo = repository(
        UserRole.guest,
        (request) async => http.Response(
          jsonEncode({'code': 'PGRST202', 'message': 'Missing function'}),
          404,
          request: request,
          headers: {'content-type': 'application/json'},
        ),
      );
      await expectLater(
        repo.createIncident(_draft(), roomToken: 'authorized-token'),
        throwsA(
          isA<RepositoryException>().having(
            (e) => e.message,
            'message',
            contains('scanuts_connection_update.sql'),
          ),
        ),
      );
    },
  );

  test('Technician cannot save rooms or rotate tokens even before a network request', () async {
    final repo = repository(
      UserRole.technician,
      (_) async => throw StateError('Unexpected request'),
    );
    await expectLater(
      repo.createRoom(SupabaseDataCodec.room(_map())),
      throwsStateError,
    );
    await expectLater(repo.rotateRoomQr(_roomId), throwsStateError);
  });
}
