import 'package:flutter/material.dart';

import '../widgets/session_scope.dart';

import 'package:flutter/services.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/incident_status.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import '../services/auth_service.dart';

class WorkstationManagementView extends StatefulWidget {
  const WorkstationManagementView({
    required this.room,
    required this.table,
    required this.roomController,
    required this.incidentController,
    required this.authService,
    this.workstation,
    super.key,
  });

  final Room room;
  final RoomTable table;
  final Workstation? workstation;
  final RoomController roomController;
  final IncidentController incidentController;
  final AuthService authService;

  @override
  State<WorkstationManagementView> createState() =>
      _WorkstationManagementViewState();
}

class _WorkstationManagementViewState extends State<WorkstationManagementView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _computerCodeController;
  bool _isSaving = false;

  bool get _isEditing => widget.workstation != null;

  bool get _hasActiveReports {
    final workstation = widget.workstation;
    if (workstation == null) return false;
    return widget.incidentController.incidents.any(
      (incident) =>
          incident.workstationId == workstation.id &&
          incident.status != IncidentStatus.resolved &&
          incident.status != IncidentStatus.closed,
    );
  }

  @override
  void initState() {
    super.initState();
    _computerCodeController = TextEditingController(
      text: widget.workstation?.computerCode ?? '',
    );
  }

  @override
  void dispose() {
    _computerCodeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || _hasActiveReports) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final workstation = widget.workstation;
      if (workstation == null) {
        await widget.roomController.addWorkstation(
          roomId: widget.room.id,
          tableId: widget.table.id,
          computerCode: _computerCodeController.text,
        );
      } else {
        await widget.roomController.updateWorkstationCode(
          roomId: widget.room.id,
          tableId: widget.table.id,
          workstationId: workstation.id,
          computerCode: _computerCodeController.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst(
        'Invalid argument(s): ',
        '',
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final workstation = widget.workstation;
    if (workstation == null || _isSaving || _hasActiveReports) return;

    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Quitar puesto'),
            content: const Text(
              'El puesto dejará de aparecer en el mapa. Los reportes cerrados '
              'se conservarán en el historial.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Quitar'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.roomController.removeWorkstation(
        roomId: widget.room.id,
        tableId: widget.table.id,
        workstationId: workstation.id,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst(
        'Invalid argument(s): ',
        '',
      );
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SessionScope.observe(context);
    if (!widget.authService.canManageRooms) {
      return const Scaffold(
        body: Center(
          child: Text('Inicia sesión para administrar los puestos.'),
        ),
      );
    }
    final activeReports = _hasActiveReports;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar puesto' : 'Agregar puesto'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(widget.room.name),
                subtitle: Text(
                  'Fila ${widget.table.columnNumber} · Mesa ${widget.table.number}',
                ),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _computerCodeController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Código del computador',
                helperText: 'Se usará automáticamente en los reportes.',
                prefixIcon: Icon(Icons.computer_outlined),
              ),
              validator: (value) => RegExp(r'^\d{4}$').hasMatch(value ?? '')
                  ? null
                  : 'Ingresa exactamente 4 dígitos.',
            ),
            if (activeReports) ...[
              const SizedBox(height: 12),
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Text(
                    'Este puesto tiene un reporte pendiente. Resuélvelo o '
                    'ciérralo antes de cambiar o quitar el puesto.',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving || activeReports ? null : _save,
              icon: _isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_isEditing ? Icons.save_outlined : Icons.add),
              label: Text(
                _isSaving
                    ? 'Guardando...'
                    : _isEditing
                    ? 'Guardar cambios'
                    : 'Agregar puesto',
              ),
            ),
            if (_isEditing) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _isSaving || activeReports ? null : _delete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Quitar del mapa'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
