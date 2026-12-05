import 'package:flutter/material.dart';

import '../widgets/session_scope.dart';

import '../models/user_role.dart';
import '../services/auth_service.dart';
import '../services/user_administration_service.dart';

class UserAdministrationView extends StatefulWidget {
  const UserAdministrationView({
    required this.authService,
    this.service,
    super.key,
  });
  final AuthService authService;
  final UserAdministrationService? service;
  @override
  State<UserAdministrationView> createState() => _UserAdministrationViewState();
}

class _UserAdministrationViewState extends State<UserAdministrationView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  UserRole _role = UserRole.technician;
  bool _sending = false;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _invite() async {
    if (_sending || !_form.currentState!.validate()) return;
    final service = widget.service;
    if (service == null) return;
    setState(() => _sending = true);
    try {
      widget.authService.requireAdministrator();
      await service.inviteUser(email: _email.text.trim(), role: _role);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Invitación enviada.')));
      _email.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is UserAdministrationException
                  ? error.message
                  : 'No se pudo enviar la invitación.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SessionScope.observe(context);
    if (!widget.authService.canManageUsers) {
      return const Scaffold(
        body: Center(child: Text('Acceso exclusivo del administrador.')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Invitar usuario',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'La persona recibirá un correo para establecer su contraseña.',
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                  ),
                  validator: (value) =>
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                          .hasMatch(value?.trim() ?? '')
                      ? null
                      : 'Ingresa un correo válido.',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<UserRole>(
                  initialValue: _role,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: [
                    for (final role in [
                      UserRole.technician,
                      UserRole.administrator,
                    ])
                      DropdownMenuItem(value: role, child: Text(role.label)),
                  ],
                  onChanged: _sending
                      ? null
                      : (value) {
                          if (value != null) setState(() => _role = value);
                        },
                ),
                const SizedBox(height: 20),
                if (widget.service == null)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Las invitaciones estarán disponibles al configurar Supabase y el servicio de administración.',
                    ),
                  ),
                FilledButton.icon(
                  onPressed: widget.service == null || _sending
                      ? null
                      : _invite,
                  icon: const Icon(Icons.person_add_outlined),
                  label: Text(_sending ? 'Enviando...' : 'Enviar invitación'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
