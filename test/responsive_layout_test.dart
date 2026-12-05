import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scan_uts/app/app_theme.dart';
import 'package:scan_uts/controllers/incident_controller.dart';
import 'package:scan_uts/controllers/room_controller.dart';
import 'package:scan_uts/controllers/theme_controller.dart';
import 'package:scan_uts/models/app_user.dart';
import 'package:scan_uts/models/equipment_component.dart';
import 'package:scan_uts/models/user_role.dart';

import 'support/in_memory_scan_uts_repository.dart';

import 'package:scan_uts/services/auth_service.dart';
import 'package:scan_uts/services/qr_code_service.dart';
import 'package:scan_uts/services/theme_preferences_service.dart';
import 'package:scan_uts/views/incident_detail_view.dart';
import 'package:scan_uts/views/incident_report_view.dart';
import 'package:scan_uts/views/incident_success_view.dart';
import 'package:scan_uts/views/room_editor_view.dart';
import 'package:scan_uts/views/room_map_view.dart';
import 'package:scan_uts/views/room_qr_view.dart';
import 'package:scan_uts/views/rooms_view.dart';
import 'package:scan_uts/views/qr_scanner_view.dart';
import 'package:scan_uts/views/settings_view.dart';
import 'package:scan_uts/views/support_home_view.dart';
import 'package:scan_uts/views/support_login_view.dart';
import 'package:scan_uts/views/workstation_detail_view.dart';
import 'package:scan_uts/views/workstation_management_view.dart';
import 'package:scan_uts/views/home_view.dart';
import 'package:scan_uts/views/user_administration_view.dart';

