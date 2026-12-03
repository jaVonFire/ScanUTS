import 'component_status.dart';
import 'equipment_component.dart';

class Workstation {
  Workstation({
    required this.id,
    required this.computerCode,
    Map<EquipmentComponent, ComponentStatus>? componentStatuses,
  }) : componentStatuses = Map.unmodifiable(
         componentStatuses ??
             {
               for (final component in EquipmentComponent.values)
                 component: ComponentStatus.operational,
             },
       ) {
    if (!RegExp(r'^\d{4}$').hasMatch(computerCode)) {
      throw ArgumentError('El código del computador debe tener 4 dígitos.');
    }
  }

  final String id;
  final String computerCode;
  final Map<EquipmentComponent, ComponentStatus> componentStatuses;

  ComponentStatus statusFor(EquipmentComponent component) {
    return componentStatuses[component] ?? ComponentStatus.operational;
  }

  Workstation withComponentStatus(
    EquipmentComponent component,
    ComponentStatus status,
  ) {
    return Workstation(
      id: id,
      computerCode: computerCode,
      componentStatuses: {...componentStatuses, component: status},
    );
  }
}
