import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/equipment_component.dart';
import '../models/failure_category.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import 'incident_success_view.dart';

class IncidentReportView extends StatefulWidget {
  const IncidentReportView({
    required this.room,
    required this.table,
    required this.workstation,
    required this.component,
    required this.incidentController,
    required this.roomController,
    super.key,
  });

  final Room room;
  final RoomTable table;
  final Workstation workstation;
  final EquipmentComponent component;
  final IncidentController incidentController;
  final RoomController roomController;

  @override
  State<IncidentReportView> createState() => _IncidentReportViewState();
}

class _IncidentReportViewState extends State<IncidentReportView> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  FailureCategory? _selectedCategory;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final category = _selectedCategory;
    if (category == null) return;

    setState(() => _isSubmitting = true);
    try {
      final incident = await widget.incidentController.createReport(
        room: widget.room,
        table: widget.table,
        workstation: widget.workstation,
        component: widget.component,
        category: category,
        description: _descriptionController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => IncidentSuccessView(
            incident: incident,
            roomController: widget.roomController,
            incidentController: widget.incidentController,
          ),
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
    final categories = FailureCategory.forComponent(widget.component);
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
                  '${widget.room.code} · Fila ${widget.table.rowNumber} · '
                  'Mesa ${widget.table.number}',
                ),
                subtitle: Text(
                  'Computador ${widget.workstation.computerCode} · '
                  '${widget.component.label}',
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Describe el problema',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<FailureCategory>(
              initialValue: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Tipo de falla',
                prefixIcon: Icon(Icons.report_problem_outlined),
              ),
              items: [
                for (final category in categories)
                  DropdownMenuItem(
                    value: category,
                    child: Text(category.label),
                  ),
              ],
              validator: (value) =>
                  value == null ? 'Selecciona el tipo de falla.' : null,
              onChanged: (value) => setState(() => _selectedCategory = value),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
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
              'En esta versión el reporte se guarda en memoria de demostración.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
