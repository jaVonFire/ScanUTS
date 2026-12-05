import 'package:flutter/material.dart';

import '../models/incident.dart';
import '../widgets/status_badge.dart';
import '../utils/date_time_formatter.dart';

class IncidentListTile extends StatelessWidget {
  const IncidentListTile({
    required this.incident,
    required this.onTap,
    super.key,
  });

  final Incident incident;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'PC ${incident.computerCode}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  StatusBadge.forIncident(context, incident.status),
                ],
              ),
              const SizedBox(height: 6),
              if (incident.escalatedToAdministrator)
                Text(
                  'Requiere revisión del administrador',
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: colors.error),
                ),
              Text(
                '${incident.roomName} (${incident.roomCode}) · '
                'Fila ${incident.columnNumber} · '
                'Mesa ${incident.tableNumber} · '
                '${incident.component.label}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              Text(
                incident.description.trim().isEmpty
                    ? 'Sin descripción adicional'
                    : incident.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                incident.category.label,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.schedule,
                        size: 16,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Flexible(child: Text(formatDateTime(incident.createdAt))),
                    ],
                  ),
                  if (incident.assignedTechnicianName != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_outline, size: 16),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              incident.assignedTechnicianName!,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      'Sin asignar',
                      style: Theme.of(context).textTheme.labelMedium
                          ?.copyWith(color: colors.error),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
