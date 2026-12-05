import '../models/component_status.dart';
import '../models/incident.dart';
import '../models/room.dart';

class RepositoryException implements Exception {
  const RepositoryException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Data contract used by controllers. A remote implementation must update the
/// incident, component status, and history together in a database transaction.
abstract interface class ScanUtsRepository {
  Future<List<Room>> fetchRooms();

  Future<Room> createRoom(Room room);

  Future<Room> updateRoom(Room room);

  Future<Room> rotateRoomQr(String roomId);

  Future<Room?> fetchRoomByToken(String token);

  Future<List<Incident>> fetchIncidents();

  Future<Incident> createIncident(
    Incident incident, {
    required String roomToken,
  });

  Future<Incident> updateIncident(
    Incident incident, {
    required String action,
    String? reason,
  });

  Future<Incident> recordComponentStatusChange({
    required Incident incident,
    required ComponentStatus status,
    required String reason,
  });
}
