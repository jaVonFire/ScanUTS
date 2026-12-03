enum EquipmentComponent {
  computer,
  keyboard,
  mouse,
  internet;

  String get label => switch (this) {
    EquipmentComponent.computer => 'Computador',
    EquipmentComponent.keyboard => 'Teclado',
    EquipmentComponent.mouse => 'Mouse',
    EquipmentComponent.internet => 'Internet',
  };

  String get description => switch (this) {
    EquipmentComponent.computer => 'Equipo y hardware',
    EquipmentComponent.keyboard => 'Teclas y conexión',
    EquipmentComponent.mouse => 'Botones y movimiento',
    EquipmentComponent.internet => 'Conectividad de red',
  };
}
