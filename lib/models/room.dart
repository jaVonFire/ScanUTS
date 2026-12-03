import 'component_status.dart';
import 'equipment_component.dart';
import 'room_table.dart';
import 'workstation.dart';

class Room {
  Room({
    required this.id,
    required this.code,
    required this.name,
    required this.qrToken,
    required List<RoomTable> firstRowTables,
    required List<RoomTable> secondRowTables,
  }) : firstRowTables = List.unmodifiable(firstRowTables),
       secondRowTables = List.unmodifiable(secondRowTables);

  final String id;
  final String code;
  final String name;
  final String qrToken;
  final List<RoomTable> firstRowTables;
  final List<RoomTable> secondRowTables;

  List<RoomTable> get allTables => [...firstRowTables, ...secondRowTables];

  Workstation? workstationById(String workstationId) {
    for (final table in allTables) {
      for (final workstation in table.workstations) {
        if (workstation.id == workstationId) return workstation;
      }
    }
    return null;
  }

  Room withComponentStatus(
    String workstationId,
    EquipmentComponent component,
    ComponentStatus status,
  ) {
    RoomTable updateTable(RoomTable table) {
      Workstation? target;
      for (final workstation in table.workstations) {
        if (workstation.id == workstationId) {
          target = workstation;
          break;
        }
      }
      if (target == null) return table;
      return table.withWorkstation(
        target.withComponentStatus(component, status),
      );
    }

    return Room(
      id: id,
      code: code,
      name: name,
      qrToken: qrToken,
      firstRowTables: firstRowTables.map(updateTable).toList(),
      secondRowTables: secondRowTables.map(updateTable).toList(),
    );
  }
}
