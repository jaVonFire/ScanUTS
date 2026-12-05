import 'equipment_component.dart';

enum FailureCategory {
  monitorDoesNotTurnOn(EquipmentComponent.monitor, 'No enciende / sin energía'),
  monitorNoSignal(
    EquipmentComponent.monitor,
    'Sin señal de video / pantalla negra',
  ),
  monitorFlickering(
    EquipmentComponent.monitor,
    'Imagen parpadeante o intermitente',
  ),
  monitorLines(
    EquipmentComponent.monitor,
    'Líneas horizontales o verticales en pantalla',
  ),
  monitorDeadPixels(
    EquipmentComponent.monitor,
    'Píxeles muertos o manchas de color / quemado de pantalla',
  ),
  monitorBacklight(
    EquipmentComponent.monitor,
    'Brillo muy bajo o retroiluminación dañada',
  ),
  monitorColors(
    EquipmentComponent.monitor,
    'Colores distorsionados o descalibrados',
  ),
  monitorPortsOrCable(
    EquipmentComponent.monitor,
    'Fallo en puertos de video (HDMI, DisplayPort, VGA) o cable de video/energía dañado',
  ),
  monitorButtons(
    EquipmentComponent.monitor,
    'Botones físicos del monitor dañados o bloqueados',
  ),
  monitorPhysicalDamage(
    EquipmentComponent.monitor,
    'Daño físico en carcasa, base/soporte o pantalla rota/fisurada',
  ),
  monitorOtherHardware(EquipmentComponent.monitor, 'Otra falla de hardware'),
  keyboardDoesNotWork(
    EquipmentComponent.keyboard,
    'No responde / no escribe ninguna tecla',
  ),
  keyboardSomeKeysFail(
    EquipmentComponent.keyboard,
    'Una o varias teclas no funcionan o están pegadas',
  ),
  keyboardRepeatingKeys(
    EquipmentComponent.keyboard,
    'Teclas repetitivas (rebote / escribe doble)',
  ),
  keyboardLayout(
    EquipmentComponent.keyboard,
    'Distribución o caracteres incorrectos / fallo de configuración o controlador de hardware',
  ),
  keyboardConnection(
    EquipmentComponent.keyboard,
    'Cable USB dañado o conector flojo / fallo de receptor inalámbrico',
  ),
  keyboardMissing(
    EquipmentComponent.keyboard,
    'Faltan teclas (keycaps ausentes o rotas)',
  ),
  keyboardLiquidOrDirt(
    EquipmentComponent.keyboard,
    'Líquido derramado o suciedad/obstrucción interna',
  ),
  keyboardPhysicalDamage(
    EquipmentComponent.keyboard,
    'Daño físico en carcasa o patas de inclinación rotas',
  ),
  keyboardOtherHardware(EquipmentComponent.keyboard, 'Otra falla de hardware'),
  mouseDoesNotWork(
    EquipmentComponent.mouse,
    'No responde / cursor no se mueve',
  ),
  mouseSensor(
    EquipmentComponent.mouse,
    'Sensor óptico/láser no lee o salta/tiembla el cursor',
  ),
  mouseLeftClick(
    EquipmentComponent.mouse,
    'Clic izquierdo no funciona o hace doble clic involuntario',
  ),
  mouseRightClick(EquipmentComponent.mouse, 'Clic derecho no funciona'),
  mouseWheel(
    EquipmentComponent.mouse,
    'Rueda de scroll no gira, salta o no hace clic al presionar',
  ),
  mouseConnection(
    EquipmentComponent.mouse,
    'Cable USB dañado, falso contacto o fallo de conexión inalámbrica',
  ),
  mouseSkates(
    EquipmentComponent.mouse,
    'Deslizadores (skates) desgastados o ausentes',
  ),
  mousePhysicalDamage(
    EquipmentComponent.mouse,
    'Daño físico en carcasa o botones rotos',
  ),
  mouseOtherHardware(EquipmentComponent.mouse, 'Otra falla de hardware'),
  computerDoesNotTurnOn(
    EquipmentComponent.computer,
    'No enciende / no da señales de energía',
  ),
  computerBoot(
    EquipmentComponent.computer,
    'Enciende pero no da video / no arranca el sistema',
  ),
  computerRestarts(
    EquipmentComponent.computer,
    'Se apaga o reinicia solo inesperadamente',
  ),
  computerOverheating(
    EquipmentComponent.computer,
    'Sobrecalentamiento / ventiladores muy ruidosos o bloqueados',
  ),
  computerNoise(
    EquipmentComponent.computer,
    'Ruidos anormales internos (clics o zumbidos en disco/ventiladores)',
  ),
  computerPorts(
    EquipmentComponent.computer,
    'Fallo en puertos USB, audio o red (RJ45)',
  ),
  computerSlowHardware(
    EquipmentComponent.computer,
    'Lentitud extrema por fallo o degradación de almacenamiento/RAM',
  ),
  computerPhysicalDamage(
    EquipmentComponent.computer,
    'Daño físico en gabinete, botones de encendido/reset o puertos dañados',
  ),
  computerOtherHardware(EquipmentComponent.computer, 'Otra falla de hardware');

  const FailureCategory(this.component, this.label);
  final EquipmentComponent component;
  final String label;

  static List<FailureCategory> forComponent(EquipmentComponent component) =>
      values.where((category) => category.component == component).toList();
}
