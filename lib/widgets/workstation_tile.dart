import 'package:flutter/material.dart';

import '../models/component_status.dart';
import '../models/equipment_component.dart';
import '../models/workstation.dart';
import 'status_badge.dart';

class WorkstationTile extends StatelessWidget {
  const WorkstationTile({
    required this.workstation,
    required this.onTap,
    super.key,
  });

  final Workstation workstation;
  final VoidCallback onTap;

  ComponentStatus get _overallStatus {
    final statuses = EquipmentComponent.values
        .map(workstation.statusFor)
        .toList();
    if (statuses.contains(ComponentStatus.outOfService)) {
      return ComponentStatus.outOfService;
    }
    if (statuses.contains(ComponentStatus.issueReported)) {
      return ComponentStatus.issueReported;
    }
    if (statuses.contains(ComponentStatus.underReview)) {
      return ComponentStatus.underReview;
    }
    return ComponentStatus.operational;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.surfaceContainerLowest,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.computer, color: colors.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workstation.computerCode,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    StatusBadge.forComponent(context, _overallStatus),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
