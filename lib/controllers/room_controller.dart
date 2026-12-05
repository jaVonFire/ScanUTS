import 'package:flutter/foundation.dart';

import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import '../repositories/scan_uts_repository.dart';
import '../services/qr_code_service.dart';
import '../services/auth_service.dart';

class RoomController extends ChangeNotifier {
  RoomController(this._repository, {this.authService});

  final AuthService? authService;
  void _requireAdministrator() {
    final auth = authService;
    if (auth == null) throw StateError('Se requiere el rol Administrador.');
    auth.requireAdministrator();
  }

  final ScanUtsRepository _repository;
  List<Room> _rooms = const [];
  bool _isLoading = false;
  int _loadGeneration = 0;
  String? _loadError;

  List<Room> get rooms => List.unmodifiable(_rooms);
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  Future<void> load({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    _isLoading = showLoading;
    _loadError = null;
    notifyListeners();
    try {
      final rooms = await _repository.fetchRooms();
      if (generation != _loadGeneration) return;
      _rooms = rooms;
    } catch (error) {
      if (generation != _loadGeneration) return;
      _loadError = error is RepositoryException
          ? error.message
          : 'No se pudieron cargar las salas. Intenta de nuevo.';
    } finally {
      if (generation == _loadGeneration) {
        _isLoading = false;
        notifyListeners();
      }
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
    required List<List<String>> firstColumnComputerCodes,
    required List<List<String>> secondColumnComputerCodes,
  }) async {
    _requireAdministrator();
    final normalizedCode = code.trim().toUpperCase();
    final normalizedName = name.trim();
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(normalizedCode)) {
      throw ArgumentError('El código de sala debe usar solo letras y números.');
    }
    if (normalizedName.isEmpty) {
      throw ArgumentError('Escribe el nombre de la sala.');
    }
    if (firstColumnComputerCodes.isEmpty || secondColumnComputerCodes.isEmpty) {
      throw ArgumentError('La sala debe tener mesas en sus dos filas.');
    }
    if ([
      ...firstColumnComputerCodes,
      ...secondColumnComputerCodes,
    ].any((table) => table.length > 5)) {
      throw ArgumentError('Cada mesa puede tener como máximo 5 puestos.');
    }
    if (_rooms.any((room) => room.code == normalizedCode)) {
      throw ArgumentError('Ya existe una sala con el código $normalizedCode.');
    }

    final allCodes = [
      for (final table in [
        ...firstColumnComputerCodes,
        ...secondColumnComputerCodes,
      ])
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

    final roomToken = QrCodeService.createSecureToken();
    final roomId = 'room-${QrCodeService.createSecureToken().substring(0, 24)}';

    List<RoomTable> buildRow(int columnNumber, List<List<String>> tableCodes) {
      return [
        for (var tableIndex = 0; tableIndex < tableCodes.length; tableIndex++)
          RoomTable(
            id: '$roomId-row-$columnNumber-table-${tableIndex + 1}',
            columnNumber: columnNumber,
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

    final room = Room(
      id: roomId,
      code: normalizedCode,
      name: normalizedName,
      qrToken: roomToken,
      firstColumnTables: buildRow(1, firstColumnComputerCodes),
      secondColumnTables: buildRow(2, secondColumnComputerCodes),
    );
    final saved = await _repository.createRoom(room);
    _rooms = await _repository.fetchRooms();
    notifyListeners();
    return saved;
  }

  Future<Room> updateRoomDefinition({
    required Room room,
    required String code,
    required String name,
    required List<List<String>> firstRowComputerCodes,
    required List<List<String>> secondRowComputerCodes,
  }) async {
    _requireAdministrator();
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
    if ([
      ...firstRowComputerCodes,
      ...secondRowComputerCodes,
    ].any((table) => table.length > 5)) {
      throw ArgumentError('Cada mesa puede tener como máximo 5 puestos.');
    }
    if (_rooms.any(
      (item) => item.id != room.id && item.code == normalizedCode,
    )) {
      throw ArgumentError('Ya existe una sala con el código $normalizedCode.');
    }
    final codes = [
      for (final table in [...firstRowComputerCodes, ...secondRowComputerCodes])
        ...table.map((value) => value.trim()),
    ];
    if (codes.any((value) => !RegExp(r'^\d{4}$').hasMatch(value))) {
      throw ArgumentError('Cada computador necesita un código de 4 dígitos.');
    }
    if (codes.toSet().length != codes.length) {
      throw ArgumentError('Los códigos de computador no se pueden repetir.');
    }
    final otherCodes = _rooms
        .where((item) => item.id != room.id)
        .expand((item) => item.allTables)
        .expand((table) => table.workstations)
        .map((workstation) => workstation.computerCode)
        .toSet();
    if (codes.any(otherCodes.contains)) {
      throw ArgumentError(
        'Uno de esos códigos ya está registrado en otra sala.',
      );
    }

    List<RoomTable> buildRow(
      int rowNumber,
      List<List<String>> rowCodes,
      List<RoomTable> oldTables,
    ) => [
      for (var tableIndex = 0; tableIndex < rowCodes.length; tableIndex++)
        RoomTable(
          id: tableIndex < oldTables.length
              ? oldTables[tableIndex].id
              : '${room.id}-row-$rowNumber-table-${tableIndex + 1}',
          columnNumber: rowNumber,
          number: tableIndex + 1,
          workstations: [
            for (var seat = 0; seat < rowCodes[tableIndex].length; seat++)
              if (tableIndex < oldTables.length &&
                  seat < oldTables[tableIndex].workstations.length)
                oldTables[tableIndex].workstations[seat].withComputerCode(
                  rowCodes[tableIndex][seat].trim(),
                )
              else
                Workstation(
                  id: 'pc-${QrCodeService.createSecureToken().substring(0, 20)}',
                  computerCode: rowCodes[tableIndex][seat].trim(),
                ),
          ],
        ),
    ];

    final updated = Room(
      id: room.id,
      code: normalizedCode,
      name: normalizedName,
      qrToken: room.qrToken,
      revision: room.revision,
      firstColumnTables: buildRow(
        1,
        firstRowComputerCodes,
        room.firstColumnTables,
      ),
      secondColumnTables: buildRow(
        2,
        secondRowComputerCodes,
        room.secondColumnTables,
      ),
    );
    return _storeRoom(updated);
  }

  Future<void> addWorkstation({
    required String roomId,
    required String tableId,
    required String computerCode,
  }) async {
    _requireAdministrator();
    final room = _requireRoom(roomId);
    final normalizedCode = computerCode.trim();
    _validateComputerCode(normalizedCode);
    final workstation = Workstation(
      id: 'pc-${QrCodeService.createSecureToken().substring(0, 20)}',
      computerCode: normalizedCode,
    );
    await _storeRoom(room.withAddedWorkstation(tableId, workstation));
  }

  Future<void> updateWorkstationCode({
    required String roomId,
    required String tableId,
    required String workstationId,
    required String computerCode,
  }) async {
    _requireAdministrator();
    final room = _requireRoom(roomId);
    final existing = room.workstationById(workstationId);
    if (existing == null) {
      throw StateError('No se encontró el puesto que deseas editar.');
    }
    final normalizedCode = computerCode.trim();
    _validateComputerCode(normalizedCode, exceptWorkstationId: workstationId);
    await _storeRoom(
      room.withUpdatedWorkstation(
        tableId,
        existing.withComputerCode(normalizedCode),
      ),
    );
  }

  Future<void> removeWorkstation({
    required String roomId,
    required String tableId,
    required String workstationId,
  }) async {
    _requireAdministrator();
    final room = _requireRoom(roomId);
    if (room.workstationById(workstationId) == null) {
      throw StateError('No se encontró el puesto que deseas eliminar.');
    }
    await _storeRoom(room.withoutWorkstation(tableId, workstationId));
  }

  Future<Room> regenerateRoomQr(String roomId) async {
    _requireAdministrator();
    final updated = await _repository.rotateRoomQr(roomId);
    await load();
    return updated;
  }

  Room _requireRoom(String roomId) {
    final room = roomById(roomId);
    if (room == null) throw StateError('No se encontró la sala seleccionada.');
    return room;
  }

  void _validateComputerCode(String code, {String? exceptWorkstationId}) {
    if (!RegExp(r'^\d{4}$').hasMatch(code)) {
      throw ArgumentError('El código del computador debe tener 4 dígitos.');
    }
    final duplicate = _rooms
        .expand((room) => room.allTables)
        .expand((table) => table.workstations)
        .any(
          (workstation) =>
              workstation.id != exceptWorkstationId &&
              workstation.computerCode == code,
        );
    if (duplicate) {
      throw ArgumentError(
        'Ese código ya está registrado en otra sala o puesto.',
      );
    }
  }

  Future<Room> _storeRoom(Room room) async {
    final saved = await _repository.updateRoom(room);
    _rooms = await _repository.fetchRooms();
    notifyListeners();
    return saved;
  }

  Future<Room?> roomFromQrPayload(String payload) async {
    final token = QrCodeService.tokenFromPayload(payload);
    if (token == null) return null;
    final room = await _repository.fetchRoomByToken(token);
    if (room != null) {
      _rooms = [room, ..._rooms.where((item) => item.id != room.id)];
      notifyListeners();
    }
    return room;
  }

  void clear() {
    _loadGeneration++;
    _rooms = const [];
    _loadError = null;
    _isLoading = false;
    notifyListeners();
  }
}
