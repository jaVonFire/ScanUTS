import 'workstation.dart';

class RoomTable {
  RoomTable({
    required this.id,
    required this.columnNumber,
    required this.number,
    required List<Workstation> workstations,
  }) : workstations = List.unmodifiable(workstations) {
    if (workstations.length > 5) {
      throw ArgumentError('Una mesa admite como máximo 5 puestos.');
    }
  }

  final String id;
  final int columnNumber;
  final int number;
  final List<Workstation> workstations;

  RoomTable withWorkstation(Workstation workstation) {
    if (!workstations.any((item) => item.id == workstation.id)) {
      throw StateError('No se encontró el puesto que deseas editar.');
    }
    return RoomTable(
      id: id,
      columnNumber: columnNumber,
      number: number,
      workstations: workstations
          .map((item) => item.id == workstation.id ? workstation : item)
          .toList(),
    );
  }

  RoomTable withAddedWorkstation(Workstation workstation) {
    return RoomTable(
      id: id,
      columnNumber: columnNumber,
      number: number,
      workstations: [...workstations, workstation],
    );
  }

  RoomTable withoutWorkstation(String workstationId) {
    if (!workstations.any((item) => item.id == workstationId)) {
      throw StateError('No se encontró el puesto que deseas eliminar.');
    }
    return RoomTable(
      id: id,
      columnNumber: columnNumber,
      number: number,
      workstations: workstations
          .where((item) => item.id != workstationId)
          .toList(),
    );
  }
}
