import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_role.dart';
import '../core/config/supabase_config.dart';
import 'auth_service.dart' as app;
import 'user_administration_service.dart';

class SupabaseUserAdministrationService implements UserAdministrationService {
  const SupabaseUserAdministrationService(this.client, this.authService);
  final SupabaseClient client;
  final app.AuthService authService;
  @override
  Future<void> inviteUser({
    required String email,
    required UserRole role,
  }) async {
    // The Edge Function verifies the JWT and role again on the server.
    app.AuthPermissions(authService).requireAdministrator();
    if (role == UserRole.guest) {
      throw ArgumentError('El invitado no necesita cuenta.');
    }
    try {
      final response = await client.functions.invoke(
        SupabaseConfig.inviteFunction,
        body: {'email': email.trim(), 'role': role.name},
      );
      if (response.status != 200) {
        throw const UserAdministrationException(
          'No se pudo enviar la invitación.',
        );
      }
    } on FunctionException catch (error) {
      if (error.status == 404) {
        throw const UserAdministrationException(
          'No está disponible el servicio de invitaciones. Revisa su despliegue en Supabase.',
        );
      }
      final details = error.details;
      throw UserAdministrationException(
        details is Map && details['message'] is String
            ? details['message'] as String
            : 'No se pudo enviar la invitación.',
      );
    }
  }
}
