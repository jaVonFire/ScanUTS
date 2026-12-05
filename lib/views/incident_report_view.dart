import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/equipment_component.dart';
import '../models/component_status.dart';
import '../models/failure_category.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import '../services/auth_service.dart';
import 'incident_success_view.dart';

class IncidentReportView extends StatefulWidget {
  const IncidentReportView({
    required this.room,
    required this.table,
    required this.workstation,
    this.component,
    this.authService,
    required this.incidentController,
    required this.roomController,
    super.key,
  });

  final Room room;
  final RoomTable table;
  final Workstation workstation;
  final EquipmentComponent? component;
  final AuthService? authService;
  final IncidentController incidentController;
  final RoomController roomController;

  @override
  State<IncidentReportView> createState() => _IncidentReportViewState();
}

class _IncidentReportViewState extends State<IncidentReportView> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  EquipmentComponent? _selectedComponent;
  FailureCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedComponent = _allowedComponents.contains(widget.component)
        ? widget.component
        : null;
  }

  List<EquipmentComponent> get _allowedComponents =>
      widget.authService?.canReviewIncidents == true
      ? EquipmentComponent.values
      : EquipmentComponent.guestReportComponents;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    final category = _selectedCategory;
    if (category == null) return;

    setState(() => _isSubmitting = true);
    try {
      final incident = await widget.incidentController.createReport(
        room: widget.room,
        table: widget.table,
        workstation: widget.workstation,
        component: _selectedComponent!,
        category: category,
        description: _descriptionController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => IncidentSuccessView(incident: incident),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar el reporte: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final component = _selectedComponent;
    final categories = component == null
        ? <FailureCategory>[]
        : FailureCategory.forComponent(component);
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar falla')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.computer_outlined),
                title: Text(
                  '${widget.room.code} · Fila ${widget.table.columnNumber} · '
                  'Mesa ${widget.table.number}',
                ),
                subtitle: const Text('Reporte de hardware'),
              ),
            ),
            const SizedBox(height: 22),
            TextFormField(
              initialValue: widget.workstation.computerCode,
              readOnly: true,
              enableInteractiveSelection: false,
              decoration: const InputDecoration(
                labelText: 'Código del computador',
                helperText:
                    'Se completa automáticamente desde el puesto elegido.',
                prefixIcon: Icon(Icons.computer_outlined),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              '1. Selecciona el componente',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<EquipmentComponent>(
              itemHeight: null,
              initialValue: _selectedComponent,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Componente afectado',
              ),
              items: [
                for (final item in _allowedComponents)
                  DropdownMenuItem(
                    value: item,
                    enabled:
                        widget.workstation.statusFor(item) !=
                        ComponentStatus.quarantined,
                    child: Text(
                      widget.workstation.statusFor(item) ==
                              ComponentStatus.quarantined
                          ? '${item.label} · En cuarentena'
                          : item.label,
                    ),
                  ),
              ],
              validator: (value) =>
                  value == null ? 'Selecciona un componente.' : null,
              onChanged: _isSubmitting
                  ? null
                  : (value) => setState(() {
                      _selectedComponent = value;
                      _selectedCategory = null;
                    }),
            ),
            const SizedBox(height: 22),
            Text(
              '2. Describe la falla',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<FailureCategory>(
              key: ValueKey(component),
              initialValue: _selectedCategory,
              itemHeight: null,
              selectedItemBuilder: (context) => [
                for (final item in categories)
                  Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tipo de falla',
                prefixIcon: Icon(Icons.report_problem_outlined),
              ),
              items: [
                for (final category in categories)
                  DropdownMenuItem(
                    value: category,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(category.label),
                    ),
                  ),
              ],
              validator: (value) =>
                  value == null ? 'Selecciona el tipo de falla.' : null,
              onChanged: component == null || _isSubmitting
                  ? null
                  : (value) => setState(() => _selectedCategory = value),
            ),
            if (_selectedCategory != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_selectedCategory!.label),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              validator: (value) =>
                  _selectedCategory?.name.endsWith('OtherHardware') == true &&
                      (value?.trim().isEmpty ?? true)
                  ? 'Describe la falla para esta categoría.'
                  : null,
              maxLength: 500,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descripción adicional (opcional)',
                alignLabelWithHint: true,
                hintText: 'Cuéntanos qué ocurre...',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(_isSubmitting ? 'Enviando...' : 'Enviar reporte'),
            ),
            const SizedBox(height: 10),
            Text(
              'El reporte se enviará al equipo de soporte de la sala.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
