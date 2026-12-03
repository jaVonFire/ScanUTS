import 'workstation.dart';

class RoomTable {
  RoomTable({
    required this.id,
    required this.rowNumber,
    required this.number,
    required List<Workstation> workstations,
  }) : workstations = List.unmodifiable(workstations) {
    if (workstations.length > 5) {
      throw ArgumentError('Una mesa admite como máximo 5 puestos.');
    }
  }

  final String id;
  final int rowNumber;
  final int number;
  final List<Workstation> workstations;

  RoomTable withWorkstation(Workstation workstation) {
    return RoomTable(
      id: id,
      rowNumber: rowNumber,
      number: number,
      workstations: workstations
          .map((item) => item.id == workstation.id ? workstation : item)
          .toList(),
    );
  }
}
