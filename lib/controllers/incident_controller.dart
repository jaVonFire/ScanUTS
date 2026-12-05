import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/component_status.dart';
import '../models/equipment_component.dart';
import '../models/failure_category.dart';
import '../models/incident.dart';
import '../models/incident_history_entry.dart';
import '../models/incident_status.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import '../repositories/scan_uts_repository.dart';
import '../services/auth_service.dart';
import '../models/app_user.dart';
import 'room_controller.dart';

class IncidentController extends ChangeNotifier {
  IncidentController({
    required this.repository,
    required this.roomController,
    this.authService,
  });

  final AuthService? authService;

  AppUser _requireSupport() {
    final auth = authService;
    if (auth == null) throw StateError('Se requiere una sesión de soporte.');
    return auth.requireSupport();
  }

  IncidentHistoryEntry _entry(String action, AppUser actor) =>
      IncidentHistoryEntry(
        action: action,
        createdAt: DateTime.now().toUtc(),
        actorName: actor.displayName,
        actorId: actor.id,
        actorRole: actor.role.name,
      );

  Incident _current(Incident incident) =>
      incidentById(incident.id) ??
      (throw StateError('No se encontró la incidencia.'));

  final ScanUtsRepository repository;
  final RoomController roomController;
  List<Incident> _incidents = const [];
  bool _isLoading = false;
  int _loadGeneration = 0;
  String? _loadError;

