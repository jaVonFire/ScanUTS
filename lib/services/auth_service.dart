import '../models/app_user.dart';
import '../models/user_role.dart';

abstract interface class AuthService {
  AppUser? get currentUser;

  bool get isSupportSignedIn;

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();
}

extension AuthPermissions on AuthService {
  UserRole get role => currentUser?.role ?? UserRole.guest;
  bool get canManageUsers => role.canManageUsers;
  bool get canManageRooms => role.canManageRooms;
  bool get canReviewIncidents => role.canReviewIncidents;

  AppUser requireSupport() {
    final user = currentUser;
    if (user == null || !user.role.canReviewIncidents) {
      throw StateError('Se requiere una sesión activa de soporte.');
    }
    return user;
  }

  void requireAdministrator() {
    if (!canManageRooms) {
      throw StateError('Esta acción requiere el rol Administrador.');
    }
  }
}

class AuthException implements Exception {
  const AuthException();
}
