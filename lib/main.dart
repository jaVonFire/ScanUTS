import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/scan_uts_app.dart';
import 'app/app_theme.dart';
import 'core/config/supabase_config.dart';
import 'controllers/incident_controller.dart';
import 'controllers/room_controller.dart';
import 'controllers/theme_controller.dart';
import 'repositories/supabase_scan_uts_repository.dart';
import 'services/supabase_auth_service.dart';
import 'services/supabase_sync_service.dart';
import 'services/supabase_user_administration_service.dart';
import 'services/theme_preferences_service.dart';

bool _initialized = false;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (!_initialized) {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
        debug: false,
      );
      _initialized = true;
    }
    final client = Supabase.instance.client;
    final auth = SupabaseAuthService(client);
    await auth.refreshProfile();
    final repository = SupabaseScanUtsRepository(client, auth);
    final rooms = RoomController(repository, authService: auth);
    final incidents = IncidentController(
      repository: repository,
      authService: auth,
      roomController: rooms,
    );
    await Future.wait([rooms.load(), incidents.load()]);
    final preferences = ThemePreferencesService();
    final theme = ThemeController(
      preferences: preferences,
      initialMode: await preferences.loadThemeMode(),
    );
    runApp(
      ScanUtsApp(
        roomController: rooms,
        incidentController: incidents,
        themeController: theme,
        authService: auth,
        userAdministrationService: SupabaseUserAdministrationService(
          client,
          auth,
        ),
        synchronization: SupabaseSyncService(
          client: client,
          auth: auth,
          repository: repository,
          rooms: rooms,
          incidents: incidents,
        ),
      ),
    );
  } catch (_) {
    runApp(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'No se pudo iniciar ScanUTS. Revisa la conexión e inténtalo de nuevo.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: main,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
