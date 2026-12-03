import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/equipment_component.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../widgets/component_card.dart';
import 'incident_report_view.dart';

class WorkstationDetailView extends StatelessWidget {
  const WorkstationDetailView({
    required this.room,
    required this.table,
    required this.workstationId,
    required this.roomController,
    required this.incidentController,
    super.key,
  });

  final Room room;
  final RoomTable table;
  final String workstationId;
  final RoomController roomController;
  final IncidentController incidentController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mesa ${table.number}')),
      body: ListenableBuilder(
        listenable: roomController,
        builder: (context, _) {
          final currentRoom = roomController.roomById(room.id) ?? room;
          final workstation = currentRoom.workstationById(workstationId);
          if (workstation == null) {
            return const Center(child: Text('No se encontró este puesto.'));
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Computador ${workstation.computerCode}',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                '${currentRoom.name} · ${currentRoom.code} · Mesa ${table.number}',
              ),
              const SizedBox(height: 22),
              Text(
                '¿Qué componente presenta la falla?',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final component in EquipmentComponent.values)
                        SizedBox(
                          width: width,
                          height: 170,
                          child: ComponentCard(
                            component: component,
                            status: workstation.statusFor(component),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => IncidentReportView(
                                  room: currentRoom,
                                  table: table,
                                  workstation: workstation,
                                  component: component,
                                  incidentController: incidentController,
                                  roomController: roomController,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'El estado del teclado, mouse o conexión se controla '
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
