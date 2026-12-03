enum UserRole {
  employee,
  technician,
  administrator;

  String get label => switch (this) {
    UserRole.employee => 'Empleado',
    UserRole.technician => 'Técnico de soporte',
    UserRole.administrator => 'Administrador',
  };
}
