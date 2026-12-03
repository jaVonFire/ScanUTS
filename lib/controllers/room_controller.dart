import 'package:flutter/foundation.dart';

import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import '../repositories/scan_uts_repository.dart';
import '../services/qr_code_service.dart';

class RoomController extends ChangeNotifier {
  RoomController(this._repository);

  final ScanUtsRepository _repository;
  List<Room> _rooms = const [];
  bool _isLoading = false;

  List<Room> get rooms => List.unmodifiable(_rooms);
  bool get isLoading => _isLoading;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _rooms = await _repository.fetchRooms();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => load();

  Room? roomById(String id) {
    for (final room in _rooms) {
      if (room.id == id) return room;
    }
    return null;
  }

  Future<Room> createRoom({
    required String code,
    required String name,
    required List<List<String>> firstRowComputerCodes,
    required List<List<String>> secondRowComputerCodes,
  }) async {
    final normalizedCode = code.trim().toUpperCase();
    final normalizedName = name.trim();
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(normalizedCode)) {
      throw ArgumentError('El código de sala debe usar solo letras y números.');
    }
    if (normalizedName.isEmpty) {
      throw ArgumentError('Escribe el nombre de la sala.');
    }
    if (firstRowComputerCodes.isEmpty || secondRowComputerCodes.isEmpty) {
      throw ArgumentError('La sala debe tener mesas en sus dos filas.');
    }
    if (_rooms.any((room) => room.code == normalizedCode)) {
      throw ArgumentError('Ya existe una sala con el código $normalizedCode.');
    }

    final allCodes = [
      for (final table in [...firstRowComputerCodes, ...secondRowComputerCodes])
        ...table.map((computerCode) => computerCode.trim()),
    ];
    if (allCodes.any(
      (computerCode) => !RegExp(r'^\d{4}$').hasMatch(computerCode),
    )) {
      throw ArgumentError('Cada computador necesita un código de 4 dígitos.');
    }
    if (allCodes.toSet().length != allCodes.length) {
      throw ArgumentError(
        'Los códigos de computador no se pueden repetir en la sala.',
      );
    }
    final existingComputerCodes = _rooms
        .expand((room) => room.allTables)
        .expand((table) => table.workstations)
        .map((workstation) => workstation.computerCode)
        .toSet();
    if (allCodes.any(existingComputerCodes.contains)) {
      throw ArgumentError(
        'Uno de esos códigos ya está registrado en otra sala.',
      );
    }

    List<RoomTable> buildRow(int rowNumber, List<List<String>> tableCodes) {
      return [
        for (var tableIndex = 0; tableIndex < tableCodes.length; tableIndex++)
          RoomTable(
            id: 'row-$rowNumber-table-${tableIndex + 1}',
            rowNumber: rowNumber,
            number: tableIndex + 1,
            workstations: [
              for (final computerCode in tableCodes[tableIndex])
                Workstation(
                  id: 'pc-${computerCode.trim()}',
                  computerCode: computerCode.trim(),
                ),
            ],
          ),
      ];
    }

    final roomToken = QrCodeService.createSecureToken();
    final room = Room(
      id: 'room-${roomToken.substring(0, 24)}',
      code: normalizedCode,
      name: normalizedName,
      qrToken: roomToken,
      firstRowTables: buildRow(1, firstRowComputerCodes),
      secondRowTables: buildRow(2, secondRowComputerCodes),
    );
    await _repository.createRoom(room);
    _rooms = await _repository.fetchRooms();
    notifyListeners();
    return room;
  }

  Room? roomFromQrPayload(String payload) {
    final token = QrCodeService.tokenFromPayload(payload);
    if (token == null) return null;
    for (final room in _rooms) {
      if (room.qrToken == token) return room;
    }
    return null;
  }
}
