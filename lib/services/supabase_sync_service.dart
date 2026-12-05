import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../repositories/supabase_scan_uts_repository.dart';
import 'supabase_auth_service.dart';

class SupabaseSyncService with WidgetsBindingObserver {
  SupabaseSyncService({
    required this.client,
    required this.auth,
    required this.repository,
    required this.rooms,
    required this.incidents,
  });
  final SupabaseClient client;
  final SupabaseAuthService auth;
  final SupabaseScanUtsRepository repository;
  final RoomController rooms;
  final IncidentController incidents;
  RealtimeChannel? _channel;
  Timer? _poll;
  Timer? _debounce;
  String? _identity;
  bool _disposed = false;
  bool _running = false;
  bool _again = false;
  int _ticks = 0;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    auth.addListener(_onSession);
    _onSession();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) {
      // Guests refresh only their authorized QR map. Profiles are revalidated.
      if (++_ticks % 4 == 0) unawaited(auth.refreshProfile());
      unawaited(refresh());
    });
  }

  void _onSession() {
    final identity = auth.currentUser == null
        ? null
        : '${auth.currentUser!.id}:${auth.currentUser!.role.name}';
    if (identity == _identity) return;
    _identity = identity;
    rooms.clear();
    incidents.clear();
    repository.clearGuestAccess();
    final previous = _channel;
    _channel = null;
    if (previous != null) unawaited(client.removeChannel(previous));
    if (auth.isSupportSignedIn) {
      final channel = client.channel('scanuts-${auth.currentUser!.id}');
      for (final table in [
        'rooms',
        'room_tables',
        'workstations',
        'workstation_components',
        'incidents',
        'incident_history',
        'profiles',
      ]) {
        channel.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 250), () {
              unawaited(auth.refreshProfile());
              unawaited(refresh());
            });
          },
        );
      }
      _channel = channel.subscribe();
    }
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (_disposed) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await Future.wait([
          rooms.load(showLoading: false),
          incidents.load(showLoading: false),
        ]);
      } while (_again && !_disposed);
    } finally {
      _running = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(auth.refreshProfile());
      unawaited(refresh());
    }
  }

  void dispose() {
    _disposed = true;
    auth.removeListener(_onSession);
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _debounce?.cancel();
    final channel = _channel;
    if (channel != null) unawaited(client.removeChannel(channel));
  }
}
