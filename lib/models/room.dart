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
    this.revision = 0,
    required List<RoomTable> firstColumnTables,
    required List<RoomTable> secondColumnTables,
  }) : firstColumnTables = List.unmodifiable(firstColumnTables),
       secondColumnTables = List.unmodifiable(secondColumnTables);

  final String id;
  final String code;
  final String name;
  final String qrToken;
  final int revision;
  final List<RoomTable> firstColumnTables;
  final List<RoomTable> secondColumnTables;

  List<RoomTable> get allTables => [
    ...firstColumnTables,
    ...secondColumnTables,
  ];

  Room withQrToken(String token) {
    return Room(
      id: id,
      code: code,
      name: name,
      qrToken: token,
      revision: revision,
      firstColumnTables: firstColumnTables,
      secondColumnTables: secondColumnTables,
    );
  }

  Workstation? workstationById(String workstationId) {
    for (final table in allTables) {
      for (final workstation in table.workstations) {
        if (workstation.id == workstationId) return workstation;
      }
    }
    return null;
  }

  Room withAddedWorkstation(String tableId, Workstation workstation) {
    return _withUpdatedTable(
      tableId,
      (table) => table.withAddedWorkstation(workstation),
    );
  }

  Room withUpdatedWorkstation(String tableId, Workstation workstation) {
    return _withUpdatedTable(
      tableId,
      (table) => table.withWorkstation(workstation),
    );
  }

  Room withoutWorkstation(String tableId, String workstationId) {
    return _withUpdatedTable(
      tableId,
      (table) => table.withoutWorkstation(workstationId),
    );
  }

  Room _withUpdatedTable(
    String tableId,
    RoomTable Function(RoomTable table) update,
  ) {
    if (!allTables.any((table) => table.id == tableId)) {
      throw StateError('No se encontró la mesa seleccionada.');
    }
    List<RoomTable> updateTables(List<RoomTable> tables) => [
      for (final table in tables)
        if (table.id == tableId) update(table) else table,
    ];
    return Room(
      id: id,
      code: code,
      name: name,
      qrToken: qrToken,
      revision: revision,
      firstColumnTables: updateTables(firstColumnTables),
      secondColumnTables: updateTables(secondColumnTables),
    );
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
      revision: revision,
      firstColumnTables: firstColumnTables.map(updateTable).toList(),
      secondColumnTables: secondColumnTables.map(updateTable).toList(),
    );
  }
}
