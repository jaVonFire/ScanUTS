import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/component_status.dart';
import '../models/incident.dart';
import '../models/incident_status.dart';
import '../utils/date_time_formatter.dart';
import '../widgets/status_badge.dart';

class IncidentDetailView extends StatelessWidget {
  const IncidentDetailView({
    required this.incidentId,
    required this.incidentController,
    required this.roomController,
    super.key,
  });

  final String incidentId;
  final IncidentController incidentController;
  final RoomController roomController;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _setStatus(
    BuildContext context,
    Incident incident,
    IncidentStatus status,
  ) async {
    if (status == IncidentStatus.closed &&
        incident.status != IncidentStatus.resolved) {
      final confirmed = await _confirm(
        context,
        title: 'Cerrar incidencia sin resolver',
        message: 'Confirma que deseas cerrar este reporte sin marcarlo como resuelto.',
        action: 'Cerrar reporte',
      );
      if (!confirmed) return;
    }
    try {
      await incidentController.updateStatus(incident, status);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo cambiar el estado: $error')),
        );
      }
    }
  }

  Future<void> _setDeviceStatus(
    BuildContext context,
    Incident incident,
    ComponentStatus currentStatus,
  ) async {
    final nextStatus = currentStatus == ComponentStatus.outOfService
        ? ComponentStatus.operational
        : ComponentStatus.outOfService;
    final confirmed = await _confirm(
      context,
      title: nextStatus == ComponentStatus.outOfService
          ? 'Dar de baja el componente'
          : 'Reactivar el componente',
      message: nextStatus == ComponentStatus.outOfService
          ? 'El ${incident.component.label.toLowerCase()} del PC '
                '${incident.computerCode} quedará fuera de servicio.'
          : 'El ${incident.component.label.toLowerCase()} del PC '
                '${incident.computerCode} volverá a estar operativo.',
      action: nextStatus == ComponentStatus.outOfService
          ? 'Dar de baja'
          : 'Reactivar',
    );
    if (!confirmed) return;

    try {
      await incidentController.setComponentStatus(incident, nextStatus);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo actualizar el componente: $error'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de incidencia')),
      body: ListenableBuilder(
        listenable: incidentController,
        builder: (context, _) {
          final incident = incidentController.incidentById(incidentId);
          if (incident == null) {
            return const Center(child: Text('No se encontró la incidencia.'));
          }
          return ListenableBuilder(
            listenable: roomController,
            builder: (context, _) {
              final room = roomController.roomById(incident.roomId);
              final workstation = room?.workstationById(incident.workstationId);
              final componentStatus =
                  workstation?.statusFor(incident.component) ??
                  ComponentStatus.issueReported;

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'PC ${incident.computerCode}',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      StatusBadge.forIncident(context, incident.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${incident.roomName} · ${incident.roomCode} · '
                    'Fila ${incident.rowNumber} · Mesa ${incident.tableNumber}',
                  ),
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reporte',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${incident.component.label} · ${incident.category.label}',
                          ),
                          if (incident.description.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(incident.description),
                          ],
                          const SizedBox(height: 10),
                          Text('Creada ${formatDateTime(incident.createdAt)}'),
                          Text('Referencia ${incident.id}'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estado del componente',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          StatusBadge.forComponent(context, componentStatus),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () => _setDeviceStatus(
                              context,
                              incident,
                              componentStatus,
                            ),
                            icon: Icon(
                              componentStatus == ComponentStatus.outOfService
                                  ? Icons.restart_alt
                                  : Icons.block_outlined,
                            ),
                            label: Text(
                              componentStatus == ComponentStatus.outOfService
                                  ? 'Reactivar componente'
                                  : 'Marcar fuera de servicio',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Atención',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            incident.assignedTechnicianName == null
                                ? 'Sin técnico asignado'
                                : 'Responsable: ${incident.assignedTechnicianName}',
                          ),
                          const SizedBox(height: 10),
                          if (incident.assignedTechnicianId == null &&
                              incident.status != IncidentStatus.closed)
                            FilledButton.icon(
                              onPressed: () async {
                                await incidentController.assignToDemoTechnician(
                                  incident,
                                );
                              },
                              icon: const Icon(Icons.person_add_alt_1),
                              label: const Text('Asignarme esta incidencia'),
                            ),
                          DropdownButtonFormField<IncidentStatus>(
                            initialValue: incident.status,
                            decoration: const InputDecoration(
                              labelText: 'Estado de la incidencia',
                            ),
                            items: [
                              for (final status in IncidentStatus.values)
                                DropdownMenuItem(
                                  value: status,
                                  child: Text(status.label),
                                ),
                            ],
                            onChanged: incident.status == IncidentStatus.closed
                                ? null
                                : (status) {
                                    if (status != null) {
                                      _setStatus(context, incident, status);
                                    }
                                  },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Historial',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  for (final entry in incident.history.reversed)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.history),
                      title: Text(entry.action),
                      subtitle: Text(
                        '${formatDateTime(entry.createdAt)}'
                        '${entry.actorName == null ? '' : ' · ${entry.actorName}'}',
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Los cambios mostrados son locales a esta demostración; '
                    'aún no se sincronizan entre dispositivos.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
