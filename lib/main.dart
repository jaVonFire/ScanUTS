import 'package:flutter/material.dart';

import 'app/scan_uts_app.dart';
import 'controllers/incident_controller.dart';
import 'controllers/room_controller.dart';
import 'controllers/theme_controller.dart';
import 'repositories/demo_scan_uts_repository.dart';
import 'services/theme_preferences_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = DemoScanUtsRepository();
  final roomController = RoomController(repository);
  await roomController.load();

  final incidentController = IncidentController(
    repository: repository,
    roomController: roomController,
  );
  await incidentController.load();

  final preferences = ThemePreferencesService();
  final themeController = ThemeController(
    preferences: preferences,
    initialMode: await preferences.loadThemeMode(),
  );

  runApp(
    ScanUtsApp(
      roomController: roomController,
      incidentController: incidentController,
      themeController: themeController,
    ),
  );
}
