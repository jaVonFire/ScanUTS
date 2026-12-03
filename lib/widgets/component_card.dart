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
    EquipmentComponent.internet => Icons.wifi,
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_icon, size: 28),
              const SizedBox(height: 12),
              Text(
                component.label,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                component.description,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              StatusBadge.forComponent(context, status),
              const Spacer(),
              const Align(
                alignment: Alignment.centerRight,
                child: Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
