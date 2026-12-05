enum UserRole {
  guest,
  technician,
  administrator;

  bool get canManageUsers => this == administrator;
  bool get canManageRooms => this == administrator;
  bool get canReviewIncidents => this == technician || this == administrator;
  bool get canQuarantine => canReviewIncidents;

  String get label => switch (this) {
    UserRole.guest => 'Invitado',
    UserRole.technician => 'TÃ©cnico de soporte',
    UserRole.administrator => 'Administrador',
  };
}
