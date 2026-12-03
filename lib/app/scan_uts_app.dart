import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../controllers/theme_controller.dart';
import '../views/home_view.dart';
import 'app_theme.dart';

class ScanUtsApp extends StatelessWidget {
  const ScanUtsApp({
    required this.roomController,
    required this.incidentController,
    required this.themeController,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'ScanUTS',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeController.mode,
          home: HomeView(
            roomController: roomController,
            incidentController: incidentController,
            themeController: themeController,
          ),
        );
      },
    );
  }
}
