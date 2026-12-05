enum IncidentStatus {
  reported,
  underReview,
  assigned,
  resolved,
  closed;

  String get label => switch (this) {
    IncidentStatus.reported => 'Reportada',
    IncidentStatus.underReview => 'En revisión',
    IncidentStatus.assigned => 'En proceso',
    IncidentStatus.resolved => 'Resuelta',
    IncidentStatus.closed => 'Cerrada',
  };
}
