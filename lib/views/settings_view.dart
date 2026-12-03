import 'package:flutter/material.dart';

import '../controllers/theme_controller.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({required this.themeController, super.key});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListenableBuilder(
        listenable: themeController,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Apariencia', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                'El tema se puede elegir manualmente o seguir el del dispositivo.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              RadioGroup<ThemeMode>(
                groupValue: themeController.mode,
                onChanged: (mode) {
                  if (mode != null) themeController.setMode(mode);
                },
                child: const Column(
                  children: [
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.system,
                      title: Text('Sistema'),
                      secondary: Icon(Icons.brightness_auto_outlined),
                    ),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.light,
                      title: Text('Claro'),
                      secondary: Icon(Icons.light_mode_outlined),
                    ),
                    RadioListTile<ThemeMode>(
                      value: ThemeMode.dark,
                      title: Text('Oscuro'),
                      secondary: Icon(Icons.dark_mode_outlined),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.cloud_off_outlined),
                title: Text('Datos locales de demostración'),
                subtitle: Text(
                  'Las salas y los reportes se guardan en memoria mientras la '
                  'app está abierta. La sincronización en la nube aún no está '
                  'conectada.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
