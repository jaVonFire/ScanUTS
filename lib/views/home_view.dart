import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../controllers/theme_controller.dart';
import '../models/room.dart';
import '../widgets/home_action_card.dart';
import '../widgets/responsive_page.dart';
import 'qr_scanner_view.dart';
import 'room_map_view.dart';
import 'rooms_view.dart';
import 'settings_view.dart';
import 'support_home_view.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    required this.roomController,
    required this.incidentController,
    required this.themeController,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;
  final ThemeController themeController;

  Future<void> _scanRoom(BuildContext context) async {
    final room = await Navigator.of(context).push<Room>(
      MaterialPageRoute(
        builder: (_) => QrScannerView(roomController: roomController),
      ),
    );
    if (room == null || !context.mounted) return;
    _openRoom(context, room);
  }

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
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ScanUTS'),
        actions: [
          IconButton(
            tooltip: 'Configuración',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SettingsView(themeController: themeController),
              ),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsivePage(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                'Atención de salas de cómputo',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                'Reporta una falla o revisa el estado de los equipos.',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.science_outlined,
                      color: colors.onTertiaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Modo de demostración: los datos son locales y se '
                        'reinician al cerrar la app. La conexión a la nube se '
                        'activará cuando exista el proyecto Supabase.',
                        style: TextStyle(color: colors.onTertiaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              HomeActionCard(
                title: 'Escanear QR de la sala',
                description: 'Abre el mapa y selecciona el puesto afectado.',
                icon: Icons.qr_code_scanner,
                isPrimary: true,
                onTap: () => _scanRoom(context),
              ),
              const SizedBox(height: 12),
              HomeActionCard(
                title: 'Probar reporte en sala A-101',
                description: 'Acceso directo al mapa de demostración.',
                icon: Icons.computer_outlined,
                onTap: () {
                  if (roomController.rooms.isNotEmpty) {
                    _openRoom(context, roomController.rooms.first);
                  }
                },
              ),
              const SizedBox(height: 12),
              HomeActionCard(
                title: 'Panel de soporte',
                description: 'Asigna reportes y actualiza su atención.',
                icon: Icons.support_agent,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SupportHomeView(
                      roomController: roomController,
                      incidentController: incidentController,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              HomeActionCard(
                title: 'Salas y códigos QR',
                description: 'Consulta el mapa y el QR de cada sala.',
                icon: Icons.meeting_room_outlined,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RoomsView(
                      roomController: roomController,
                      incidentController: incidentController,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
