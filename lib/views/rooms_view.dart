import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/room.dart';
import 'room_map_view.dart';
import 'room_editor_view.dart';
import 'room_qr_view.dart';

class RoomsView extends StatelessWidget {
  const RoomsView({
    required this.roomController,
    required this.incidentController,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;

  void _openRoom(BuildContext context, Room room) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomMapView(
          room: room,
          roomController: roomController,
          incidentController: incidentController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Salas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final room = await Navigator.of(context).push<Room>(
            MaterialPageRoute(
              builder: (_) => RoomEditorView(roomController: roomController),
            ),
          );
          if (room == null || !context.mounted) return;
          await Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => RoomQrView(room: room)));
        },
        icon: const Icon(Icons.add),
        label: const Text('Crear sala'),
      ),
      body: ListenableBuilder(
        listenable: roomController,
        builder: (context, _) {
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: roomController.rooms.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final room = roomController.rooms[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.meeting_room_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  room.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Text(room.code),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Mostrar código QR',
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => RoomQrView(room: room),
                              ),
                            ),
                            icon: const Icon(Icons.qr_code_2),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${room.firstRowTables.length} mesas en fila 1 · '
                        '${room.secondRowTables.length} mesas en fila 2',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _openRoom(context, room),
                        icon: const Icon(Icons.grid_view_outlined),
                        label: const Text('Abrir mapa'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
