enum ComponentStatus {
  operational,
  issueReported,
  underReview,
  outOfService;

  String get label => switch (this) {
    ComponentStatus.operational => 'Operativo',
    ComponentStatus.issueReported => 'Falla reportada',
    ComponentStatus.underReview => 'En revisión',
    ComponentStatus.outOfService => 'Fuera de servicio',
  };
}
