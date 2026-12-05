import '../models/user_role.dart';

class UserAdministrationException implements Exception {
  const UserAdministrationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Implement with an authenticated server endpoint. The endpoint must verify
/// administrator membership; never put a Supabase service_role key in Flutter.
abstract interface class UserAdministrationService {
  Future<void> inviteUser({required String email, required UserRole role});
}
