import 'package:flutter/material.dart';

import '../models/component_status.dart';
import '../models/equipment_component.dart';
import '../models/workstation.dart';
import 'computer_station_illustration.dart';
import 'status_badge.dart';

class WorkstationTile extends StatelessWidget {
  const WorkstationTile({
    required this.workstation,
    required this.label,
    required this.onTap,
    super.key,
  });

  final Workstation workstation;
  final String label;
  final VoidCallback onTap;

  ComponentStatus get _overallStatus {
    final statuses = EquipmentComponent.values
        .map(workstation.statusFor)
        .toList();
    if (statuses.contains(ComponentStatus.quarantined)) {
      return ComponentStatus.quarantined;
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
    return Semantics(
      button: true,
      label: '$label, estado ${_overallStatus.label}. Toca para ver opciones.',
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: colors.surfaceContainerLowest,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 96,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 160 / 130,
                      child: ComputerStationIllustration(),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: StatusBadge.forComponent(context, _overallStatus),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AddWorkstationTile extends StatelessWidget {
  const AddWorkstationTile({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainerLowest,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              const SizedBox(
                height: 96,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 160 / 130,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ComputerStationIllustration(),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: CircleAvatar(
                            radius: 13,
                            child: Icon(Icons.add, size: 19),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Agregar puesto',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
