import 'package:flutter/material.dart';

import '../widgets/session_scope.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/room.dart';
import '../models/room_table.dart';
import '../models/workstation.dart';
import '../services/auth_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/workstation_tile.dart';
import 'workstation_detail_view.dart';
import 'workstation_management_view.dart';
import 'incident_report_view.dart';

class RoomMapView extends StatelessWidget {
  const RoomMapView({
    required this.room,
    required this.roomController,
    required this.incidentController,
    this.managementMode = false,
    this.authService,
    super.key,
  });

  final Room room;
  final RoomController roomController;
  final IncidentController incidentController;
  final bool managementMode;
  final AuthService? authService;

  void _openWorkstation(
    BuildContext context,
    Room currentRoom,
    RoomTable table,
    Workstation workstation,
  ) {
    if (authService?.canReviewIncidents ?? false) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WorkstationDetailView(
            room: currentRoom,
            table: table,
            workstationId: workstation.id,
            roomController: roomController,
            incidentController: incidentController,
            authService: authService,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IncidentReportView(
          room: currentRoom,
          table: table,
          workstation: workstation,
          roomController: roomController,
          incidentController: incidentController,
        ),
      ),
    );
  }

  void _manageWorkstation(
    BuildContext context,
    Room currentRoom,
    RoomTable table,
    Workstation? workstation,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WorkstationManagementView(
          room: currentRoom,
          table: table,
          workstation: workstation,
          roomController: roomController,
          incidentController: incidentController,
          authService: authService!,
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    Room currentRoom,
    String label,
    List<RoomTable> tables,
  ) {
    if (tables.isEmpty) {
      return EmptyState(
        title: '$label sin mesas',
        message: 'Agrega mesas para mostrar aquí los puestos de cómputo.',
        icon: Icons.table_restaurant_outlined,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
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
                          const SizedBox(height: 12),
                          if (table.workstations.isEmpty && !managementMode)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              child: Text(
                                'Esta mesa todavía no tiene puestos.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            )
                          else
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final tileWidth =
                                    (constraints.maxWidth - 12) / 2;
                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    for (final workstation
                                        in table.workstations)
                                      SizedBox(
                                        width: tileWidth,
                                        child: WorkstationTile(
                                          workstation: workstation,
                                          label: workstation.computerCode,
                                          onTap: managementMode
                                              ? () => _manageWorkstation(
                                                  context,
                                                  currentRoom,
                                                  table,
                                                  workstation,
                                                )
                                              : () => _openWorkstation(
                                                  context,
                                                  currentRoom,
                                                  table,
                                                  workstation,
                                                ),
                                        ),
                                      ),
                                    if (managementMode &&
                                        table.workstations.length < 5)
                                      SizedBox(
                                        width: tileWidth,
                                        child: AddWorkstationTile(
                                          onTap: () => _manageWorkstation(
                                            context,
                                            currentRoom,
                                            table,
                                            null,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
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
    SessionScope.observe(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de la sala')),
      body: ListenableBuilder(
        listenable: roomController,
        builder: (context, _) {
          if (managementMode && !(authService?.canManageRooms ?? false)) {
            return const Center(
              child: Text('Inicia sesión para administrar los puestos.'),
            );
          }
          if (roomController.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (roomController.loadError case final error?) {
            return ErrorState(
              title: 'No se pudo cargar el mapa',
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
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.location_on_outlined, size: 28),
                  title: Text(currentRoom.name),
                  subtitle: Text('Código ${currentRoom.code}'),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                managementMode
                    ? 'Toca un computador para editarlo o quitarlo.'
                    : 'Selecciona el código de cuatro dígitos del computador afectado.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              _row(
                context,
                currentRoom,
                'Fila 1',
                currentRoom.firstColumnTables,
              ),
              const SizedBox(height: 20),
              _row(
                context,
                currentRoom,
                'Fila 2',
                currentRoom.secondColumnTables,
              ),
            ],
          );
        },
      ),
    );
  }
}
