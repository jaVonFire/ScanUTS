import 'package:flutter/material.dart';

import '../models/component_status.dart';
import '../models/incident_status.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    super.key,
  });

  factory StatusBadge.forIncident(BuildContext context, IncidentStatus status) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, background, foreground) = switch (status) {
      IncidentStatus.reported => (
        Icons.fiber_new_outlined,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      IncidentStatus.underReview => (
        Icons.search,
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      IncidentStatus.assigned => (
        Icons.engineering_outlined,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      IncidentStatus.resolved => (
        Icons.task_alt,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      IncidentStatus.closed => (
        Icons.check_circle_outline,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    return StatusBadge(
      label: status.label,
      icon: icon,
      backgroundColor: background,
      foregroundColor: foreground,
    );
  }

  factory StatusBadge.forComponent(
    BuildContext context,
    ComponentStatus status,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, background, foreground) = switch (status) {
      ComponentStatus.operational => (
        Icons.check_circle_outline,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      ComponentStatus.issueReported => (
        Icons.report_gmailerrorred_outlined,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      ComponentStatus.underReview => (
        Icons.search,
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      ComponentStatus.quarantined => (
        Icons.block_outlined,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    return StatusBadge(
      label: status.label,
      icon: icon,
      backgroundColor: background,
      foregroundColor: foreground,
    );
  }

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 240.0;
        final horizontalPadding = maxWidth < 150 ? 6.0 : 10.0;
        return Semantics(
          label: label,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: foregroundColor),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: foregroundColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
