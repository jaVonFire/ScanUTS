import 'package:flutter/material.dart';

import '../widgets/session_scope.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/room.dart';
import '../services/auth_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import 'room_map_view.dart';
import 'room_editor_view.dart';
import 'room_qr_view.dart';

class RoomsView extends StatelessWidget {
  const RoomsView({
    required this.roomController,
    required this.incidentController,
    required this.authService,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;
  final AuthService authService;

  void _openRoom(BuildContext context, Room room) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomMapView(
          room: room,
          roomController: roomController,
          incidentController: incidentController,
          managementMode: authService.canManageRooms,
          authService: authService,
        ),
      ),
    );
  }

  Future<void> _editRoom(BuildContext context, Room room) async {
    await Navigator.of(context).push<Room>(
      MaterialPageRoute(
        builder: (_) => RoomEditorView(
          roomController: roomController,
          authService: authService,
          room: room,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SessionScope.observe(context);
    if (!authService.isSupportSignedIn) {
      return const Scaffold(
        body: Center(child: Text('Inicia sesión para administrar las salas.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Salas')),
      floatingActionButton: !authService.canManageRooms
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final room = await Navigator.of(context).push<Room>(
                  MaterialPageRoute(
                    builder: (_) => RoomEditorView(
                      roomController: roomController,
                      authService: authService,
                    ),
                  ),
                );
                if (room == null || !context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RoomQrView(
                      room: room,
                      roomController: roomController,
                      authService: authService,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Crear sala'),
            ),
      body: ListenableBuilder(
        listenable: roomController,
        builder: (context, _) {
          if (roomController.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (roomController.loadError case final error?) {
            return ErrorState(
              title: 'No se pudieron cargar las salas',
              message: error,
              onRetry: roomController.load,
            );
          }
          if (roomController.rooms.isEmpty) {
            return const EmptyState(
              title: 'No hay salas configuradas',
              message: 'Crea una sala para preparar su mapa y código QR.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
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
                          if (authService.canManageRooms)
                            IconButton(
                              tooltip: 'Mostrar código QR',
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RoomQrView(
                                    room: room,
                                    roomController: roomController,
                                    authService: authService,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.qr_code_2),
                            ),
                          if (authService.canManageRooms)
                            IconButton(
                              tooltip: 'Editar sala',
                              onPressed: () => _editRoom(context, room),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${room.firstColumnTables.length} mesas en fila 1 · '
                        '${room.secondColumnTables.length} mesas en fila 2',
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
