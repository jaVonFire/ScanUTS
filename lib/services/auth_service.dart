import '../models/app_user.dart';

/// Authentication contract for the future cloud-backed support/admin flow.
/// Employee QR reporting remains available without signing in.
abstract interface class AuthService {
  Future<AppUser?> get currentUser;

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();
}
