import 'equipment_component.dart';
import 'failure_category.dart';
import 'incident_history_entry.dart';
import 'incident_status.dart';

class Incident {
  const Incident({
    required this.id,
    required this.roomId,
    required this.roomCode,
    required this.roomName,
    required this.rowNumber,
    required this.tableNumber,
    required this.workstationId,
    required this.computerCode,
    required this.component,
    required this.category,
    required this.description,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
    required this.history,
    this.assignedTechnicianId,
    this.assignedTechnicianName,
  });

  final String id;
  final String roomId;
  final String roomCode;
  final String roomName;
  final int rowNumber;
  final int tableNumber;
  final String workstationId;
  final String computerCode;
  final EquipmentComponent component;
  final FailureCategory category;
  final String description;
  final DateTime createdAt;
  final DateTime updatedAt;
  final IncidentStatus status;
  final String? assignedTechnicianId;
  final String? assignedTechnicianName;
  final List<IncidentHistoryEntry> history;

  Incident copyWith({
    DateTime? updatedAt,
    IncidentStatus? status,
    String? assignedTechnicianId,
    String? assignedTechnicianName,
    List<IncidentHistoryEntry>? history,
  }) {
    return Incident(
      id: id,
      roomId: roomId,
      roomCode: roomCode,
      roomName: roomName,
      rowNumber: rowNumber,
      tableNumber: tableNumber,
      workstationId: workstationId,
      computerCode: computerCode,
      component: component,
      category: category,
      description: description,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      assignedTechnicianId: assignedTechnicianId ?? this.assignedTechnicianId,
      assignedTechnicianName:
          assignedTechnicianName ?? this.assignedTechnicianName,
      history: List.unmodifiable(history ?? this.history),
    );
  }
}
