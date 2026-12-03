import 'equipment_component.dart';

enum FailureCategory {
  computerDoesNotTurnOn(EquipmentComponent.computer, 'No enciende'),
  computerPhysicalDamage(EquipmentComponent.computer, 'Daño físico'),
  computerOtherHardware(EquipmentComponent.computer, 'Otra falla de hardware'),
  keyboardMissing(EquipmentComponent.keyboard, 'Está ausente'),
  keyboardDoesNotWork(EquipmentComponent.keyboard, 'No funciona'),
  keyboardSomeKeysFail(EquipmentComponent.keyboard, 'Algunas teclas fallan'),
  keyboardPhysicalDamage(EquipmentComponent.keyboard, 'Daño físico'),
  mouseMissing(EquipmentComponent.mouse, 'Está ausente'),
  mouseDoesNotWork(EquipmentComponent.mouse, 'No funciona'),
  mouseButtonOrWheelFailure(
    EquipmentComponent.mouse,
    'Falla un botón o la rueda',
  ),
  mousePhysicalDamage(EquipmentComponent.mouse, 'Daño físico'),
  internetNoConnection(EquipmentComponent.internet, 'No hay conexión'),
  internetIntermittent(
    EquipmentComponent.internet,
    'La conexión es intermitente',
  );

  const FailureCategory(this.component, this.label);

  final EquipmentComponent component;
  final String label;

  static List<FailureCategory> forComponent(EquipmentComponent component) {
    return values.where((category) => category.component == component).toList();
  }
}
