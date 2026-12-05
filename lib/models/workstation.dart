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

  bool get isQuarantined => EquipmentComponent.values.any(
    (component) => statusFor(component) == ComponentStatus.quarantined,
  );

  bool get hasActiveFailure => EquipmentComponent.values.any(
    (component) =>
        statusFor(component) == ComponentStatus.issueReported ||
        statusFor(component) == ComponentStatus.underReview,
  );

  ComponentStatus statusFor(EquipmentComponent component) {
    return componentStatuses[component] ?? ComponentStatus.operational;
  }

  Workstation withComputerCode(String code) {
    return Workstation(
      id: id,
      computerCode: code,
      componentStatuses: componentStatuses,
    );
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
