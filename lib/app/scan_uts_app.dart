import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../controllers/theme_controller.dart';
import '../services/auth_service.dart';
import '../views/home_view.dart';
import '../views/password_setup_view.dart';
import '../widgets/session_scope.dart';
import '../services/supabase_auth_service.dart';
import '../services/supabase_sync_service.dart';
import '../services/user_administration_service.dart';
import 'app_theme.dart';

class ScanUtsApp extends StatefulWidget {
  const ScanUtsApp({
    required this.roomController,
    required this.incidentController,
    required this.themeController,
    required this.authService,
    this.synchronization,
    this.userAdministrationService,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;
  final ThemeController themeController;
  final AuthService authService;
  final SupabaseSyncService? synchronization;
  final UserAdministrationService? userAdministrationService;

  @override
  State<ScanUtsApp> createState() => _ScanUtsAppState();
}

class _ScanUtsAppState extends State<ScanUtsApp> {
  @override
  void initState() {
    super.initState();
    widget.synchronization?.start();
  }

  @override
  void dispose() {
    widget.synchronization?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'ScanUTS',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: widget.themeController.mode,
          builder: (context, child) => SessionScope(
            authService: widget.authService,
            child: SafeArea(
              top: false,
              child: widget.authService is SupabaseAuthService
                  ? ListenableBuilder(
                      listenable: widget.authService as SupabaseAuthService,
                      builder: (context, _) =>
                          (widget.authService as SupabaseAuthService)
                              .requiresPasswordSetup
                          ? Navigator(
                              key: const ValueKey('password-setup'),
                              onGenerateRoute: (_) => MaterialPageRoute<void>(
                                builder: (_) => PasswordSetupView(
                                  authService:
                                      widget.authService as SupabaseAuthService,
                                ),
                              ),
                            )
                          : child ?? const SizedBox.shrink(),
                    )
                  : child ?? const SizedBox.shrink(),
            ),
          ),
          home: HomeView(
            roomController: widget.roomController,
            incidentController: widget.incidentController,
            authService: widget.authService,
            userAdministrationService: widget.userAdministrationService,
          ),
        );
      },
    );
  }
}
