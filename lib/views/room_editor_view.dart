import 'package:flutter/material.dart';

import '../widgets/session_scope.dart';

import 'package:flutter/services.dart';

import '../controllers/room_controller.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../services/auth_service.dart';

class RoomEditorView extends StatefulWidget {
  const RoomEditorView({
    required this.roomController,
    required this.authService,
    this.room,
    super.key,
  });

  final RoomController roomController;
  final AuthService authService;
  final Room? room;

  @override
  State<RoomEditorView> createState() => _RoomEditorViewState();
}

class _RoomEditorViewState extends State<RoomEditorView> {
  final _formKey = GlobalKey<FormState>();
  final _roomCodeController = TextEditingController();
  final _roomNameController = TextEditingController();
  final Map<String, int> _workstationCounts = {};
  final Map<String, TextEditingController> _computerCodeControllers = {};
  int _firstColumnTableCount = 2;
  int _secondColumnTableCount = 2;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final room = widget.room;
    if (room != null) {
      _roomNameController.text = room.name;
      _roomCodeController.text = room.code;
      _firstColumnTableCount = room.firstColumnTables.length;
      _secondColumnTableCount = room.secondColumnTables.length;
      for (var index = 0; index < room.firstColumnTables.length; index++) {
        _workstationCounts[_tableKey(1, index + 1)] =
            room.firstColumnTables[index].workstations.length;
      }
      for (var index = 0; index < room.secondColumnTables.length; index++) {
        _workstationCounts[_tableKey(2, index + 1)] =
            room.secondColumnTables[index].workstations.length;
      }
    }
    _syncColumn(1, _firstColumnTableCount);
    _syncColumn(2, _secondColumnTableCount);
    if (room != null) {
      _loadRowCodes(1, room.firstColumnTables);
      _loadRowCodes(2, room.secondColumnTables);
    }
  }

  void _loadRowCodes(int row, List<RoomTable> tables) {
    for (var tableIndex = 0; tableIndex < tables.length; tableIndex++) {
      final workstations = tables[tableIndex].workstations;
      for (var seat = 0; seat < workstations.length; seat++) {
        _computerCodeControllers[_computerKey(row, tableIndex + 1, seat + 1)]
                ?.text =
            workstations[seat].computerCode;
      }
    }
  }

  @override
  void dispose() {
    _roomCodeController.dispose();
    _roomNameController.dispose();
    for (final controller in _computerCodeControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _tableKey(int column, int table) => 'c$column-t$table';
  String _computerKey(int column, int table, int seat) =>
      'c$column-t$table-p$seat';

  void _syncColumn(int column, int tableCount) {
    final keepTableKeys = {
      for (var table = 1; table <= tableCount; table++)
        _tableKey(column, table),
    };
    for (final key in _workstationCounts.keys.toList()) {
      if (key.startsWith('c$column-') && !keepTableKeys.contains(key)) {
        _workstationCounts.remove(key);
        final prefix = '$key-p';
        for (final computerKey in _computerCodeControllers.keys.toList()) {
          if (computerKey.startsWith(prefix)) {
            _computerCodeControllers.remove(computerKey)?.dispose();
          }
        }
      }
    }

    for (var table = 1; table <= tableCount; table++) {
      final key = _tableKey(column, table);
      final seatCount = _workstationCounts.putIfAbsent(key, () => 1);
      _syncWorkstations(column, table, seatCount);
    }
  }

  void _syncWorkstations(int column, int table, int seatCount) {
    final prefix = 'c$column-t$table-p';
    final keepKeys = {
      for (var seat = 1; seat <= seatCount; seat++)
        _computerKey(column, table, seat),
    };
    for (final key in _computerCodeControllers.keys.toList()) {
      if (key.startsWith(prefix) && !keepKeys.contains(key)) {
        _computerCodeControllers.remove(key)?.dispose();
      }
    }
    for (var seat = 1; seat <= seatCount; seat++) {
      _computerCodeControllers.putIfAbsent(
        _computerKey(column, table, seat),
        TextEditingController.new,
      );
    }
  }

  void _changeTableCount(int column, int delta) {
    setState(() {
      if (column == 1) {
        _firstColumnTableCount += delta;
        if (_firstColumnTableCount < 1) _firstColumnTableCount = 1;
        _syncColumn(column, _firstColumnTableCount);
      } else {
        _secondColumnTableCount += delta;
        if (_secondColumnTableCount < 1) _secondColumnTableCount = 1;
        _syncColumn(column, _secondColumnTableCount);
      }
    });
  }

  void _changeWorkstationCount(int column, int table, int count) {
    setState(() {
      _workstationCounts[_tableKey(column, table)] = count;
      _syncWorkstations(column, table, count);
    });
  }

  List<List<String>> _columnComputerCodes(int column, int tableCount) {
    return [
      for (var table = 1; table <= tableCount; table++)
        [
          for (
            var seat = 1;
            seat <= (_workstationCounts[_tableKey(column, table)] ?? 0);
            seat++
          )
            _computerCodeControllers[_computerKey(column, table, seat)]!.text
                .trim(),
        ],
    ];
  }

  Future<void> _saveRoom() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final currentRoom = widget.room;
      final firstCodes = _columnComputerCodes(1, _firstColumnTableCount);
      final secondCodes = _columnComputerCodes(2, _secondColumnTableCount);
      final savedRoom = currentRoom == null
          ? await widget.roomController.createRoom(
              code: _roomCodeController.text,
              name: _roomNameController.text,
              firstColumnComputerCodes: firstCodes,
              secondColumnComputerCodes: secondCodes,
            )
          : await widget.roomController.updateRoomDefinition(
              room: currentRoom,
              code: _roomCodeController.text,
              name: _roomNameController.text,
              firstRowComputerCodes: firstCodes,
              secondRowComputerCodes: secondCodes,
            );
      if (mounted) Navigator.of(context).pop(savedRoom);
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst(
        'Invalid argument(s): ',
        '',
      );
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildColumnSection(int column, int tableCount) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Fila $column',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  tooltip: 'Quitar una mesa de la fila $column',
                  onPressed: tableCount <= 1
                      ? null
                      : () => _changeTableCount(column, -1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$tableCount mesas'),
                IconButton(
                  tooltip: 'Agregar una mesa a la fila $column',
                  onPressed: () => _changeTableCount(column, 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (var table = 1; table <= tableCount; table++) ...[
              const Divider(height: 24),
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Mesa $table',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Text('Puestos'),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: _workstationCounts[_tableKey(column, table)] ?? 0,
                    isExpanded: true,
                    items: [
                      for (var count = 0; count <= 5; count++)
                        DropdownMenuItem(value: count, child: Text('$count')),
                    ],
                    onChanged: (count) {
                      if (count != null) {
                        _changeWorkstationCount(column, table, count);
                      }
                    },
                  ),
                ],
              ),
              for (
                var seat = 1;
                seat <= (_workstationCounts[_tableKey(column, table)] ?? 0);
                seat++
              ) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller:
                      _computerCodeControllers[_computerKey(
                        column,
                        table,
                        seat,
                      )],
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Código del PC, puesto $seat',
                    counterText: '',
                    prefixIcon: const Icon(Icons.computer_outlined),
                  ),
                  validator: (value) => RegExp(r'^\d{4}$').hasMatch(value ?? '')
                      ? null
                      : 'Ingresa exactamente 4 dígitos.',
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMapPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Vista previa del mapa',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            const Text('Se actualiza mientras editas mesas y códigos.'),
            const SizedBox(height: 16),
            for (final row in [1, 2]) ...[
              Text('Fila $row', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (
                      var table = 1;
                      table <=
                          (row == 1
                              ? _firstColumnTableCount
                              : _secondColumnTableCount);
                      table++
                    )
                      SizedBox(
                        width: 190,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mesa $table',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 8),
                                Builder(
                                  builder: (context) {
                                    final tableCount = row == 1
                                        ? _firstColumnTableCount
                                        : _secondColumnTableCount;
                                    final codes = _columnComputerCodes(
                                      row,
                                      tableCount,
                                    )[table - 1];
                                    if (codes.isEmpty) {
                                      return const Text('Sin puestos');
                                    }
                                    return Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (
                                          var seat = 0;
                                          seat < codes.length;
                                          seat++
                                        )
                                          Chip(
                                            visualDensity:
                                                VisualDensity.compact,
                                            label: Text(
                                              codes[seat].isEmpty
                                                  ? 'Puesto ${seat + 1}'
                                                  : codes[seat],
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SessionScope.observe(context);
    if (!widget.authService.canManageRooms) {
      return const Scaffold(
        body: Center(child: Text('Inicia sesión para configurar salas.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.room == null ? 'Configurar sala' : 'Editar sala'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              'Información de la sala',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _roomNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre de la sala',
                prefixIcon: Icon(Icons.meeting_room_outlined),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Escribe el nombre de la sala.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _roomCodeController,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Código alfanumérico único',
                hintText: 'Ejemplo: A101',
                prefixIcon: Icon(Icons.tag),
              ),
              validator: (value) {
                final code = value?.trim() ?? '';
                if (code.isEmpty) return 'Escribe un código para la sala.';
                if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(code)) {
                  return 'Usa solo letras y números.';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Distribución de mesas',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'La sala siempre tiene dos filas. Cada mesa puede tener de 0 a 5 puestos.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            _buildColumnSection(1, _firstColumnTableCount),
            const SizedBox(height: 12),
            _buildColumnSection(2, _secondColumnTableCount),
            const SizedBox(height: 12),
            _buildMapPreview(),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving ? null : _saveRoom,
              icon: _isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isSaving
                    ? 'Guardando...'
                    : widget.room == null
                    ? 'Guardar sala y generar QR'
                    : 'Guardar cambios',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'La sala se guardará y podrás mostrar su código QR.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
