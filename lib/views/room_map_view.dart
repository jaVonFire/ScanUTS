import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../widgets/empty_state.dart';
import '../widgets/workstation_tile.dart';
import 'workstation_detail_view.dart';

class RoomMapView extends StatelessWidget {
  const RoomMapView({
    required this.room,
    required this.roomController,
    required this.incidentController,
    super.key,
  });

  final Room room;
  final RoomController roomController;
  final IncidentController incidentController;

  void _openWorkstation(
    BuildContext context,
    RoomTable table,
    String workstationId,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkstationDetailView(
          room: room,
          table: table,
          workstationId: workstationId,
          roomController: roomController,
          incidentController: incidentController,
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, List<RoomTable> tables) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        if (tables.isEmpty)
          const EmptyState(
            title: 'Fila sin mesas',
            message: 'Configura mesas para representar esta fila.',
            icon: Icons.table_restaurant_outlined,
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final table in tables) ...[
                  SizedBox(
                    width: 280,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.table_restaurant_outlined),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Mesa ${table.number}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                Text('${table.workstations.length}/5'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (table.workstations.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                child: Text(
                                  'Esta mesa no tiene puestos configurados.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              )
                            else
                              for (final workstation in table.workstations) ...[
                                WorkstationTile(
                                  workstation: workstation,
                                  onTap: () => _openWorkstation(
                                    context,
                                    table,
                                    workstation.id,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(room.name)),
      body: ListenableBuilder(
        listenable: roomController,
        builder: (context, _) {
          final currentRoom = roomController.roomById(room.id) ?? room;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentRoom.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text('Código ${currentRoom.code}'),
                          ],
                        ),
                      ),
                      const Icon(Icons.swap_horiz),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Mapa de puestos',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              _row(context, 'Fila 1', currentRoom.firstRowTables),
              const SizedBox(height: 22),
              _row(context, 'Fila 2', currentRoom.secondRowTables),
              const SizedBox(height: 20),
              Text(
                'Selecciona el código de cuatro dígitos del computador afectado.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
