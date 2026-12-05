import 'package:flutter/material.dart';

import '../services/auth_service.dart';

/// Protected views subscribe here so expiration/logout immediately hides data.
class SessionScope extends InheritedNotifier<Listenable> {
  const SessionScope({
    required AuthService authService,
    required super.child,
    super.key,
  }) : super(
         notifier: authService is Listenable ? authService as Listenable : null,
       );
  static void observe(BuildContext context) {
    context.dependOnInheritedWidgetOfExactType<SessionScope>();
  }
}
