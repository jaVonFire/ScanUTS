import 'package:flutter/material.dart';

import '../services/user_administration_service.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../services/auth_service.dart';
import 'support_home_view.dart';
import '../services/supabase_auth_service.dart';

class SupportLoginView extends StatefulWidget {
  const SupportLoginView({
    required this.authService,
    this.userAdministrationService,
    required this.roomController,
    required this.incidentController,
    super.key,
  });

  final AuthService authService;
  final UserAdministrationService? userAdministrationService;
  final RoomController roomController;
  final IncidentController incidentController;

  @override
  State<SupportLoginView> createState() => _SupportLoginViewState();
}

class _SupportLoginViewState extends State<SupportLoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.authService.isSupportSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openSupport();
      });
    }
  }

  Future<void> _openSupport() async {
    await Future.wait([
      widget.roomController.load(),
      widget.incidentController.load(),
    ]);
    if (!mounted || !widget.authService.isSupportSignedIn) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SupportHomeView(
          roomController: widget.roomController,
          incidentController: widget.incidentController,
          authService: widget.authService,
          userAdministrationService: widget.userAdministrationService,
        ),
      ),
    );
  }

  Future<void> _resetPassword() async {
    final auth = widget.authService;
    if (auth is! SupabaseAuthService || _isSubmitting) return;
    if (_emailController.text.trim().isEmpty) {
      setState(
        () => _errorMessage = 'Ingresa tu correo para solicitar el enlace.',
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await auth.requestPasswordReset(_emailController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Si el correo está registrado, recibirás un enlace para cambiar la contraseña.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'No se pudo solicitar el enlace. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await widget.authService.signIn(
        email: _emailController.text,
        password: _passwordController.text,
      );
      await _openSupport();
    } on AuthException {
      if (mounted) {
        setState(() => _errorMessage = 'Correo o contraseña incorrectos.');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'No se pudo iniciar sesión. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Soporte técnico')),
      body: Center(
        heightFactor: 1,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: CircleAvatar(
                      radius: 32,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primaryContainer,
                      child: Icon(
                        Icons.support_agent_rounded,
                        size: 32,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Tu espacio de atención',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Inicia sesión para atender reportes y administrar salas.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.username],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Correo de soporte',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Ingresa tu correo.'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _hidePassword,
                    autofillHints: const [AutofillHints.password],
                    onFieldSubmitted: (_) => _signIn(),
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _hidePassword
                            ? 'Mostrar contraseña'
                            : 'Ocultar contraseña',
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Ingresa tu contraseña.'
                        : null,
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  if (widget.authService is SupabaseAuthService)
                    TextButton(
                      onPressed: _isSubmitting ? null : _resetPassword,
                      child: const Text('Olvidé mi contraseña'),
                    ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _signIn,
                    icon: _isSubmitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: Text(
                      _isSubmitting ? 'Validando...' : 'Iniciar sesión',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
