import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/room_controller.dart';

class RoomEditorView extends StatefulWidget {
  const RoomEditorView({required this.roomController, super.key});

  final RoomController roomController;

  @override
  State<RoomEditorView> createState() => _RoomEditorViewState();
}

class _RoomEditorViewState extends State<RoomEditorView> {
  final _formKey = GlobalKey<FormState>();
  final _roomCodeController = TextEditingController();
  final _roomNameController = TextEditingController();
  final Map<String, int> _workstationCounts = {};
  final Map<String, TextEditingController> _computerCodeControllers = {};
  int _firstRowTableCount = 2;
  int _secondRowTableCount = 2;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _syncRow(1, _firstRowTableCount);
    _syncRow(2, _secondRowTableCount);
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

  String _tableKey(int row, int table) => 'r$row-t$table';
  String _computerKey(int row, int table, int seat) => 'r$row-t$table-p$seat';

  void _syncRow(int row, int tableCount) {
    final keepTableKeys = {
      for (var table = 1; table <= tableCount; table++) _tableKey(row, table),
    };
    for (final key in _workstationCounts.keys.toList()) {
      if (key.startsWith('r$row-') && !keepTableKeys.contains(key)) {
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
      final key = _tableKey(row, table);
      final seatCount = _workstationCounts.putIfAbsent(key, () => 1);
      _syncWorkstations(row, table, seatCount);
    }
  }

  void _syncWorkstations(int row, int table, int seatCount) {
    final prefix = 'r$row-t$table-p';
    final keepKeys = {
      for (var seat = 1; seat <= seatCount; seat++)
        _computerKey(row, table, seat),
    };
    for (final key in _computerCodeControllers.keys.toList()) {
      if (key.startsWith(prefix) && !keepKeys.contains(key)) {
        _computerCodeControllers.remove(key)?.dispose();
      }
    }
    for (var seat = 1; seat <= seatCount; seat++) {
      _computerCodeControllers.putIfAbsent(
        _computerKey(row, table, seat),
        TextEditingController.new,
      );
    }
  }

  void _changeTableCount(int row, int delta) {
    setState(() {
      if (row == 1) {
        _firstRowTableCount += delta;
        if (_firstRowTableCount < 1) _firstRowTableCount = 1;
        _syncRow(row, _firstRowTableCount);
      } else {
        _secondRowTableCount += delta;
        if (_secondRowTableCount < 1) _secondRowTableCount = 1;
        _syncRow(row, _secondRowTableCount);
      }
    });
  }

  void _changeWorkstationCount(int row, int table, int count) {
    setState(() {
      _workstationCounts[_tableKey(row, table)] = count;
      _syncWorkstations(row, table, count);
    });
  }

  List<List<String>> _rowComputerCodes(int row, int tableCount) {
    return [
      for (var table = 1; table <= tableCount; table++)
        [
          for (
            var seat = 1;
            seat <= (_workstationCounts[_tableKey(row, table)] ?? 0);
            seat++
          )
            _computerCodeControllers[_computerKey(row, table, seat)]!.text
                .trim(),
        ],
    ];
  }

  Future<void> _saveRoom() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final room = await widget.roomController.createRoom(
        code: _roomCodeController.text,
        name: _roomNameController.text,
        firstRowComputerCodes: _rowComputerCodes(1, _firstRowTableCount),
        secondRowComputerCodes: _rowComputerCodes(2, _secondRowTableCount),
      );
      if (mounted) Navigator.of(context).pop(room);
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

  Widget _buildRowSection(int row, int tableCount) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Fila $row',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Quitar una mesa de la fila $row',
                  onPressed: tableCount <= 1
                      ? null
                      : () => _changeTableCount(row, -1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$tableCount mesas'),
                IconButton(
                  tooltip: 'Agregar una mesa a la fila $row',
                  onPressed: () => _changeTableCount(row, 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (var table = 1; table <= tableCount; table++) ...[
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mesa $table',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const Text('Puestos'),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: _workstationCounts[_tableKey(row, table)] ?? 0,
                    items: [
                      for (var count = 0; count <= 5; count++)
                        DropdownMenuItem(value: count, child: Text('$count')),
                    ],
                    onChanged: (count) {
                      if (count != null) {
                        _changeWorkstationCount(row, table, count);
                      }
                    },
                  ),
                ],
              ),
              for (
                var seat = 1;
                seat <= (_workstationCounts[_tableKey(row, table)] ?? 0);
                seat++
              ) ...[
                const SizedBox(height: 8),
                TextFormField(
                  controller:
                      _computerCodeControllers[_computerKey(row, table, seat)],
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
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurar sala')),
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
            _buildRowSection(1, _firstRowTableCount),
            const SizedBox(height: 12),
            _buildRowSection(2, _secondRowTableCount),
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
                _isSaving ? 'Guardando...' : 'Guardar sala y generar QR',
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'El código QR se mostrará después de guardar. En esta demo la sala '
              'queda guardada solo en memoria.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
