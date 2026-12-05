import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/component_status.dart';
import '../models/incident.dart';
import '../models/room.dart';
import '../services/auth_service.dart';
import 'scan_uts_repository.dart';
import 'supabase_data_codec.dart';

class SupabaseScanUtsRepository implements ScanUtsRepository {
  SupabaseScanUtsRepository(this.client, this.authService);
  final sb.SupabaseClient client;
  final AuthService authService;
  String? _guestToken;
  static const _roomSelect =
      'id,code,name,revision,room_tables(id,row_number,table_number,workstations(id,computer_code,seat_number,workstation_components(component,status))),room_qr_tokens(token)';
  static const _incidentSelect =
      '*,assigned_technician:profiles(display_name),incident_history(*)';

  void clearGuestAccess() {
    _guestToken = null;
  }

  Future<T> _request<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on sb.PostgrestException catch (error) {
      if (error.code == 'PGRST202' || error.code == '42703') {
        throw const RepositoryException(
          'Falta aplicar el ajuste SQL de conexión (supabase/scanuts_connection_update.sql).',
        );
      }
      if (error.code == '42501') {
        throw const RepositoryException(
          'Tu sesión no tiene permiso para esta operación.',
        );
      }
      if (error.code == '23505') {
        throw const RepositoryException('Ese código ya está registrado.');
      }
      if (error.code == '23503') {
        throw const RepositoryException(
          'El recurso tiene historial asociado y no puede eliminarse.',
        );
      }
      if (error.code == 'P0001') throw RepositoryException(error.message);
      throw const RepositoryException(
        'No se pudo completar la operación en Supabase.',
      );
    } on TimeoutException {
      throw const RepositoryException(
        'La conexión tardó demasiado. Intenta de nuevo.',
      );
    }
  }

  @override
  Future<List<Room>> fetchRooms() => _request(() async {
    if (!authService.canReviewIncidents) {
      final token = _guestToken;
      if (token == null) return [];
      final room = await fetchRoomByToken(token);
      return room == null ? [] : [room];
    }
    final data = await client
        .from('rooms')
        .select(_roomSelect)
        .eq('enabled', true)
        .order('code');
    return data.map(SupabaseDataCodec.room).toList();
  });

  Future<Room> _roomById(String id) => _request(
    () async => SupabaseDataCodec.room(
      await client.from('rooms').select(_roomSelect).eq('id', id).single(),
    ),
  );

  @override
  Future<Room?> fetchRoomByToken(String token) => _request(() async {
    try {
      final data = await client.rpc(
        'scanuts_room_map',
        params: {'p_token': token},
      );
      final room = SupabaseDataCodec.room(
        Map<String, dynamic>.from(data as Map),
        token: token,
      );
      _guestToken = token;
      return room;
    } on sb.PostgrestException catch (error) {
      if (error.code == 'P0001') {
        _guestToken = null;
        return null;
      }
      rethrow;
    }
  });

  Future<Room> _saveRoom(Room room, String? id) => _request(() async {
    authService.requireAdministrator();
    final savedId = await client.rpc(
      'scanuts_save_room',
      params: {
        'p_room_id': id,
        'p_definition': SupabaseDataCodec.roomDefinition(room),
      },
    );
    return _roomById(savedId as String);
  });
  @override
  Future<Room> createRoom(Room room) => _saveRoom(room, null);
  @override
  Future<Room> updateRoom(Room room) => _saveRoom(room, room.id);
  @override
  Future<Room> rotateRoomQr(String roomId) => _request(() async {
    authService.requireAdministrator();
    await client.rpc('scanuts_rotate_qr', params: {'p_room_id': roomId});
    return _roomById(roomId);
  });

  @override
  Future<List<Incident>> fetchIncidents() => _request(() async {
    if (!authService.canReviewIncidents) return [];
    final result = <Incident>[];
    for (var offset = 0; ; offset += 500) {
      final page = await client
          .from('incidents')
          .select(_incidentSelect)
          .order('created_at', ascending: false)
          .order('id')
          .range(offset, offset + 499);
      result.addAll(page.map(SupabaseDataCodec.incident));
      if (page.length < 500) break;
    }
    return result;
  });

  @override
  Future<Incident> createIncident(
    Incident incident, {
    required String roomToken,
  }) => _request(() async {
    final result = await client.rpc(
      'scanuts_submit_report_v2',
      params: {
        'p_room_id': authService.canReviewIncidents ? incident.roomId : null,
        'p_token': roomToken,
        'p_computer_code': incident.computerCode,
        'p_category_code': incident.category.name,
        'p_description': incident.description,
      },
    );
    final receipt = Map<String, dynamic>.from(result as Map);
    final createdAt = DateTime.parse(receipt['created_at'] as String).toUtc();
    return incident.copyWith(
      id: receipt['id'] as String,
      createdAt: createdAt,
      updatedAt: createdAt,
      history: const [],
    );
  });

  Future<Incident> _maintain(
    String id,
    String action, {
    String? value,
    String? reason,
  }) => _request(() async {
    authService.requireSupport();
    await client.rpc(
      'scanuts_maintain_incident',
      params: {
        'p_incident_id': id,
        'p_action': action,
        'p_value': value,
        'p_reason': reason,
      },
    );
    return SupabaseDataCodec.incident(
      await client
          .from('incidents')
          .select(_incidentSelect)
          .eq('id', id)
          .single(),
    );
  });

  @override
  Future<Incident> updateIncident(
    Incident incident, {
    required String action,
    String? reason,
  }) => _maintain(
    incident.id,
    action,
    value: action == 'status' ? incident.status.name : null,
    reason: reason,
  );
  @override
  Future<Incident> recordComponentStatusChange({
    required Incident incident,
    required ComponentStatus status,
    required String reason,
  }) => _maintain(incident.id, 'component', value: status.name, reason: reason);
}
