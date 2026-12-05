enum EquipmentComponent {
  monitor,
  keyboard,
  mouse,
  computer;

  static const guestReportComponents = [monitor, keyboard, mouse];

  String get label => switch (this) {
    EquipmentComponent.monitor => 'Monitor',
    EquipmentComponent.keyboard => 'Teclado',
    EquipmentComponent.mouse => 'Mouse',
    EquipmentComponent.computer => 'Computador',
  };

  String get description => switch (this) {
    EquipmentComponent.monitor => 'Pantalla y conexiones de video',
    EquipmentComponent.keyboard => 'Teclas y conexión',
    EquipmentComponent.mouse => 'Botones y movimiento',
    EquipmentComponent.computer => 'CPU, torre y hardware interno',
  };
}