void main() {
  testWidgets('app views adapt to narrow phones and enlarged text', (
    tester,
  ) async {
    final repository = InMemoryScanUtsRepository();
    final auth = _TestAuthService();
    final rooms = RoomController(repository, authService: auth);
    await rooms.load();
    final incidents = IncidentController(
      repository: repository,
      authService: auth,
      roomController: rooms,
    );
    await incidents.load();
    final theme = ThemeController(
      preferences: ThemePreferencesService(),
      initialMode: ThemeMode.system,
    );
    final signedOutAuth = _TestAuthService(signedIn: false);
    final room = rooms.rooms.first;
    final table = room.firstColumnTables.first;
    final pc = table.workstations.first;
    final incident = incidents.incidents.first;
    final views = <({String name, Widget Function() build})>[
      (
        name: 'inicio',
        build: () => HomeView(
          roomController: rooms,
          incidentController: incidents,
          authService: signedOutAuth,
        ),
      ),
      (
        name: 'usuarios',
        build: () => UserAdministrationView(authService: auth),
      ),
      (
        name: 'reporte de invitado',
        build: () => IncidentReportView(
          room: room,
          table: table,
          workstation: pc,
          incidentController: incidents,
          roomController: rooms,
        ),
      ),
      (
        name: 'bandeja de técnico',
        build: () => SupportHomeView(
          roomController: rooms,
          incidentController: incidents,
          authService: _TestAuthService(role: UserRole.technician),
        ),
      ),
      (
        name: 'escáner de sala',
        build: () => QrScannerView(
          roomController: rooms,
          incidentController: incidents,
          authService: signedOutAuth,
          autoStart: false,
        ),
      ),
      (
        name: 'acceso de soporte',
        build: () => SupportLoginView(
          authService: signedOutAuth,
          roomController: rooms,
          incidentController: incidents,
        ),
      ),
      (
        name: 'salas',
        build: () => RoomsView(
          roomController: rooms,
          incidentController: incidents,
          authService: auth,
        ),
      ),
      (
        name: 'configuración de sala',
        build: () => RoomEditorView(roomController: rooms, authService: auth),
      ),
      (
        name: 'editar sala',
        build: () => RoomEditorView(
          roomController: rooms,
          authService: auth,
          room: room,
        ),
      ),
      (
        name: 'mapa',
        build: () => RoomMapView(
          room: room,
          roomController: rooms,
          incidentController: incidents,
        ),
      ),
      (
        name: 'mapa de gestión',
        build: () => RoomMapView(
          room: room,
          roomController: rooms,
          incidentController: incidents,
          managementMode: true,
          authService: auth,
        ),
      ),
      (
        name: 'detalle del puesto',
        build: () => WorkstationDetailView(
          room: room,
          table: table,
          workstationId: pc.id,
          roomController: rooms,
          incidentController: incidents,
        ),
      ),
      (
        name: 'gestión del puesto',
        build: () => WorkstationManagementView(
          room: room,
          table: table,
          workstation: pc,
          roomController: rooms,
          incidentController: incidents,
          authService: auth,
        ),
      ),
      (
        name: 'reporte',
        build: () => IncidentReportView(
          room: room,
          table: table,
          workstation: pc,
          component: EquipmentComponent.keyboard,
          incidentController: incidents,
          roomController: rooms,
        ),
      ),
      (
        name: 'reporte guardado',
        build: () => IncidentSuccessView(incident: incident),
      ),
      (
        name: 'soporte',
        build: () => SupportHomeView(
          roomController: rooms,
          incidentController: incidents,
          authService: auth,
        ),
      ),
      (
        name: 'detalle de incidencia',
        build: () => IncidentDetailView(
          incidentId: incident.id,
          incidentController: incidents,
          roomController: rooms,
          authService: auth,
        ),
      ),
      (
        name: 'QR',
        build: () =>
            RoomQrView(room: room, roomController: rooms, authService: auth),
      ),
      (name: 'ajustes', build: () => SettingsView(themeController: theme)),
    ];
    const sizes = [
      Size(240, 480),
      Size(280, 568),
      Size(320, 568),
      Size(360, 640),
      Size(390, 844),
      Size(430, 932),
      Size(600, 900),
    ];

    for (final view in views) {
      for (final size in sizes) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: view.build(),
          ),
        );
        await tester.pumpAndSettle();
        final exception = tester.takeException();
        expect(exception, isNull, reason: '${view.name} at $size');
      }
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    theme.dispose();
    incidents.dispose();
    rooms.dispose();
  });

  testWidgets('compact menus and room controls work at narrow width', (
    tester,
  ) async {
    final repository = InMemoryScanUtsRepository();
    final auth = _TestAuthService();
    final rooms = RoomController(repository, authService: auth);
    await rooms.load();
    final incidents = IncidentController(
      repository: repository,
      authService: auth,
      roomController: rooms,
    );
    await incidents.load();
    final signedOutAuth = _TestAuthService(signedIn: false);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(240, 480);

    Widget narrowApp(Widget home) {
      return MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: home,
      );
    }

    await tester.pumpWidget(
      narrowApp(
        QrScannerView(
          roomController: rooms,
          incidentController: incidents,
          authService: signedOutAuth,
          autoStart: false,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Opciones de cámara'));
    await tester.pumpAndSettle();
    expect(find.text('Cambiar cámara'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(8, 460));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      narrowApp(
        SupportHomeView(
          roomController: rooms,
          incidentController: incidents,
          authService: auth,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Opciones de soporte'));
    await tester.pumpAndSettle();
    expect(find.text('Silenciar alertas'), findsOneWidget);
    await tester.tap(find.text('Silenciar alertas'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      narrowApp(
        SupportLoginView(
          authService: signedOutAuth,
          roomController: rooms,
          incidentController: incidents,
        ),
      ),
    );
    await tester.ensureVisible(find.byTooltip('Mostrar contraseña'));
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Mostrar contraseña'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isFalse,
    );
    expect(tester.takeException(), isNull);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    incidents.dispose();
    rooms.dispose();
  });

  test('room QR rotation invalidates the former token', () async {
    final rooms = RoomController(
      InMemoryScanUtsRepository(),
      authService: _TestAuthService(),
    );
    await rooms.load();
    final original = rooms.rooms.first;
    final formerPayload = QrCodeService.roomPayload(original.qrToken);

    final updated = await rooms.regenerateRoomQr(original.id);

    expect(updated.qrToken, isNot(original.qrToken));
    expect(await rooms.roomFromQrPayload(formerPayload), isNull);
    expect(
      (await rooms.roomFromQrPayload(
        QrCodeService.roomPayload(updated.qrToken),
      ))?.id,
      updated.id,
    );
    rooms.dispose();
  });
}

class _TestAuthService implements AuthService {
  _TestAuthService({this._signedIn = true, this.role = UserRole.administrator});

  bool _signedIn;
  final UserRole role;

  @override
  AppUser? get currentUser => _signedIn
      ? AppUser(
          id: 'test-support',
          displayName: 'Soporte de prueba',
          email: 'soporte@example.test',
          role: role,
        )
      : null;

  @override
  bool get isSupportSignedIn => _signedIn;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    _signedIn = true;
    return currentUser!;
  }

  @override
  Future<void> signOut() async {
    _signedIn = false;
  }
}
