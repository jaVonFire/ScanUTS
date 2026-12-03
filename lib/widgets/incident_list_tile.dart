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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'PC ${incident.computerCode}',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  StatusBadge.forIncident(context, incident.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${incident.roomCode} · Fila ${incident.rowNumber} · '
                'Mesa ${incident.tableNumber} · '
                '${incident.component.label}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                incident.category.label,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(child: Text(formatDateTime(incident.createdAt))),
                  if (incident.assignedTechnicianName != null) ...[
                    const Icon(Icons.person_outline, size: 16),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        incident.assignedTechnicianName!,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ] else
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
