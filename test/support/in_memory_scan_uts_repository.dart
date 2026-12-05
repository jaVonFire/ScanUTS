import 'package:scan_uts/models/component_status.dart';
import 'package:scan_uts/models/equipment_component.dart';
import 'package:scan_uts/models/failure_category.dart';
import 'package:scan_uts/models/incident.dart';
import 'package:scan_uts/models/incident_history_entry.dart';
import 'package:scan_uts/models/incident_status.dart';
import 'package:scan_uts/models/room.dart';
import 'package:scan_uts/models/room_table.dart';
import 'package:scan_uts/models/workstation.dart';
import 'package:scan_uts/services/qr_code_service.dart';
import 'package:scan_uts/repositories/scan_uts_repository.dart';

/// In-memory data for development. It is intentionally marked as demo data;
/// changes disappear when the app process is restarted.
class InMemoryScanUtsRepository implements ScanUtsRepository {
  InMemoryScanUtsRepository() {
    final room = _buildDemoRoom();
    _rooms = [room];
    _incidents = [_buildDemoIncident(room)];
  }

  late List<Room> _rooms;
  late List<Incident> _incidents;

  @override
  Future<List<Room>> fetchRooms() async => List.unmodifiable(_rooms);

  @override
  Future<Room> createRoom(Room room) async {
    _rooms = [..._rooms, room];
    return room;
  }

  @override
  Future<Room> updateRoom(Room room) async {
    if (!_rooms.any((item) => item.id == room.id)) {
      throw StateError('No se encontró la sala que deseas actualizar.');
    }
    _rooms = _rooms.map((item) => item.id == room.id ? room : item).toList();
    return room;
  }

  @override
  Future<List<Incident>> fetchIncidents() async =>
      List.unmodifiable(_incidents);

  @override
  Future<Incident> createIncident(
    Incident incident, {
    required String roomToken,
  }) async {
    _incidents = [incident, ..._incidents];
    _replaceComponentStatus(
      roomId: incident.roomId,
      workstationId: incident.workstationId,
      component: incident.component,
      status: ComponentStatus.issueReported,
    );
    return incident;
  }

  @override
  Future<Incident> updateIncident(
    Incident incident, {
    required String action,
    String? reason,
  }) async {
    _incidents = _incidents
        .map((item) => item.id == incident.id ? incident : item)
        .toList();
    return incident;
  }

  @override
  Future<Incident> recordComponentStatusChange({
    required Incident incident,
    required ComponentStatus status,
    required String reason,
  }) async {
    _incidents = _incidents
        .map((item) => item.id == incident.id ? incident : item)
        .toList();
    _replaceComponentStatus(
      roomId: incident.roomId,
      workstationId: incident.workstationId,
      component: incident.component,
      status: status,
    );
    return incident;
  }

  @override
  Future<Room> rotateRoomQr(String roomId) => updateRoom(
    _rooms
        .firstWhere((r) => r.id == roomId)
        .withQrToken(QrCodeService.createSecureToken()),
  );

  @override
  Future<Room?> fetchRoomByToken(String token) async {
    for (final room in _rooms) {
      if (room.qrToken == token) return room;
    }
    return null;
  }

  void _replaceComponentStatus({
    required String roomId,
    required String workstationId,
    required EquipmentComponent component,
    required ComponentStatus status,
  }) {
    _rooms = _rooms
        .map(
          (room) => room.id == roomId
              ? room.withComponentStatus(workstationId, component, status)
              : room,
        )
        .toList();
  }

  Room _buildDemoRoom() {
    final issueWorkstation = Workstation(
      id: 'pc-1406',
      computerCode: '1406',
      componentStatuses: {
        for (final component in EquipmentComponent.values)
          component: component == EquipmentComponent.keyboard
              ? ComponentStatus.issueReported
              : ComponentStatus.operational,
      },
    );

    return Room(
      id: 'room-lab-a101',
      code: 'A101',
      name: 'Sala A-101',
      qrToken: QrCodeService.createSecureToken(),
      firstColumnTables: [
        RoomTable(
          id: 'a101-c1-t1',
          columnNumber: 1,
          number: 1,
          workstations: [
            issueWorkstation,
            Workstation(id: 'pc-1407', computerCode: '1407'),
          ],
        ),
        RoomTable(
          id: 'a101-c1-t2',
          columnNumber: 1,
          number: 2,
          workstations: [
            Workstation(id: 'pc-1408', computerCode: '1408'),
            Workstation(id: 'pc-1409', computerCode: '1409'),
          ],
        ),
      ],
      secondColumnTables: [
        RoomTable(
          id: 'a101-c2-t1',
          columnNumber: 2,
          number: 1,
          workstations: [
            Workstation(id: 'pc-1410', computerCode: '1410'),
            Workstation(id: 'pc-1411', computerCode: '1411'),
          ],
        ),
        RoomTable(
          id: 'a101-c2-t2',
          columnNumber: 2,
          number: 2,
          workstations: const [],
        ),
      ],
    );
  }

  Incident _buildDemoIncident(Room room) {
    final createdAt = DateTime.now().subtract(const Duration(minutes: 18));
    return Incident(
      id: 'INC-DEMO-1406',
      roomId: room.id,
      roomCode: room.code,
      roomName: room.name,
      columnNumber: 1,
      tableNumber: 1,
      workstationId: 'pc-1406',
      computerCode: '1406',
      component: EquipmentComponent.keyboard,
      category: FailureCategory.keyboardSomeKeysFail,
      description: 'Algunas teclas no responden.',
      createdAt: createdAt,
      updatedAt: createdAt,
      status: IncidentStatus.reported,
      history: [
        IncidentHistoryEntry(action: 'Reporte creado', createdAt: createdAt),
      ],
    );
  }
}
