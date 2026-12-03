import '../models/component_status.dart';
import '../models/equipment_component.dart';
import '../models/failure_category.dart';
import '../models/incident.dart';
import '../models/incident_history_entry.dart';
import '../models/incident_status.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import '../services/qr_code_service.dart';
import 'scan_uts_repository.dart';

/// In-memory data for development. It is intentionally marked as demo data;
/// changes disappear when the app process is restarted.
class DemoScanUtsRepository implements ScanUtsRepository {
  DemoScanUtsRepository() {
    final room = _buildDemoRoom();
    _rooms = [room];
    _incidents = [_buildDemoIncident(room)];
  }

  late List<Room> _rooms;
  late List<Incident> _incidents;

  @override
  Future<List<Room>> fetchRooms() async => List.unmodifiable(_rooms);

  @override
  Future<void> createRoom(Room room) async {
    _rooms = [..._rooms, room];
  }

  @override
  Future<List<Incident>> fetchIncidents() async =>
      List.unmodifiable(_incidents);

  @override
  Future<void> createIncident(Incident incident) async {
    _incidents = [incident, ..._incidents];
    _replaceComponentStatus(
      roomId: incident.roomId,
      workstationId: incident.workstationId,
      component: incident.component,
      status: ComponentStatus.issueReported,
    );
  }

  @override
  Future<void> updateIncident(Incident incident) async {
    _incidents = _incidents
        .map((item) => item.id == incident.id ? incident : item)
        .toList();
  }

  @override
  Future<void> recordComponentStatusChange({
    required Incident incident,
    required ComponentStatus status,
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
      code: 'LAB-A101',
      name: 'Sala A-101',
      qrToken: QrCodeService.createSecureToken(),
      firstRowTables: [
        RoomTable(
          id: 'a101-r1-t1',
          rowNumber: 1,
          number: 1,
          workstations: [
            issueWorkstation,
            Workstation(id: 'pc-1407', computerCode: '1407'),
          ],
        ),
        RoomTable(
          id: 'a101-r1-t2',
          rowNumber: 1,
          number: 2,
          workstations: [
            Workstation(id: 'pc-1408', computerCode: '1408'),
            Workstation(id: 'pc-1409', computerCode: '1409'),
          ],
        ),
      ],
      secondRowTables: [
        RoomTable(
          id: 'a101-r2-t1',
          rowNumber: 2,
          number: 1,
          workstations: [
            Workstation(id: 'pc-1410', computerCode: '1410'),
            Workstation(id: 'pc-1411', computerCode: '1411'),
          ],
        ),
        RoomTable(
          id: 'a101-r2-t2',
          rowNumber: 2,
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
      rowNumber: 1,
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
