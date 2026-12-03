# ScanUTS

Aplicación Flutter para reportar y gestionar fallas de hardware y conectividad en salas de cómputo.

## Estado actual

La app tiene una base MVC y un flujo funcional de demostración para consultar el mapa de una sala, seleccionar computador y componente, registrar un reporte y administrarlo desde una bandeja técnica. Los datos de esta versión se conservan solo mientras el proceso está abierto; todavía no se conectan a una base de datos.

## Arquitectura

- `models/`: salas, mesas, puestos, componentes, incidencias, usuarios y roles.
- `views/`: pantallas de empleado y soporte.
- `controllers/`: estado de pantalla y reglas de aplicación; notifica cambios a las vistas.
- `repositories/`: contrato de acceso a datos y repositorio local de demostración. Una implementación de Supabase puede reemplazarlo sin acoplar el backend a las pantallas.
- `services/`: utilidades de QR, preferencias persistentes y contrato de autenticación.
- `widgets/`: elementos reutilizables de interfaz.
- `app/`: configuración global, tema claro y oscuro.

## Ejecutar en desarrollo

Requiere Flutter 3.44.0 o superior y Dart 3.13.5 o superior.

```sh
flutter pub get
flutter run
```

La cámara requiere permiso para leer códigos QR. En iOS la descripción del permiso está configurada en `ios/Runner/Info.plist`.

## Modo de demostración

El repositorio `DemoScanUtsRepository` carga una sala de ejemplo con exactamente dos filas de mesas y códigos de computador de cuatro dígitos. Los cambios no se sincronizan ni sobreviven al cierre de la app. El QR de la sala usa un token aleatorio temporal, por lo que puede cambiar en cada inicio.

El editor de salas de demostración permite cambiar el número de mesas de cada fila y configurar de 0 a 5 puestos por mesa. Antes de guardar valida el código alfanumérico de la sala, los códigos de computador de cuatro dígitos y que no se repitan.

El contrato del repositorio requiere que una futura implementación remota guarde de forma atómica la incidencia, el historial y el estado del componente afectado.

## Conexión futura a la nube

El documento de requisitos propone una base de datos en la nube y menciona Supabase como alternativa para el MVP. Aún no existe un proyecto Supabase configurado. Antes de usar la app con datos reales se debe implementar el repositorio remoto, definir el esquema, habilitar políticas de acceso por rol y validar el flujo anónimo de reporte mediante token QR. No se deben agregar claves privadas al código Flutter.

## Paquetes externos

Las dependencias de Flutter/Dart de esta base provienen de pub.dev: `mobile_scanner`, `qr_flutter` y `shared_preferences`.