  List<Incident> get incidents => List.unmodifiable(_incidents);
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  Future<void> load({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    _isLoading = showLoading;
    _loadError = null;
    notifyListeners();
    try {
      final incidents = await repository.fetchIncidents();
      if (generation != _loadGeneration) return;
      _incidents = incidents;
    } catch (error) {
      if (generation != _loadGeneration) return;
      _loadError = error is RepositoryException
          ? error.message
          : 'No se pudieron cargar las incidencias. Intenta de nuevo.';
    } finally {
      if (generation == _loadGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<Incident> createReport({
    required Room room,
    required RoomTable table,
    required Workstation workstation,
    required EquipmentComponent component,
    required FailureCategory category,
    required String description,
  }) async {
    if (!EquipmentComponent.guestReportComponents.contains(component) &&
        !(authService?.canReviewIncidents ?? false)) {
      throw StateError(
        'Los invitados solo pueden reportar Monitor, Teclado o Mouse.',
      );
    }
    if (!RegExp(r'^\d{4}$').hasMatch(workstation.computerCode)) {
      throw ArgumentError('El computador debe tener un código de 4 dígitos.');
    }
    if (category.component != component) {
      throw ArgumentError('La categoría no corresponde al componente.');
    }
    if (category.name.endsWith('OtherHardware') && description.trim().isEmpty) {
      throw ArgumentError('Describe la falla para esta categoría.');
    }
    if (description.trim().length > 500) {
      throw ArgumentError('La descripción no puede superar 500 caracteres.');
    }

    final currentRoom = roomController.roomById(room.id);
    final currentPc = currentRoom?.workstationById(workstation.id);
    if (currentPc == null ||
        !currentRoom!.allTables.any(
          (item) =>
              item.id == table.id &&
              item.workstations.any((pc) => pc.id == workstation.id),
        )) {
      throw StateError(
        'El puesto no pertenece a la sala y mesa seleccionadas.',
      );
    }
    if (currentPc.statusFor(component) == ComponentStatus.quarantined) {
      throw StateError(
        'Este componente está en cuarentena y no admite reportes nuevos.',
      );
    }
    final now = DateTime.now().toUtc();
    final incident = Incident(
      id: _newIncidentId(),
      roomId: room.id,
      roomCode: currentRoom.code,
      roomName: currentRoom.name,
      columnNumber: table.columnNumber,
      tableNumber: table.number,
      workstationId: workstation.id,
      computerCode: currentPc.computerCode,
      component: component,
      category: category,
      description: description.trim(),
      createdAt: now,
      updatedAt: now,
      status: IncidentStatus.reported,
      history: [IncidentHistoryEntry(action: 'Reporte creado', createdAt: now)],
    );

    final saved = await repository.createIncident(
      incident,
      roomToken: currentRoom.qrToken,
    );
    await roomController.refresh();
    _incidents = [saved, ..._incidents];
    notifyListeners();
    return saved;
  }

  Future<void> assignToCurrentUser(Incident incident) async {
    final actor = _requireSupport();
    incident = _current(incident);
    if (incident.status == IncidentStatus.closed) {
      throw StateError('No se puede asignar una incidencia cerrada.');
    }
    final now = DateTime.now().toUtc();
    await _save(
      incident.copyWith(
        status: IncidentStatus.assigned,
        assignedTechnicianId: actor.id,
        assignedTechnicianName: actor.displayName,
        updatedAt: now,
        history: [
          ...incident.history,
          IncidentHistoryEntry(
            action: 'Asignada a ${actor.displayName}',
            actorName: actor.displayName,
            actorId: actor.id,
            actorRole: actor.role.name,
            createdAt: now,
          ),
        ],
      ),
      action: 'assign',
    );
  }

  Future<void> updateStatus(Incident incident, IncidentStatus status) async {
    final actor = _requireSupport();
    incident = _current(incident);
    if (incident.status == IncidentStatus.closed &&
        status != IncidentStatus.closed) {
      throw StateError('Una incidencia cerrada no se puede reabrir aquí.');
    }
    if (incident.status == status) return;

    final now = DateTime.now().toUtc();
    await _save(
      incident.copyWith(
        status: status,
        updatedAt: now,
        history: [
          ...incident.history,
          IncidentHistoryEntry(
            action: 'Estado actualizado a ${status.label.toLowerCase()}',
            actorName: actor.displayName,
            actorId: actor.id,
            actorRole: actor.role.name,
            createdAt: now,
          ),
        ],
      ),
      action: 'status',
    );
  }

  Future<void> setComponentStatus(
    Incident incident,
    ComponentStatus status, {
    required String reason,
  }) async {
    final actor = _requireSupport();
    incident = _current(incident);
    if (reason.trim().isEmpty || reason.trim().length > 500) {
      throw ArgumentError('Escribe un motivo de entre 1 y 500 caracteres.');
    }
    final room = roomController.roomById(incident.roomId);
    if (room == null) throw StateError('No se encontró la sala del reporte.');
    final pc = room.workstationById(incident.workstationId);
    if (pc == null) throw StateError('No se encontró el puesto del reporte.');
    if (pc.statusFor(incident.component) == status) return;

    final now = DateTime.now().toUtc();
    final action = switch (status) {
      ComponentStatus.operational => 'Componente reactivado',
      ComponentStatus.issueReported => 'Componente marcado con falla',
      ComponentStatus.underReview => 'Componente puesto en revisión',
      ComponentStatus.quarantined => 'Componente puesto en cuarentena',
    };
    final updatedIncident = incident.copyWith(
      escalatedToAdministrator: status == ComponentStatus.quarantined
          ? false
          : incident.escalatedToAdministrator,
      updatedAt: now,
      history: [
        ...incident.history,
        IncidentHistoryEntry(
          action: '$action: ${reason.trim()}',
          actorName: actor.displayName,
          actorId: actor.id,
          actorRole: actor.role.name,
          createdAt: now,
        ),
      ],
    );
    final saved = await repository.recordComponentStatusChange(
      incident: updatedIncident,
      status: status,
      reason: reason,
    );
    await roomController.refresh();
    _replaceIncident(saved);
  }

  Future<void> escalateToAdministrator(
    Incident incident, {
    required String reason,
  }) async {
    final actor = _requireSupport();
    incident = _current(incident);
    if (reason.trim().isEmpty || reason.trim().length > 500) {
      throw ArgumentError('Escribe un motivo de entre 1 y 500 caracteres.');
    }
    if (incident.status == IncidentStatus.closed ||
        incident.status == IncidentStatus.resolved) {
      throw StateError('Solo se pueden escalar reportes pendientes.');
    }
    if (incident.escalatedToAdministrator) return;
    await _save(
      incident.copyWith(
        escalatedToAdministrator: true,
        updatedAt: DateTime.now().toUtc(),
        history: [
          ...incident.history,
          _entry('Escalada al administrador: ${reason.trim()}', actor),
        ],
      ),
      action: 'escalate',
      reason: reason,
    );
  }

  Incident? incidentById(String id) {
    for (final incident in _incidents) {
      if (incident.id == id) return incident;
    }
    return null;
  }

  Future<void> _save(
    Incident updated, {
    required String action,
    String? reason,
  }) async {
    final saved = await repository.updateIncident(
      updated,
      action: action,
      reason: reason,
    );
    _replaceIncident(saved);
  }

  void _replaceIncident(Incident updated) {
    _incidents = _incidents
        .map((incident) => incident.id == updated.id ? updated : incident)
        .toList();
    notifyListeners();
  }

  void clear() {
    _loadGeneration++;
    _incidents = const [];
    _loadError = null;
    _isLoading = false;
    notifyListeners();
  }

  String _newIncidentId() {
    final random = Random.secure();
    final suffix = List<int>.generate(4, (_) => random.nextInt(256))
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
    return 'INC-${DateTime.now().millisecondsSinceEpoch}-$suffix';
  }
}
