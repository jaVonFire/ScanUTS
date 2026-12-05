import 'package:flutter/material.dart';

import '../services/user_administration_service.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../services/auth_service.dart';
import 'qr_scanner_view.dart';
import 'support_login_view.dart';

class HomeView extends StatelessWidget {
  const HomeView({
    required this.roomController,
    required this.incidentController,
    required this.authService,
    this.userAdministrationService,
    super.key,
  });
  final RoomController roomController;
  final IncidentController incidentController;
  final AuthService authService;
  final UserAdministrationService? userAdministrationService;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('ScanUTS'),
      actions: [
        IconButton(
          tooltip: 'Acceso a soporte',
          icon: const Icon(Icons.support_agent),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SupportLoginView(
                authService: authService,
                userAdministrationService: userAdministrationService,
                roomController: roomController,
                incidentController: incidentController,
              ),
            ),
          ),
        ),
      ],
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Reporta una falla de hardware',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Reporta y gestiona fallas de monitor, teclado, mouse y computador en los puestos de cómputo.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Escanear QR'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => QrScannerView(
                      roomController: roomController,
                      incidentController: incidentController,
                      authService: authService,
                      userAdministrationService: userAdministrationService,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Acceso de invitado: no necesitas iniciar sesión.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
