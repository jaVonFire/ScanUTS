import '../models/component_status.dart';
import '../models/equipment_component.dart';
import '../models/failure_category.dart';
import '../models/incident.dart';
import '../models/incident_history_entry.dart';
import '../models/incident_status.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';

abstract final class SupabaseDataCodec {
  static List<Map<String, dynamic>> rows(dynamic value) =>
      (value as List? ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

  static Room room(Map<String, dynamic> data, {String? token}) {
    final tables = rows(data['room_tables'] ?? data['tables']);
    final qr = data['room_qr_tokens'];
    final qrToken =
        token ??
        (qr is Map
            ? qr['token'] as String?
            : rows(qr).firstOrNull?['token'] as String?) ??
        '';
    List<RoomTable> row(int number) =>
        tables.where((item) => item['row_number'] == number).map((item) {
          final pcs = rows(item['workstations']);
          pcs.sort(
            (a, b) =>
                (a['seat_number'] as int).compareTo(b['seat_number'] as int),
          );
          return RoomTable(
            id: item['id'] as String,
            columnNumber: number,
            number: item['table_number'] as int,
            workstations: pcs.map((pc) {
              final states = <EquipmentComponent, ComponentStatus>{};
              if (pc['component_statuses'] case final Map publicStates) {
                for (final entry in publicStates.entries) {
                  states[EquipmentComponent.values.byName(
                    entry.key as String,
                  )] = ComponentStatus.values.byName(
                    entry.value as String,
                  );
                }
              } else {
                for (final state in rows(pc['workstation_components'])) {
                  states[EquipmentComponent.values.byName(
                    state['component'] as String,
                  )] = ComponentStatus.values.byName(
                    state['status'] as String,
                  );
                }
              }
              return Workstation(
                id: pc['id'] as String,
                computerCode: pc['computer_code'] as String,
                componentStatuses: states,
              );
            }).toList(),
          );
        }).toList()..sort((a, b) => a.number.compareTo(b.number));
    return Room(
      id: data['id'] as String,
      code: data['code'] as String,
      name: data['name'] as String,
      qrToken: qrToken,
      revision: data['revision'] as int? ?? 0,
      firstColumnTables: row(1),
      secondColumnTables: row(2),
    );
  }

  static Incident incident(Map<String, dynamic> data) {
    final history =
        rows(data['incident_history'])
            .map(
              (entry) => IncidentHistoryEntry(
                action:
                    '${entry['action']}${entry['reason'] == null ? '' : ': ${entry['reason']}'}',
                createdAt: DateTime.parse(entry['created_at'] as String)
                    .toUtc(),
                actorId: entry['actor_id'] as String?,
                actorName: entry['actor_name'] as String?,
                actorRole: entry['actor_role'] as String?,
              ),
            )
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return Incident(
      id: data['id'] as String,
      roomId: data['room_id'] as String,
      roomCode: data['room_code'] as String,
      roomName: data['room_name'] as String,
      columnNumber: data['row_number'] as int,
      tableNumber: data['table_number'] as int,
      workstationId: data['workstation_id'] as String,
      computerCode: data['computer_code'] as String,
      component: EquipmentComponent.values.byName(data['component'] as String),
      category: FailureCategory.values.byName(data['category_code'] as String),
      description: data['description'] as String,
      createdAt: DateTime.parse(data['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(data['updated_at'] as String).toUtc(),
      status: IncidentStatus.values.byName(data['status'] as String),
      assignedTechnicianId: data['assigned_technician_id'] as String?,
      assignedTechnicianName:
          (data['assigned_technician'] as Map?)?['display_name'] as String?,
      escalatedToAdministrator:
          data['escalated_to_administrator'] as bool? ?? false,
      history: history,
    );
  }

  static Map<String, dynamic> roomDefinition(Room room) => {
    'code': room.code,
    'name': room.name,
    'revision': room.revision,
    'tables': [
      for (final table in room.allTables)
        {
          'id': _uuid(table.id),
          'row_number': table.columnNumber,
          'table_number': table.number,
          'workstations': [
            for (var seat = 0; seat < table.workstations.length; seat++)
              {
                'id': _uuid(table.workstations[seat].id),
                'seat_number': seat + 1,
                'computer_code': table.workstations[seat].computerCode,
              },
          ],
        },
    ],
  };

  static String? _uuid(String value) =>
      RegExp(r'^[0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$')
          .hasMatch(value)
      ? value
      : null;
}
