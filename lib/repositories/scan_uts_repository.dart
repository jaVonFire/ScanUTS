import '../models/component_status.dart';
import '../models/incident.dart';
import '../models/room.dart';

/// Data contract used by controllers. A remote implementation must update the
/// incident, component status, and history together in a database transaction.
abstract interface class ScanUtsRepository {
  Future<List<Room>> fetchRooms();

  Future<void> createRoom(Room room);

  Future<List<Incident>> fetchIncidents();

  Future<void> createIncident(Incident incident);

  Future<void> updateIncident(Incident incident);

  Future<void> recordComponentStatusChange({
    required Incident incident,
    required ComponentStatus status,
  });
}
