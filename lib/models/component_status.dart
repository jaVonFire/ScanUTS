enum ComponentStatus {
  operational,
  issueReported,
  underReview,
  quarantined;

  String get label => switch (this) {
    ComponentStatus.operational => 'Operativo',
    ComponentStatus.issueReported => 'Falla reportada',
    ComponentStatus.underReview => 'En revisión',
    ComponentStatus.quarantined => 'En cuarentena',
  };
}
