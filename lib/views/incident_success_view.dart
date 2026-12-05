import 'package:flutter/material.dart';

import '../models/incident.dart';
import '../models/incident_status.dart';
import '../utils/date_time_formatter.dart';
import '../widgets/status_badge.dart';

class IncidentSuccessView extends StatelessWidget {
  const IncidentSuccessView({required this.incident, super.key});

  final Incident incident;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Reporte guardado')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: colors.secondaryContainer,
                  child: Icon(
                    Icons.check,
                    size: 40,
                    color: colors.onSecondaryContainer,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Reporte enviado',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Soporte recibirá tu reporte. Conserva el número de referencia.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          incident.id,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${incident.roomCode} · Fila ${incident.columnNumber} · '
                          'Mesa ${incident.tableNumber} · '
                          'PC ${incident.computerCode}',
                        ),
                        Text(
                          '${incident.component.label}: ${incident.category.label}',
                        ),
                        const SizedBox(height: 12),
                        StatusBadge.forIncident(
                          context,
                          IncidentStatus.reported,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Registrado ${formatDateTime(incident.createdAt)}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst),
                  icon: const Icon(Icons.home_outlined),
                  label: const Text('Volver al inicio'),
                ),
                const SizedBox(height: 16),
                Text(
                  'El reporte quedó registrado para su atención.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
