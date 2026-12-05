import 'package:flutter/material.dart';

import '../models/component_status.dart';
import '../models/equipment_component.dart';
import 'status_badge.dart';

class ComponentCard extends StatelessWidget {
  const ComponentCard({
    required this.component,
    required this.status,
    required this.onTap,
    super.key,
  });

  final EquipmentComponent component;
  final ComponentStatus status;
  final VoidCallback onTap;

  IconData get _icon => switch (component) {
    EquipmentComponent.computer => Icons.computer_outlined,
    EquipmentComponent.keyboard => Icons.keyboard_outlined,
    EquipmentComponent.mouse => Icons.mouse_outlined,
    EquipmentComponent.monitor => Icons.monitor_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _icon,
                      size: 26,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      component.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const SizedBox(height: 4),
              Text(
                component.description,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              StatusBadge.forComponent(context, status),
            ],
          ),
        ),
      ),
    );
  }
}
