import 'package:flutter/material.dart';

import '../widgets/session_scope.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/equipment_component.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../services/auth_service.dart';
import '../widgets/error_state.dart';
import '../widgets/component_card.dart';
import 'incident_report_view.dart';
import 'incident_detail_view.dart';

class WorkstationDetailView extends StatelessWidget {
  const WorkstationDetailView({
    required this.room,
    required this.table,
    required this.workstationId,
    required this.roomController,
    required this.incidentController,
    this.authService,
    super.key,
  });

  final Room room;
  final RoomTable table;
  final String workstationId;
  final RoomController roomController;
  final IncidentController incidentController;
  final AuthService? authService;

  void _openComponent(BuildContext context, EquipmentComponent component) {
    final auth = authService;
    if (auth?.canReviewIncidents == true) {
      final reports = incidentController.incidents.where(
        (item) =>
            item.roomId == room.id &&
            item.workstationId == workstationId &&
            item.component == component,
      );
      if (reports.isNotEmpty) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => IncidentDetailView(
              incidentId: reports.first.id,
              roomController: roomController,
              incidentController: incidentController,
              authService: auth!,
            ),
          ),
        );
        return;
      }
    }
    final currentRoom = roomController.roomById(room.id);
    final pc = currentRoom?.workstationById(workstationId);
    if (currentRoom == null || pc == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IncidentReportView(
          room: currentRoom,
          table: table,
          workstation: pc,
          component: component,
          roomController: roomController,
          incidentController: incidentController,
          authService: auth,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SessionScope.observe(context);
    return Scaffold(
      appBar: AppBar(title: Text('Mesa ${table.number}')),
      body: ListenableBuilder(
        listenable: roomController,
        builder: (context, _) {
          if (roomController.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (roomController.loadError case final error?) {
            return ErrorState(
              title: 'No se pudo cargar el puesto',
              message: error,
              onRetry: roomController.load,
            );
          }
          final currentRoom = roomController.roomById(room.id);
          if (currentRoom == null) {
            return const Center(
              child: Text(
                'La sala ya no está disponible. Vuelve a escanear su QR.',
              ),
            );
          }
          final workstation = currentRoom.workstationById(workstationId);
          if (workstation == null) {
            return const Center(child: Text('No se encontró este puesto.'));
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'PC ${workstation.computerCode}',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '${currentRoom.name} · Fila ${table.columnNumber} · '
                'Mesa ${table.number}',
              ),
              const SizedBox(height: 22),
              Text(
                '¿Qué componente presenta la falla?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columnCount = constraints.maxWidth >= 760
                      ? 3
                      : constraints.maxWidth >= 400
                      ? 2
                      : 1;
                  final spacing = columnCount == 1 ? 0.0 : 12.0;
                  final width =
                      (constraints.maxWidth - spacing * (columnCount - 1)) /
                      columnCount;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: 12,
                    children: [
                      for (final component
                          in (authService?.canReviewIncidents == true
                              ? EquipmentComponent.values
                              : EquipmentComponent.guestReportComponents))
                        SizedBox(
                          width: width,
                          child: ComponentCard(
                            component: component,
                            status: workstation.statusFor(component),
                            onTap: () => _openComponent(context, component),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'El estado del monitor, teclado o mouse se controla '
                'independientemente del computador.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
