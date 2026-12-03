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
import 'room_controller.dart';

class IncidentController extends ChangeNotifier {
  IncidentController({required this.repository, required this.roomController});

  final ScanUtsRepository repository;
  final RoomController roomController;
  List<Incident> _incidents = const [];
  bool _isLoading = false;

  List<Incident> get incidents => List.unmodifiable(_incidents);
  bool get isLoading => _isLoading;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _incidents = await repository.fetchIncidents();
    } finally {
      _isLoading = false;
      notifyListeners();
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
    if (!RegExp(r'^\d{4}$').hasMatch(workstation.computerCode)) {
      throw ArgumentError('El computador debe tener un código de 4 dígitos.');
    }
    if (category.component != component) {
      throw ArgumentError('La categoría no corresponde al componente.');
    }
    if (description.trim().length > 500) {
      throw ArgumentError('La descripción no puede superar 500 caracteres.');
    }

    final now = DateTime.now();
    final incident = Incident(
      id: _newIncidentId(),
      roomId: room.id,
      roomCode: room.code,
      roomName: room.name,
      rowNumber: table.rowNumber,
      tableNumber: table.number,
      workstationId: workstation.id,
      computerCode: workstation.computerCode,
      component: component,
      category: category,
      description: description.trim(),
      createdAt: now,
      updatedAt: now,
      status: IncidentStatus.reported,
      history: [IncidentHistoryEntry(action: 'Reporte creado', createdAt: now)],
    );

    await repository.createIncident(incident);
    await roomController.refresh();
    _incidents = [incident, ..._incidents];
    notifyListeners();
    return incident;
  }

  Future<void> assignToDemoTechnician(Incident incident) async {
    if (incident.status == IncidentStatus.closed) {
      throw StateError('No se puede asignar una incidencia cerrada.');
    }
    final now = DateTime.now();
    await _save(
      incident.copyWith(
        status: IncidentStatus.assigned,
        assignedTechnicianId: 'technician-demo',
        assignedTechnicianName: 'Técnico de demostración',
        updatedAt: now,
        history: [
          ...incident.history,
          IncidentHistoryEntry(
            action: 'Asignada a Técnico de demostración',
            actorName: 'Técnico de demostración',
            createdAt: now,
          ),
        ],
      ),
    );
  }

  Future<void> updateStatus(Incident incident, IncidentStatus status) async {
    if (incident.status == IncidentStatus.closed &&
        status != IncidentStatus.closed) {
      throw StateError('Una incidencia cerrada no se puede reabrir aquí.');
    }
    if (incident.status == status) return;

    final now = DateTime.now();
    await _save(
      incident.copyWith(
        status: status,
        updatedAt: now,
        history: [
          ...incident.history,
          IncidentHistoryEntry(
            action: 'Estado actualizado a ${status.label.toLowerCase()}',
            actorName: 'Técnico de demostración',
            createdAt: now,
          ),
        ],
      ),
    );
  }

  Future<void> setComponentStatus(
    Incident incident,
    ComponentStatus status,
  ) async {
    final room = roomController.roomById(incident.roomId);
    if (room == null) throw StateError('No se encontró la sala del reporte.');

    final now = DateTime.now();
    final action = switch (status) {
      ComponentStatus.operational => 'Componente reactivado',
      ComponentStatus.issueReported => 'Componente marcado con falla',
      ComponentStatus.underReview => 'Componente puesto en revisión',
      ComponentStatus.outOfService => 'Componente dado de baja temporal',
    };
    final updatedIncident = incident.copyWith(
      updatedAt: now,
      history: [
        ...incident.history,
        IncidentHistoryEntry(
          action: action,
          actorName: 'Técnico de demostración',
          createdAt: now,
        ),
      ],
    );
    await repository.recordComponentStatusChange(
      incident: updatedIncident,
      status: status,
    );
    await roomController.refresh();
    _replaceIncident(updatedIncident);
  }

  Incident? incidentById(String id) {
    for (final incident in _incidents) {
      if (incident.id == id) return incident;
    }
    return null;
  }

  Future<void> _save(Incident updated) async {
    await repository.updateIncident(updated);
    _replaceIncident(updated);
  }

  void _replaceIncident(Incident updated) {
    _incidents = _incidents
        .map((incident) => incident.id == updated.id ? updated : incident)
        .toList();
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
