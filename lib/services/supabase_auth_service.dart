import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/config/supabase_config.dart';
import '../models/app_user.dart';
import '../models/user_role.dart';
import 'auth_service.dart';

class SupabaseAuthService extends ChangeNotifier implements AuthService {
  SupabaseAuthService(this.client) {
    _subscription = client.auth.onAuthStateChange.listen(
      (state) {
        if (state.event == sb.AuthChangeEvent.passwordRecovery) {
          requiresPasswordSetup = true;
        }
        if (state.session == null) {
          _generation++;
          _refreshing = null;
          _currentUser = null;
          requiresPasswordSetup = false;
          notifyListeners();
        } else {
          unawaited(refreshProfile());
        }
      },
      onError: (Object error, StackTrace stack) {
        _generation++;
        _refreshing = null;
        _currentUser = null;
        notifyListeners();
      },
    );
  }
  final sb.SupabaseClient client;
  late final StreamSubscription<sb.AuthState> _subscription;
  AppUser? _currentUser;
  int _generation = 0;
  Future<void>? _refreshing;
  String? _refreshIdentity;
  bool _disposed = false;
  bool requiresPasswordSetup = false;
  @override
  AppUser? get currentUser => _currentUser;
  @override
  bool get isSupportSignedIn => _currentUser?.role.canReviewIncidents ?? false;

  Future<void> refreshProfile() {
    if (_disposed) return Future.value();
    final identity = client.auth.currentUser?.id;
    if (_refreshing != null && _refreshIdentity == identity) {
      return _refreshing!;
    }
    _refreshIdentity = identity;
    final future = _loadProfile();
    _refreshing = future;
    return future.whenComplete(() {
      if (identical(_refreshing, future)) _refreshing = null;
    });
  }

  Future<void> _loadProfile() async {
    final generation = ++_generation;
    final user = client.auth.currentUser;
    if (user == null) {
      _currentUser = null;
      notifyListeners();
      return;
    }
    try {
      final data = await client
          .from('profiles')
          .select('id,display_name,role,enabled')
          .eq('id', user.id)
          .maybeSingle();
      if (generation != _generation) return;
      if (data == null || data['enabled'] != true) {
        _currentUser = null;
      } else {
        final role = UserRole.values.byName(data['role'] as String);
        _currentUser = AppUser(
          id: user.id,
          displayName: (data['display_name'] as String).trim().isEmpty
              ? role.label
              : data['display_name'] as String,
          email: user.email ?? '',
          role: role,
        );
        requiresPasswordSetup =
            requiresPasswordSetup ||
            (user.invitedAt != null &&
                user.userMetadata?['password_setup_complete'] != true);
      }
    } catch (_) {
      if (generation != _generation) return;
      _currentUser = null; // Fail closed if the role cannot be verified.
    }
    notifyListeners();
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on sb.AuthException {
      throw const AuthException();
    }
    await refreshProfile();
    final user = _currentUser;
    if (user == null || !user.role.canReviewIncidents) {
      await signOut();
      throw const AuthException();
    }
    return user;
  }

  Future<void> requestPasswordReset(String email) =>
      client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: SupabaseConfig.authRedirect,
      );

  Future<void> setPassword(String password) async {
    if (client.auth.currentSession == null) throw const AuthException();
    await client.auth.updateUser(
      sb.UserAttributes(
        password: password,
        data: {'password_setup_complete': true},
      ),
    );
    requiresPasswordSetup = false;
    await refreshProfile();
  }

  @override
  Future<void> signOut() async {
    _generation++;
    _refreshing = null;
    _currentUser = null;
    requiresPasswordSetup = false;
    notifyListeners();
    try {
      await client.auth.signOut(scope: sb.SignOutScope.local);
    } catch (_) {
      // The SDK removes this device's session before attempting remote logout.
      // Keep local access closed even when the revocation request is offline.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
