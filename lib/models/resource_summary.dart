import 'room.dart';

class ResourceFailure {
  const ResourceFailure({required this.roomName, required this.computerCode});
  final String roomName;
  final String computerCode;
}

/// One resource is one workstation. A quarantined component excludes its
/// workstation from active/failure totals; individual component states remain.
class ResourceSummary {
  ResourceSummary.fromRooms(List<Room> rooms) {
    for (final room in rooms) {
      for (final table in room.allTables) {
        for (final pc in table.workstations) {
          if (pc.isQuarantined) continue;
          activeCount++;
          if (pc.hasActiveFailure) {
            failures.add(
              ResourceFailure(
                roomName: room.name,
                computerCode: pc.computerCode,
              ),
            );
          }
        }
      }
    }
  }
  int activeCount = 0;
  final List<ResourceFailure> failures = [];
}
