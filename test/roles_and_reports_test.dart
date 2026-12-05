import 'package:flutter_test/flutter_test.dart';
import 'package:scan_uts/controllers/incident_controller.dart';
import 'package:scan_uts/controllers/room_controller.dart';
import 'package:scan_uts/models/app_user.dart';
import 'package:scan_uts/models/component_status.dart';
import 'package:scan_uts/models/equipment_component.dart';
import 'package:scan_uts/models/failure_category.dart';
import 'package:scan_uts/models/incident_status.dart';
import 'package:scan_uts/models/resource_summary.dart';
import 'package:scan_uts/models/user_role.dart';

import 'support/in_memory_scan_uts_repository.dart';

import 'package:scan_uts/services/auth_service.dart';
import 'package:scan_uts/utils/date_time_formatter.dart';

class _Auth implements AuthService {
  _Auth(this.assignedRole);
  UserRole assignedRole;
  @override
  AppUser? get currentUser => assignedRole == UserRole.guest
      ? null
      : AppUser(
          id: 'real-session-id',
          displayName: 'Responsable',
          email: 'role@example.test',
          role: assignedRole,
        );
  @override
  bool get isSupportSignedIn => assignedRole.canReviewIncidents;
  @override
  Future<void> signOut() async {
    assignedRole = UserRole.guest;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async => currentUser!;
}

void main() {
  test(
    'Bogota rendering is independent of the offset and crosses date boundaries',
    () {
      expect(
        formatDateTime(DateTime.parse('2026-12-05T00:18:59Z')),
        '04/12/2026 19:18 (Bogotá)',
      );
      expect(
        formatDateTime(DateTime.parse('2026-12-05T02:18:59+02:00')),
        '04/12/2026 19:18 (Bogotá)',
      );
      expect(
        formatDateTime(DateTime.utc(2026, 1, 1, 2, 7)),
        '31/12/2025 21:07 (Bogotá)',
      );
    },
  );

  test('Guest catalog only offers monitor, keyboard and mouse', () {
    expect(EquipmentComponent.guestReportComponents, [
      EquipmentComponent.monitor,
      EquipmentComponent.keyboard,
      EquipmentComponent.mouse,
    ]);
    expect(FailureCategory.forComponent(EquipmentComponent.monitor).length, 11);
    for (final component in [
      EquipmentComponent.keyboard,
      EquipmentComponent.mouse,
      EquipmentComponent.computer,
    ]) {
      expect(FailureCategory.forComponent(component).length, 9);
    }
  });

  test('Quarantine excludes the workstation and preserves other component states and audit actor', () async {
    final auth = _Auth(UserRole.technician);
    final repository = InMemoryScanUtsRepository();
    final rooms = RoomController(repository, authService: auth);
    final incidents = IncidentController(
      repository: repository,
      roomController: rooms,
      authService: auth,
    );
    addTearDown(rooms.dispose);
    addTearDown(incidents.dispose);
    await rooms.load();
    await incidents.load();
    final original = incidents.incidents.first;
    expect(ResourceSummary.fromRooms(rooms.rooms).activeCount, 6);
    expect(ResourceSummary.fromRooms(rooms.rooms).failures.length, 1);

    await incidents.escalateToAdministrator(
      original,
      reason: 'No responde después de la revisión',
    );
    expect(incidents.incidents.first.escalatedToAdministrator, isTrue);
    await incidents.setComponentStatus(
      original,
      ComponentStatus.quarantined,
      reason: 'Teclado sin reparación',
    );
    final pc = rooms.rooms.first.workstationById(original.workstationId)!;
    expect(
      pc.statusFor(EquipmentComponent.keyboard),
      ComponentStatus.quarantined,
    );
    expect(
      pc.statusFor(EquipmentComponent.monitor),
      ComponentStatus.operational,
    );
    expect(ResourceSummary.fromRooms(rooms.rooms).activeCount, 5);
    expect(ResourceSummary.fromRooms(rooms.rooms).failures, isEmpty);
    expect(incidents.incidents.first.escalatedToAdministrator, isFalse);
    expect(incidents.incidents.first.history.last.actorId, 'real-session-id');
    expect(incidents.incidents.first.history.last.actorRole, 'technician');
    expect(incidents.incidents.first.history.last.createdAt.isUtc, isTrue);

    await incidents.setComponentStatus(
      original,
      ComponentStatus.operational,
      reason: 'Teclado reemplazado y probado',
    );
    expect(ResourceSummary.fromRooms(rooms.rooms).activeCount, 6);
    expect(ResourceSummary.fromRooms(rooms.rooms).failures, isEmpty);
  });

  test('Role guards apply to controller methods, not just buttons', () async {
    final auth = _Auth(UserRole.technician);
    final repository = InMemoryScanUtsRepository();
    final rooms = RoomController(repository, authService: auth);
    final incidents = IncidentController(
      repository: repository,
      roomController: rooms,
      authService: auth,
    );
    addTearDown(rooms.dispose);
    addTearDown(incidents.dispose);
    await rooms.load();
    await incidents.load();
    await expectLater(
      rooms.regenerateRoomQr(rooms.rooms.first.id),
      throwsStateError,
    );
    await incidents.assignToCurrentUser(incidents.incidents.first);
    expect(incidents.incidents.first.assignedTechnicianId, 'real-session-id');
    await auth.signOut();
    await expectLater(
      incidents.updateStatus(
        incidents.incidents.first,
        IncidentStatus.resolved,
      ),
      throwsStateError,
    );
    await expectLater(
      incidents.setComponentStatus(
        incidents.incidents.first,
        ComponentStatus.quarantined,
        reason: 'Intento sin acceso',
      ),
      throwsStateError,
    );
  });

  test(
    'Guest cannot report quarantined hardware or internal CPU failures',
    () async {
      final auth = _Auth(UserRole.technician);
      final repository = InMemoryScanUtsRepository();
      final rooms = RoomController(repository, authService: auth);
      final incidents = IncidentController(
        repository: repository,
        roomController: rooms,
        authService: auth,
      );
      addTearDown(rooms.dispose);
      addTearDown(incidents.dispose);
      await rooms.load();
      await incidents.load();
      await incidents.setComponentStatus(
        incidents.incidents.first,
        ComponentStatus.quarantined,
        reason: 'No reparable',
      );
      await auth.signOut();
      final room = rooms.rooms.first;
      final table = room.firstColumnTables.first;
      final pc = table.workstations.first;
      await expectLater(
        incidents.createReport(
          room: room,
          table: table,
          workstation: pc,
          component: EquipmentComponent.keyboard,
          category: FailureCategory.keyboardDoesNotWork,
          description: '',
        ),
        throwsStateError,
      );
      await expectLater(
        incidents.createReport(
          room: room,
          table: table,
          workstation: pc,
          component: EquipmentComponent.computer,
          category: FailureCategory.computerDoesNotTurnOn,
          description: '',
        ),
        throwsStateError,
      );
      final saved = await incidents.createReport(
        room: room,
        table: table,
        workstation: pc,
        component: EquipmentComponent.monitor,
        category: FailureCategory.monitorNoSignal,
        description: 'Sin imagen',
      );
      expect(saved.createdAt.isUtc, isTrue);
      expect(
        rooms.rooms.first
            .workstationById(pc.id)!
            .statusFor(EquipmentComponent.keyboard),
        ComponentStatus.quarantined,
      );
    },
  );
}
